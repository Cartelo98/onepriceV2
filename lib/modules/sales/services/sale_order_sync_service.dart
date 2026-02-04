// lib/modules/sales/services/sale_order_sync_service.dart
import 'dart:convert';
import 'dart:developer';
import 'dart:io' show HttpClient;

import 'package:http/http.dart' as http;
import 'package:dio/dio.dart' as dio;
import 'package:dio/io.dart' as dio_io;
import 'package:get_storage/get_storage.dart';

import '../../../core/network/legacy_backend_api.dart';
import '../../../core/config/app_config.dart';

import '../../contacts/data/partner_dao.dart';
import '../../contacts/data/partner_model.dart';

import '../../auth/data/user_dao.dart';
import '../../auth/data/user_model.dart';

import '../../products/data/product_dao.dart';

import '../../company/data/company_dao.dart';
import '../../company/data/company_model.dart';

import '../data/sale_order_dao.dart';
import '../data/sale_order_model.dart';

class SaleOrderSyncService {
  final LegacyBackendApi api;
  final SaleOrderDao saleOrderDao;
  final PartnerDao partnerDao;
  final UserDao userDao;
  final CompanyDao companyDao;
  final ProductDao productDao;

  SaleOrderSyncService({
    LegacyBackendApi? api,
    ProductDao? productDao,
    SaleOrderDao? saleOrderDao,
    PartnerDao? partnerDao,
    UserDao? userDao,
    CompanyDao? companyDao,
  })  : api = api ?? LegacyBackendApi(),
        saleOrderDao = saleOrderDao ?? SaleOrderDao(),
        partnerDao = partnerDao ?? PartnerDao(),
        userDao = userDao ?? UserDao(),
        companyDao = companyDao ?? CompanyDao(),
        productDao = productDao ?? ProductDao();

