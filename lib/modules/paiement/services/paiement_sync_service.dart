// lib/modules/paiement/services/paiement_sync_service.dart
import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/legacy_backend_api.dart';

import '../data/paiement_dao.dart';
import '../data/paiement_model.dart';

import '../../contacts/data/partner_model.dart';
import '../../contacts/data/partner_dao.dart';
import '../../caisse/data/caisse_model.dart';
import '../../caisse/data/caisse_dao.dart';
import '../../sales/data/sale_order_dao.dart';
import '../../purchase/data/purchase_dao.dart';

class PaiementSyncService {
  final LegacyBackendApi api;
  final PaiementDao paiementDao;
  final PartnerDao partnerDao;
  final JournalDao journalDao;
  final SaleOrderDao saleOrderDao;
  final PurchaseDao purchaseDao;

  /// 🔁 Constructeur assoupli :
  /// - tu peux appeler `PaiementSyncService()` sans paramètres
  /// - ou injecter tes propres instances si besoin
  PaiementSyncService({
    LegacyBackendApi? api,
    PaiementDao? paiementDao,
    PartnerDao? partnerDao,
    JournalDao? journalDao,
    SaleOrderDao? saleOrderDao,
    PurchaseDao? purchaseDao,
  })  : api = api ?? LegacyBackendApi(),
        paiementDao = paiementDao ?? PaiementDao(),
        partnerDao = partnerDao ?? PartnerDao(),
        journalDao = journalDao ?? JournalDao(),
        saleOrderDao = saleOrderDao ?? SaleOrderDao(),
        purchaseDao = purchaseDao ?? PurchaseDao();

