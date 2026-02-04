// lib/modules/auth/services/first_time_sync_service.dart
import 'dart:async';
import 'dart:developer';
import 'dart:convert';


import 'package:oneprice/modules/marketing_place/data/marketing_place_dao.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/legacy_backend_api.dart';
import '../../../core/db/app_db.dart';

import '../../marketing_place/data/marketing_place_model.dart';
import '../../products/data/product_dao.dart';
import '../../contacts/data/partner_dao.dart';
import '../../contacts/data/partner_model.dart';
import '../../caisse/data/caisse_dao.dart';
import '../../caisse/data/caisse_model.dart';
import '../../company/data/company_dao.dart';

typedef StepCallback = void Function(String message);

class FirstTimeSyncService {
  final LegacyBackendApi api;
  final ProductDao productDao;
  final PartnerDao partnerDao;
  final JournalDao journalDao;
  final CompanyDao companyDao;
  final DaoMarketingPlace daoMarketingPlace;

  FirstTimeSyncService(this.api)
      : productDao = ProductDao(),
        partnerDao = PartnerDao(),
        journalDao = JournalDao(),
        companyDao = CompanyDao(),
        daoMarketingPlace = DaoMarketingPlace();

  // ----------------- MAIN SYNC -----------------
  Future<void> run({
    required String nameUser,
    required String userLogin,
    required StepCallback onStep,
    Duration maxDuration = const Duration(seconds: 120),
  }) async {
    final startTime = DateTime.now();
    bool timeLeft() => DateTime.now().difference(startTime) < maxDuration;
    void step(String msg) => onStep(msg);

    log('[SYNC] Start → base=${AppConfig.baseHttpBase}, token=${AppConfig.companyToken}');
    AppConfig.debugPrintConfig();

    await AppDb.instance;

    // Schema init
    await _safe(productDao.ensureSchema);
    await _safe(journalDao.ensureSchema);
    await _safe(partnerDao.ensureSchema);

    step('Initialisation…');

    // 1) Configuration serveur (+ tentative d’extraction du token)
    if (!timeLeft()) return;
    await _safe(() => _serverSynchronized(nameUser, step));
    log('✔ companyToken après /server/synchronized: ${AppConfig.companyToken.isEmpty ? "(vide)" : AppConfig.companyToken.substring(0, AppConfig.companyToken.length.clamp(0, 6)) + "***"}');

    final device = await AppConfig.deviceNumber();
    final token = AppConfig.companyToken;
    print('CompanyToken actuel = ${token.isEmpty ? "(vide)" : token.substring(0, token.length.clamp(0, 6)) + "***"}');

    // 2) Journaux
    if (!timeLeft()) return;
    await _safe(() => _syncJournals(device, token, step));

    // 3) Projets
    if (!timeLeft()) return;
    await _safe(() => _syncProjects(device, token, step));

    // 4) Tâches
    if (!timeLeft()) return;
    await _safe(() => _syncTasks(device, token, step));

    // 5) Partenaires
    if (!timeLeft()) return;
    await _safe(() => _syncPartners(device, token, userLogin, step, timeLeft));

    // 6) Produits
    if (!timeLeft()) return;
    await _safe(() => _syncProducts(step));

    // 7) Points de vente
    if (!timeLeft()) return;
    await _safe(() => _syncPlaces(device, token, step));

    // 8) Employés
    if (!timeLeft()) return;
    await _safe(() => _syncEmployees(device, token, step));

    step('Synchronisation terminée ✅');
  }

  // ----------------- HELPERS -----------------
  Future<void> _safe(Future<void> Function() body) async {
    try {
      await body();
    } catch (e, st) {
      log('[SYNC ERROR]', error: e, stackTrace: st);
    }
  }

  Future<T> _t<T>(Future<T> future, {Duration timeout = const Duration(seconds: 25)}) {
    return future.timeout(timeout);
  }

  Future<T> _retry<T>(
      Future<T> Function() op, {
        int attempts = 3,
        Duration delay = const Duration(milliseconds: 400),
      }) async {
    for (var i = 0; i < attempts; i++) {
      try {
        return await op();
      } catch (e) {
        if (i == attempts - 1) rethrow;
        await Future.delayed(delay * (i + 1));
      }
    }
    throw Exception('retry failed');
  }

  bool _isNonEmptyToken(String? s) {
    if (s == null) return false;
    final v = s.trim();
    return v.isNotEmpty && v.toLowerCase() != 'false' && v != 'null';
  }