  // ─────────────────────────────────────────────
  //             JSON-RPC client (Odoo)
  // ─────────────────────────────────────────────
  // (non utilisé ici, gardé si tu en as besoin ailleurs)
  dio.Dio _makeJsonRpcClient() {
    final d = dio.Dio(
      dio.BaseOptions(
        baseUrl: AppConfig.baseHttpBase,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Connection': 'close',
        },
        validateStatus: (c) => c != null && c >= 200 && c < 600,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 90),
      ),
    );

    d.httpClientAdapter = dio_io.IOHttpClientAdapter(
      createHttpClient: () {
        final c = HttpClient();
        c.connectionTimeout = const Duration(seconds: 15);
        c.idleTimeout = const Duration(seconds: 10);
        return c;
      },
    );

    final sid = GetStorage().read<String>('session_id') ?? '';
    if (sid.isNotEmpty) d.options.headers['Cookie'] = 'session_id=$sid';

    return d;
  }

  Future<void> syncSaleOrder(SaleOrder sale) async {
    // ✅ PARTNER
    ResPartner? partner = await partnerDao.getById(sale.partner);
    if (partner == null) {
      throw Exception('Partner introuvable localement (sale.partner=${sale.partner})');
    }

    // ✅ USER (odoo_id + fallback login)
    final user = await userDao.getCurrentUser();
    if (user == null) {
      throw Exception('Utilisateur non connecté localement');
    }


    if (user == null) {
      throw Exception('User introuvable localement (sale.user=${sale.user})');
    }

    // ✅ COMPANY : priorité token local
    Company? company;
    final token = AppConfig.companyToken.trim();

    if (token.isNotEmpty) {
      company = await companyDao.getByToken(token);
    }

    if (company == null) {
      throw Exception(
        'Company introuvable localement (sale.company=${sale.company}, token=$token). '
            '➡️ La table COMPANY est vide ou ne contient pas ce token.',
      );
    }

    // ✅ si partenaire pas sync → sync d’abord
    final partnerToken = (partner.partnerToken ?? '').trim();
    final partnerState = (partner.state ?? '').toLowerCase().trim();
    final isPartnerSynced =
        partnerState == 'synchronisé' || partnerState == 'synchronise' || partnerToken.isNotEmpty;

    if (!isPartnerSynced) {
      await _syncPartner(partner, user, company, forceNewToken: false);
      partner = (await partnerDao.getById(sale.partner)) ?? partner;
    }

    // ✅ sync vente (avec retry si error_partner_get)
    await _syncSaleOrderWithPartnerRetry(sale, partner, user, company);
  }

  // ─────────────────────────────────────────────
  //         SYNC SALE (avec retry partenaire)
  // ─────────────────────────────────────────────
  Future<void> _syncSaleOrderWithPartnerRetry(
      SaleOrder sale,
      ResPartner partner,
      User user,
      Company company,
      ) async {
    // 1er essai
    final status1 = await _syncSaleOrderReturnStatus(sale, partner, user, company);
    if (status1 == null) return; // ok + update effectué

    // Si le serveur dit "partner introuvable" -> on force une resync partenaire avec nouveau token
    if (status1 == 'error_partner_get') {
      log('[SALE SYNC] 🔁 error_partner_get → resync partner forced then retry sale once');

      // Force nouveau token pour casser le token local incohérent serveur
      await _syncPartner(partner, user, company, forceNewToken: true);

      final refreshed = await partnerDao.getById(sale.partner);
      final ensured = refreshed ?? partner;

      final pt = (ensured.partnerToken ?? '').trim();
      if (pt.isEmpty) {
        throw Exception(
          'Resync partner effectué mais partner_token vide localement. '
              '➡️ Vérifie PartnerDao.update(copyWith(partnerToken: ...)).',
        );
      }

      // 2e essai (unique)
      final status2 = await _syncSaleOrderReturnStatus(sale, ensured, user, company);
      if (status2 == null) return;

      // si encore error_partner_get, on arrête (côté serveur il y a un vrai problème de mapping)
      throw Exception(
        'Synchronisation vente échouée après resync partner. status=$status2',
      );
    }

    // autres erreurs => on propage
    throw Exception('Synchronisation vente échouée. status=$status1');
  }

  // ─────────────────────────────────────────────
  //                 SYNC PARTNER
  // ─────────────────────────────────────────────
  Future<void> _syncPartner(
      ResPartner partner,
      User user,
      Company company, {
        required bool forceNewToken,
      }) async {
    final device = await AppConfig.deviceNumber();

    final usedCompanyToken = (company.companyToken ?? '').trim().isNotEmpty
        ? company.companyToken!.trim()
        : AppConfig.companyToken.trim();

    if (usedCompanyToken.isEmpty) {
      throw Exception('company_token vide. ➡️ AppConfig.companyToken doit être rempli après login.');
    }

    final ensuredLogin = (AppConfig.getCurrentUserLogin() ?? user.login).trim();
    if (ensuredLogin.isEmpty) {
      throw Exception('user_login vide. ➡️ AppConfig.getCurrentUserLogin() et User.login sont vides.');
    }

    // ✅ token :
    // - normal : réutiliser si présent
    // - forced : générer nouveau pour recoller au serveur
    final ensuredPartnerToken = forceNewToken
        ? 'mob_${DateTime.now().millisecondsSinceEpoch}'
        : ((partner.partnerToken ?? '').trim().isNotEmpty
        ? partner.partnerToken!.trim()
        : 'mob_${DateTime.now().millisecondsSinceEpoch}');

    final body = <String, dynamic>{
      'partner_token': ensuredPartnerToken,
      'partner_name': (partner.nom ?? '').toString(),
      'partner_phone': (partner.phone ?? '').toString(),
      'partner_email': (partner.email ?? '').toString(),
      'partner_cni_cs_passport': (partner.cniCsPassport ?? '').toString(),
      'latitude': (partner.latitude ?? '').toString(),
      'longitude': (partner.longitude ?? '').toString(),
      'device_number': device.toString(),
      'user_login': ensuredLogin,
      'company_token': usedCompanyToken,
    };

    final result = await api.postLegacy(
      path: '/partner/create/synchronized',
      body: body,
      authorized: true,
    );

    final status = _extractLegacyStatus(result);
    final insertedId = _extractLegacyInsertedId(result);
    log('[PARTNER SYNC] force=$forceNewToken status=$status insertedId=${insertedId ?? "-"} result=${jsonEncode(result)}');

    if (status == 'ok' || status == 'error_partner_exist') {
      // ✅ FIX CRITIQUE :
      // enregistrer EXACTEMENT le token envoyé au serveur
      await partnerDao.update(
        partner.copyWith(
          state: 'synchronisé',
          partnerToken: ensuredPartnerToken,
        ),
      );
      return;
    }

    if (status == 'error_user_exist') {
      throw Exception(
        'Utilisateur non existant sur serveur (error_user_exist). '
            '➡️ Vérifie que user_login=$ensuredLogin existe côté backend.',
      );
    }

    final raw = result['raw'];
    if (status.isEmpty && raw != null) {
      throw Exception('Synchronisation partner échouée. raw=$raw');
    }

    throw Exception('Synchronisation partner échouée. status=$status');
  }

  // ─────────────────────────────────────────────
  //                 SYNC SALE (retour status)
  // ─────────────────────────────────────────────
  /// Retourne:
  /// - null si SUCCESS (ok / sale_exist / sale_line_empty) car update DB fait
  /// - sinon status (ex error_partner_get / error_product_stock / ...)
  Future<String?> _syncSaleOrderReturnStatus(
      SaleOrder sale,
      ResPartner partner,
      User user,
      Company company,
      ) async {
    final device = await AppConfig.deviceNumber();

    final lines = await saleOrderDao.getLinesForSale(sale);
    if (lines.isEmpty) {
      throw Exception('Impossible de synchroniser une vente sans lignes');
    }

    final usedCompanyToken = (company.companyToken ?? '').trim().isNotEmpty
        ? company.companyToken!.trim()
        : AppConfig.companyToken.trim();

    if (usedCompanyToken.isEmpty) {
      throw Exception('company_token vide. ➡️ AppConfig.companyToken doit être rempli après login.');
    }

    final ensuredLogin = (AppConfig.getCurrentUserLogin() ?? user.login).trim();
    if (ensuredLogin.isEmpty) {
      throw Exception('user_login vide pour la vente.');
    }

    final ensuredPartnerToken = (partner.partnerToken ?? '').trim();
    if (ensuredPartnerToken.isEmpty) {
      throw Exception(
        'partner_token vide pour la vente. ➡️ Le partner n’a pas été synchronisé correctement.',
      );
    }

    // ✅ sale_line legacy
    final saleLineValues = <Map<String, dynamic>>[];

    for (final l in lines) {
      final prod = await productDao.getById(l.product);
      if (prod == null) {
        throw Exception('Produit introuvable localement (id=${l.product})');
      }

      // ⚠️ adapte selon ton ProductModel si besoin
      final productCode = (prod.productCode).toString().trim();
      if (productCode.isEmpty) {
        throw Exception('Produit sans code (id=${l.product}). Impossible de sync vers le legacy.');
      }

      saleLineValues.add(<String, dynamic>{
        'product_ref': productCode,
        'quantity': l.quantity,
        'uom': l.uom.toString(),
        'price_unit': l.pu,
        'subtotal': l.subtotal,
      });
    }

    final saleLineLegacy = _buildLegacySaleLine(saleLineValues);

    log('[SALE SYNC] partner.id=${partner.id} partnerToken=${partner.partnerToken}');
    log('[SALE SYNC] sale_line legacy = $saleLineLegacy');

    final body = <String, dynamic>{
      'project_token': '',
      'partner_token': ensuredPartnerToken,
      'sale_token': (sale.saleorderToken ?? '').toString(),
      'latitude': (sale.latitude ?? '').toString(),
      'longitude': (sale.longitude ?? '').toString(),
      'name': sale.name.toString(),
      'amoun_total': sale.amountTotal.toString(), // legacy
      'date_order': sale.date.toString(),
      'type_sale': sale.typeSale.toString(),
      'zone': (sale.zone ?? '').toString(),
      'pricelist_token': sale.pricelistToken ?? '',
      'user_login': ensuredLogin,
      'device_number': device.toString(),
      'company_token': usedCompanyToken,
      'sale_line': saleLineLegacy, // ✅ string legacy
    };

    final result = await api.postLegacy(
      path: '/sale/synchronized',
      body: body,
      authorized: true,
    );

    final status = _extractLegacyStatus(result);
    if (status.isEmpty) {
      log('[SALE SYNC] ⚠️ status vide. result=${jsonEncode(result)}');
      if (result.containsKey('raw')) log('[SALE SYNC] raw=${result['raw']}');
    } else {
      log('[SALE SYNC] status=$status result=${jsonEncode(result)}');
    }

    if (status == 'ok' || status == 'error_sale_exist') {
      // 🔑 TOKEN SERVEUR
      final serverSaleToken =
      (result['sale_token'] ??
          result['token'] ??
          sale.saleorderToken ??
          '').toString();

      final serverName = (result['name'] ?? '').toString();

      final updated = sale.copyWith(
        name: serverName.isEmpty ? sale.name : serverName,
        saleorderToken: serverSaleToken.isNotEmpty
            ? serverSaleToken
            : sale.saleorderToken,
        isSynchronized: 1,
        state: 'synchronisé',
        stateOnServer: 'synchronisé',
      );

      await saleOrderDao.update(updated);
      return null;
    }


    if (status == 'error_sale_line_empty') {
      final updated = sale.copyWith(
        isSynchronized: 1,
        state: 'synchronisé',
        stateOnServer: 'synchronisé',
      );
      await saleOrderDao.update(updated);
      return null;
    }

    if (status == 'error_product_stock') {
      throw Exception('Stock indisponible pour un produit');
    }

    if (status == 'error_product_pu_limit') {
      throw Exception('Certains produits sont en dessous du prix limite');
    }

    final raw = result['raw'];
    if (status.isEmpty && raw != null) {
      throw Exception('Synchronisation vente échouée. raw=$raw');
    }

    return status; // <- important pour le retry partner_get
  }
}