  // ===================== SYNC PAIEMENT UNIQUE =====================
  Future<Paiement> syncPaiement(Paiement paiement) async {
    final companyToken = AppConfig.companyToken.trim();
    final deviceNumber = await AppConfig.deviceNumber();
    final userLogin = AppConfig.getCurrentUserLogin() ?? '';

    if (companyToken.isEmpty) {
      throw Exception(
        'Échec de synchronisation : company_token vide. '
            'Configure le serveur dans les paramètres.',
      );
    }

    if (userLogin.isEmpty) {
      throw Exception(
        "Échec de synchronisation : aucun utilisateur connecté (user_login vide).\n"
            "Assure-toi d'appeler AppConfig.setCurrentUser(...) après le login.",
      );
    }

    // 1️⃣ Partner → partner_token
    ResPartner? partner;
    String partnerToken = '';
    if (paiement.partner != null && paiement.partner != 0) {
      partner = await partnerDao.getById(paiement.partner);

      // Si pas de token local → tentative de sync du partner
      if (partner == null ||
          (partner.partnerToken == null || partner.partnerToken!.isEmpty)) {
        if (kDebugMode) {
          print(
              '[PAIEMENT SYNC] partner_token vide, tentative de sync du partner id=${paiement.partner}');
        }
        await syncPartnerForPaiement(paiement);
        // On relit le partner après sync
        final refreshed = await partnerDao.getById(paiement.partner!);
        if (refreshed != null) {
          partner = refreshed;
        }
      }

      partnerToken = partner?.partnerToken ?? '';
    }

    // 2️⃣ Caisse → journal_token
    Journal? caisse;
    String caisseToken = '';
    if (paiement.caisse != null && paiement.caisse != 0) {
      caisse = await journalDao.getById(paiement.caisse!);
      caisseToken = caisse?.token ?? '';
    }

    // 3️⃣ Sale / Purchase → sale_token / purchase_token

    String purchaseToken = '';
    String saleToken = '';

// ✅ PRIORITÉ AU TOKEN DIRECT DU PAIEMENT
    if (paiement.saleOrderToken != null &&
        paiement.saleOrderToken!.trim().isNotEmpty) {
      saleToken = paiement.saleOrderToken!.trim();
    }
// 🔁 FALLBACK (ancien comportement)
    else if (paiement.saleorder != null && paiement.saleorder != 0) {
      final sale = await saleOrderDao.getById(paiement.saleorder!);
      saleToken = sale?.saleorderToken ?? '';
    }


    if (paiement.purchase != null && paiement.purchase != 0) {
      final pur = await purchaseDao.getById(paiement.purchase!);
      // Adapte le nom si besoin
      purchaseToken = pur?.purchaseToken ?? '';
    }

    // 4️⃣ Payload identique à l’Android (au plus proche)
    final Map<String, dynamic> paiementData = {
      'project_token': '',
      'partner_token': partnerToken, // peut rester vide si le backend l'accepte
      'paiement_token': paiement.paiementToken ?? '',
      'sale_token': saleToken,
      'purchase_token': purchaseToken,
      'caisse_token': caisseToken,
      'type': paiement.type,
      'nature': paiement.nature,
      'latitude': paiement.latitude ?? '',
      'longitude': paiement.longitude ?? '',
      'name': paiement.name,
      'amount_total': paiement.amountTotal.toString(),
      'date': paiement.date,
      'user_login': userLogin,
      'device_number': deviceNumber,
      'company_token': companyToken,
    };

    if (kDebugMode) {
      print('[PAIEMENT SYNC] data=$paiementData');
    }

    final res = await api.paiementSynchronized(
      companyToken: companyToken,
      deviceNumber: deviceNumber,
      paiementData: paiementData,
    );

    if (kDebugMode) {
      print('[LEGACY RAW DATA] $res');
    }

    // 🟩 CAS 1 : 204 / {} → considérer comme succès
    if (res.isEmpty) {
      if (kDebugMode) {
        print(
          '[PAIEMENT SYNC] serveur a répondu 204/{} → succès, on marque le paiement synchronisé.',
        );
      }

      final updated = Paiement(
        id: paiement.id,
        name: paiement.name,
        date: paiement.date,
        partner: paiement.partner,
        company: paiement.company,
        user: paiement.user,
        isSynchronized: 1,
        amountTotal: paiement.amountTotal,
        paiementToken: paiement.paiementToken,
        state: 'synchronisé',
        stateOnServer: paiement.stateOnServer,
        latitude: paiement.latitude,
        longitude: paiement.longitude,
        type: paiement.type,
        nature: paiement.nature,
        saleorder: paiement.saleorder,
        saleOrderToken: paiement.saleOrderToken,
        purchase: paiement.purchase,
        caisse: paiement.caisse,
      );

      await paiementDao.update(updated);
      return updated;
    }

    // 🟦 CAS 2 : le backend renvoie un JSON avec un status
    String? status;
    try {
      if (res['resultat'] is List && (res['resultat'] as List).isNotEmpty) {
        final first = (res['resultat'] as List).first;
        if (first is Map && first['status'] != null) {
          status = first['status'].toString();
        }
      }
    } catch (_) {}

    if (status == null) {
      // On ne sait pas interpréter la réponse → on ne marque PAS comme synchronisé
      throw Exception(
        "Échec de synchronisation : format de réponse inattendu.\nRéponse brute : $res",
      );
    }

    if (status != 'ok' && status != 'error_paiement_exist') {
      // on propage le message d’erreur du serveur
      throw Exception(
        "Échec de synchronisation (status=$status).\nRéponse : $res",
      );
    }

    // ✅ Ici seulement : OK ou déjà existant → on marque synchronisé
    final updated = Paiement(
      id: paiement.id,
      name: paiement.name,
      date: paiement.date,
      partner: paiement.partner,
      company: paiement.company,
      user: paiement.user,
      isSynchronized: 1,
      amountTotal: paiement.amountTotal,
      paiementToken: paiement.paiementToken,
      state: 'synchronisé',
      stateOnServer: paiement.stateOnServer,
      latitude: paiement.latitude,
      longitude: paiement.longitude,
      type: paiement.type,
      nature: paiement.nature,
      saleorder: paiement.saleorder,
      saleOrderToken: paiement.saleOrderToken,
      purchase: paiement.purchase,
      caisse: paiement.caisse,
    );

    // 🔎 1) on met à jour
    final rows = await paiementDao.update(updated);
    if (kDebugMode) {
      print('[PAIEMENT SYNC] rowsUpdated=$rows pour paiement id=${updated.id}');
    }

    // 🔎 2) on relit en DB pour vérifier
    final fromDb =
    updated.id != null ? await paiementDao.getById(updated.id!) : null;
    if (kDebugMode) {
      print('[PAIEMENT SYNC] Paiement en DB après update: $fromDb');
    }

    return updated;
  }