  String? _extractTokenFromAny(Map<String, dynamic> root) {
    // 1) Cas principal : company est une liste (comme sur Android)
    final company = root['company'];
    if (company is List && company.isNotEmpty && company.first is Map) {
      final m = Map<String, dynamic>.from(company.first as Map);

      // Priorité à "token" (comme compObject.get("token") en Java)
      final t = (m['token'] ?? m['company_token'])?.toString().trim();
      if (_isNonEmptyToken(t)) return t;

      // Heuristique: token parfois mis dans id_company / company_id (non numérique)
      final idTok = (m['id_company'] ?? m['company_id'])?.toString().trim();
      if (_isNonEmptyToken(idTok) && !RegExp(r'^\d+$').hasMatch(idTok!)) {
        return idTok;
      }
    } else if (company is Map) {
      final m = Map<String, dynamic>.from(company);

      final t = (m['token'] ?? m['company_token'])?.toString().trim();
      if (_isNonEmptyToken(t)) return t;

      final idTok = (m['id_company'] ?? m['company_id'])?.toString().trim();
      if (_isNonEmptyToken(idTok) && !RegExp(r'^\d+$').hasMatch(idTok!)) {
        return idTok;
      }
    }

    // 2) config: { company_token | token }
    final cfg = root['config'];
    if (cfg is Map) {
      final m = Map<String, dynamic>.from(cfg);
      final t = (m['company_token'] ?? m['token'])?.toString().trim();
      if (_isNonEmptyToken(t)) return t;
    }

    // 3) racine: { company_token | token }
    final t = (root['company_token'] ?? root['token'])?.toString().trim();
    if (_isNonEmptyToken(t)) return t;

    return null;
  }



  // ----------------- SERVER CONFIG -----------------
  Future<void> _serverSynchronized(String nameUser, StepCallback step) async {
    step('Préparation configuration…');

    final device = await AppConfig.deviceNumber();

    // On continue d'utiliser companyIdRaw pour l'ID
    final rawId = AppConfig.companyIdRaw;
    final isNumeric = RegExp(r'^\d+$').hasMatch(rawId);
    final int idParam = isNumeric ? int.parse(rawId) : 1;

    // 1) Appel API
    final raw = await _t(api.serverSynchronized(
      name: nameUser,
      deviceNumber: device,
      idCompany: idParam,
    ));

    log('[SERVER_SYNC] RAW = $raw');

    if (raw is! Map) {
      step('Réponse serveur invalide.');
      log('[SERVER_SYNC] Réponse non-Map (${raw.runtimeType}) → $raw');
      return;
    }

    final Map<String, dynamic> res = Map<String, dynamic>.from(raw);

    // 2) EXTRACTION DIRECTE DU TOKEN DE COMPANY
    String? tokenFromCompany;
    try {
      dynamic companyAny = res['company'];
      log('[SERVER_SYNC] companyAny runtimeType=${companyAny.runtimeType} value=$companyAny');

      // Si c'est une String JSON → on la décode
      if (companyAny is String) {
        try {
          final decoded = jsonDecode(companyAny);
          log('[SERVER_SYNC] decoded companyAny runtimeType=${decoded.runtimeType} value=$decoded');
          companyAny = decoded;
        } catch (e, st) {
          log('[SERVER_SYNC] error decoding companyAny JSON', error: e, stackTrace: st);
        }
      }

      if (companyAny is List && companyAny.isNotEmpty) {
        final first = companyAny.first;
        log('[SERVER_SYNC] first company entry type=${first.runtimeType} value=$first');

        if (first is Map) {
          final m = Map<String, dynamic>.from(first);
          final t = (m['token'] ?? m['company_token'])?.toString().trim();
          log('[SERVER_SYNC] raw token field = $t');
          if (t != null && t.isNotEmpty) {
            tokenFromCompany = t;
          }
        }
      }
    } catch (e, st) {
      log('[SERVER_SYNC] error while extracting tokenFromCompany', error: e, stackTrace: st);
    }

    log('[SERVER_SYNC] extracted tokenFromCompany = ${tokenFromCompany ?? "(none)"}');

    // ✅ 3) SAUVEGARDER LE TOKEN IMMÉDIATEMENT (avant saveAll)
    if (tokenFromCompany != null && tokenFromCompany.trim().isNotEmpty) {
      await AppConfig.setCompanyToken(tokenFromCompany);
      log('[SERVER_SYNC] Token saved immediately: ${tokenFromCompany.substring(0, 6)}***');
    }

    // 4) Récupération de la config éventuelle
    final cfg = (res['config'] is Map)
        ? Map<String, dynamic>.from(res['config'] as Map)
        : <String, dynamic>{};

    final base = '${cfg['server_domain'] ?? AppConfig.baseDomain}'.trim();
    final port = '${cfg['server_port'] ?? AppConfig.basePort}'.trim();
    final auth = '${cfg['server_token_authorization'] ?? cfg['server_auth_token'] ?? AppConfig.serverAuthToken}'.trim();
    final dbName = '${cfg['odoo_db'] ?? cfg['db_name'] ?? AppConfig.odooDbName}'.trim();

    // companyId : si pas dans `config`, on garde ce qu'on a déjà
    final companyId = '${cfg['company'] ?? cfg['company_id'] ?? AppConfig.companyId}'.trim();

    // ✅ 5) Sauvegarde de la config EN PASSANT LE TOKEN EXTRAIT
    await AppConfig.saveAll(
      base: base,
      port: port,
      token: auth,
      companyId: companyId,
      companyToken: tokenFromCompany, // ✅ Passer directement la valeur extraite
      dbName: dbName.isEmpty ? null : dbName,
      periodicMode: 'journalier',
      periodicOtherDays: 1,
      enableGps: false,
    );

    // ✅ 6) Vérification finale
    final savedToken = AppConfig.companyToken;
    final masked = savedToken.isEmpty
        ? '(VIDE - ERREUR!)'
        : '${savedToken.substring(0, savedToken.length.clamp(0, 6))}***';

    log('[SERVER_SYNC] base=$base port=$port auth(${auth.isEmpty ? "vide" : "ok"}) '
        'idParam=$idParam companyId=$companyId companyToken=$masked');

    if (savedToken.isEmpty) {
      log('[SERVER_SYNC] ⚠️ ATTENTION: Le token n\'a pas été sauvegardé correctement!');
    }

    step('Configuration serveur mise à jour ✅');
  }