// ─────────────────────────────────────────────
//          Helpers Legacy status / id
// ─────────────────────────────────────────────
String _extractLegacyStatus(Map<String, dynamic> result) {
  final direct = (result['status'] ?? '').toString().trim();
  if (direct.isNotEmpty) return direct;

  final r = result['resultat'];
  if (r is List && r.isNotEmpty && r.first is Map) {
    final m = Map<String, dynamic>.from(r.first as Map);
    final nested = (m['status'] ?? '').toString().trim();
    if (nested.isNotEmpty) return nested;
  }

  return '';
}

String _buildLegacySaleLine(List<Map<String, dynamic>> lines) {
  String asNum(dynamic v) {
    if (v == null) return "0";
    if (v is num) return v.toString();
    final s = v.toString().trim();
    if (s.isEmpty) return "0";
    return s.replaceAll(',', '.');
  }

  String asText(dynamic v) {
    if (v == null) return "";
    return v.toString().replaceAll("'", "\\'");
  }

  final parts = lines.map((l) {
    final productRef = asText(l['product_ref']);
    final qty = asNum(l['quantity']);
    final uom = asText(l['uom']);
    final pu = asNum(l['price_unit']);
    final sub = asNum(l['subtotal']);

    return "{'product_ref':'$productRef',"
        "'quantity':$qty,"
        "'uom':'$uom',"
        "'price_unit':$pu,"
        "'subtotal':$sub}";
  }).toList();

  return parts.join(';') + ';';
}