  // ===================== SYNC PARTNER POUR UN PAIEMENT =====================
  /// Tente de synchroniser UNIQUEMENT le partner lié à ce paiement
  /// en appelant l'endpoint legacy `/partner/single/lenght/synchronized`
  /// pour l’ID du partenaire.
  ///
  /// Objectif : récupérer `partner_token` puis mettre à jour la BD locale.
  Future<void> syncPartnerForPaiement(Paiement paiement) async {
    if (paiement.partner == null || paiement.partner == 0) return;

    final partnerId = paiement.partner!;
    final companyToken = AppConfig.companyToken.trim();
    final deviceNumber = await AppConfig.deviceNumber();

    if (companyToken.isEmpty) {
      if (kDebugMode) {
        print(
          '[PAIEMENT SYNC] syncPartnerForPaiement: company_token vide → abort',
        );
      }
      return;
    }

    // 🔄 Appel du legacy pour CE partner seulement
    final res = await api.partnerChunk(
      companyToken: companyToken,
      deviceNumber: deviceNumber,
      from: partnerId,
      to: partnerId,
    );

    if (kDebugMode) {
      print('[PAIEMENT SYNC] syncPartnerForPaiement res=$res');
    }

    // D’après les logs, la liste est sous la clé "partner" ou "resultat"...
    List<dynamic>? list;
    if (res['partner'] is List) {
      list = res['partner'] as List;
    } else if (res['resultat'] is List) {
      list = res['resultat'] as List;
    } else if (res['partners'] is List) {
      list = res['partners'] as List;
    } else if (res['data'] is List) {
      list = res['data'] as List;
    }

    if (list == null || list.isEmpty) {
      if (kDebugMode) {
        print(
          '[PAIEMENT SYNC] syncPartnerForPaiement: aucune donnée partenaire pour id=$partnerId',
        );
      }
      return;
    }

    final raw = list.first;
    if (raw is! Map) {
      if (kDebugMode) {
        print(
          '[PAIEMENT SYNC] syncPartnerForPaiement: premier élément non-map pour id=$partnerId',
        );
      }
      return;
    }

    final m = raw.cast<String, dynamic>();

    // 🔑 Récupération du token
    final token = (m['partner_token'] ?? m['token'])?.toString().trim();
    if (token == null || token.isEmpty) {
      if (kDebugMode) {
        print(
          '[PAIEMENT SYNC] syncPartnerForPaiement: aucun partner_token dans la réponse pour id=$partnerId',
        );
      }
      return;
    }

    // 🔎 On retrouve le partner en local
    final local = await partnerDao.getById(partnerId);
    if (local == null) {
      if (kDebugMode) {
        print(
          '[PAIEMENT SYNC] syncPartnerForPaiement: partner local introuvable id=$partnerId',
        );
      }
      return;
    }

    final updatedPartner = local.copyWith(partnerToken: token);
    await partnerDao.update(updatedPartner);

    if (kDebugMode) {
      print(
        '[PAIEMENT SYNC] syncPartnerForPaiement: partner_token mis à jour pour id=$partnerId → $token',
      );
    }
  }

  // ===================== TODO: BATCH SYNC SI BESOIN =====================
  Future<void> syncPendingPaiementsBatch() async {
    // À implémenter plus tard si tu veux faire un batch
    // en utilisant api.paiementBatchSynchronized(...)
  }
}