  // ----------------- PRODUCTS -----------------
  Future<void> _syncProducts(StepCallback step) async {
    step('Produits (peut être vendu)…');

    final touched = await productDao.syncSellableTemplatesFromOdooToLocal(
      pageSize: 200,
      maxPages: 500,
    );

    final count = await productDao.count();
    step('Produits synchronisés: +$touched (total: $count)');
  }

  // ----------------- PROJECTS -----------------
  Future<void> _syncProjects(String device, String token, StepCallback step) async {
    step('Synchronisation projets…');
    if (token.isEmpty) {
      step('⚠️ company_token vide → skip projets.');
      return;
    }
    final res = await _t(api.projectsAll(companyToken: token, deviceNumber: device));
    log('projects → ${res['project']?.runtimeType}');
    step('Projets synchronisés.');
  }

  // ----------------- TASKS -----------------
  Future<void> _syncTasks(String device, String token, StepCallback step) async {
    step('Synchronisation tâches…');
    if (token.isEmpty) {
      step('⚠️ company_token vide → skip tâches.');
      return;
    }
    final res = await _t(api.tasksAll(companyToken: token, deviceNumber: device));
    log('tasks → ${res['tasks']?.runtimeType}');
    step('Tâches synchronisées.');
  }

  // ----------------- JOURNALS -----------------
  Future<void> _syncJournals(String device, String token, StepCallback step) async {
    step('Synchronisation journaux…');

    if (token.isEmpty) {
      step('⚠️ company_token vide → impossible de synchroniser les journaux.');
      return;
    }

    final res = await _t(api.journals(companyToken: token, deviceNumber: device));
    final list = (res is Map) ? (res['journal'] ?? res['journals']) : null;

    if (list is! List) {
      step('Format journaux invalide.');
      return;
    }

    final items = list
        .whereType<Map>()
        .map((m) => Journal.fromJsonAPI(m.map((k, v) => MapEntry(k.toString(), v))))
        .toList();

    if (items.isEmpty) {
      step('Aucun journal trouvé.');
      return;
    }

    await journalDao.upsertMany(items);
    step('Journaux synchronisés (${items.length})');
  }

  // ----------------- EMPLOYEES -----------------
  Future<void> _syncEmployees(String device, String token, StepCallback step) async {
    step('Synchronisation employés…');
    if (token.isEmpty) {
      step('⚠️ company_token vide → skip employés.');
      return;
    }
    final res = await _t(api.employees(companyToken: token, deviceNumber: device));
    log('employees → ${res['employee']?.runtimeType}');
    step('Employés synchronisés.');
  }