int? _extractLegacyInsertedId(Map<String, dynamic> result) {
  final r = result['resultat'];
  if (r is List && r.isNotEmpty && r.first is Map) {
    final m = Map<String, dynamic>.from(r.first as Map);
    final v = m['id_insert'];
    if (v is int) return v;
    return int.tryParse(v?.toString() ?? '');
  }
  return null;
}

/// ✅ Extension de compatibilité : envoi form-urlencoded vers le legacy
extension LegacyBackendApiCompat on LegacyBackendApi {
  Future<Map<String, dynamic>> postLegacy({
    required String path,
    required Map<String, dynamic> body,
    bool authorized = false,
  }) async {
    final base = AppConfig.baseHttpBase;
    final uri = Uri.parse('$base$path');

    final headers = <String, String>{
      'Content-Type': 'application/x-www-form-urlencoded; charset=utf-8',
      'Accept': 'application/json',
      'Connection': 'close',
    };

    if (authorized) {
      final auth = AppConfig.serverAuthToken.trim();
      if (auth.isNotEmpty) headers['Authorization'] = auth;
    }

    final form = <String, String>{};
    body.forEach((k, v) {
      if (v == null) return;

      if (v is String) {
        form[k] = v;
        return;
      }
      if (v is List || v is Map) {
        form[k] = jsonEncode(v);
      } else {
        form[k] = v.toString();
      }
    });

    final resp = await http.post(uri, headers: headers, body: form);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Erreur HTTP ${resp.statusCode} sur $path: ${resp.body}');
    }

    if (resp.body.isEmpty) return <String, dynamic>{};

    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'raw': decoded};
    } catch (_) {
      return {'raw': resp.body};
    }
  }
}