  // ----------------- PLACES -----------------
  // ----------------- PLACES (Points de Vente Marketing) -----------------
  Future<void> _syncPlaces(
      String device,
      String companyToken,
      StepCallback step,
      ) async {
    step('Synchronisation des points de vente…');

    if (companyToken.isEmpty) {
      step('⚠️ company_token vide → sync places annulée.');
      return;
    }

    // 1️⃣ Appel API (LegacyBackendApi)
    final res = await _t(
      api.places(
        companyToken: companyToken,
        deviceNumber: device,
      ),
    );

    // Note: On vérifie la clé 'place_marketing' comme dans ton code Java
    final rawPlaces = res['place_marketing'];

    if (rawPlaces is! List || rawPlaces.isEmpty) {
      step('⚠️ Aucun point de vente trouvé sur le serveur.');
      return;
    }

    int syncedCount = 0;

    for (final p in rawPlaces) {
      if (p is! Map) continue;

      // Récupération des clés exactes provenant d'Odoo/Legacy
      final String? placeToken = p['place_token']?.toString();
      final String? placeName = p['place_name']?.toString(); // Correction ici : place_name

      if (placeToken == null || placeToken.isEmpty) continue;

      // 2️⃣ Logique Upsert (Update or Insert)
      final existing = await daoMarketingPlace.getMarketingPlaceByToken(placeToken);

      if (existing == null) {
        await daoMarketingPlace.insertMarketingPlace(
          MarketingPlace(
            name: placeName ?? 'Sans nom',
            placeToken: placeToken,
          ),
        );
      } else {
        // On met à jour si le nom a changé par exemple
        await daoMarketingPlace.updateMarketingPlace(
          MarketingPlace(
            id: existing.id,
            name: placeName ?? existing.name,
            placeToken: placeToken,
          ),
        );
      }
      syncedCount++;
    }

    step('Points de vente marketing synchronisés ($syncedCount).');
  }

  Future<void> syncMarketingPlacesAtLogin({
    required String userName,
    required StepCallback step,
  }) async {
    final device = await AppConfig.deviceNumber();
    final token = AppConfig.companyToken;

    if (token.isEmpty) {
      step('⚠️ company_token vide → sync places annulée');
      return;
    }

    await _syncPlaces(device, token, step);
  }




  // ----------------- PARTNERS -----------------
  Future<void> _syncPartners(
      String device,
      String token,
      String userLogin,
      StepCallback step,
      bool Function() timeLeft,
      ) async {
    step('Préparation partenaires…');

    if (token.isEmpty) {
      step('⚠️ company_token vide → skip partenaires.');
      return;
    }

    final lengthRes = await _t(api.partnerLength(companyToken: token, deviceNumber: device));
    final total = int.tryParse('${lengthRes['partner_length'] ?? lengthRes['length'] ?? 0}') ?? 0;

    if (total <= 0) {
      step('Aucun partenaire trouvé.');
      return;
    }

    const chunkSize = 200;

    for (int from = 1; from <= total; from += chunkSize) {
      if (!timeLeft()) {
        step('⏳ Temps dépassé, arrêt.');
        break;
      }

      final to = (from + chunkSize - 1).clamp(1, total);
      step('Téléchargement partenaires $from → $to');

      final chunk = await _retry(
            () => _t(api.partnerChunk(
          companyToken: token,
          deviceNumber: device,
          from: from,
          to: to,
        )),
        attempts: 3,
        delay: const Duration(milliseconds: 500),
      );

      await _persistPartnerChunk(chunk, step: step);
      await Future.delayed(const Duration(milliseconds: 100));
    }

    final count = await partnerDao.countAll();
    step('Partenaires synchronisés ($count total).');
  }

  Future<void> _persistPartnerChunk(dynamic chunk, {StepCallback? step}) async {
    if (chunk == null) return;

    final list = (chunk is Map) ? (chunk['partner'] ?? chunk['partners']) : null;

    if (list is! List) {
      log('partner → format invalide: ${list.runtimeType}');
      return;
    }

    final partners = <ResPartner>[];

    for (final e in list) {
      if (e is Map) {
        try {
          final p = ResPartner.fromJsonAPI(e.cast<String, dynamic>());

// ✅ si le partner vient du serveur, il est déjà “synced”
          partners.add(p.copyWith(state: 'synchronisé'));

        } catch (err, st) {
          log('partner parse error', error: err, stackTrace: st);
        }
      }
    }

    if (partners.isEmpty) return;

    await partnerDao.upsertMany(partners);

    step?.call('Chunk persisté: +${partners.length}');
  }
}
