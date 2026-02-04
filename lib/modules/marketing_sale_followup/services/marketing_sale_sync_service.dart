import 'dart:convert';
import 'dart:developer';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';

import '../data/dao_marketing_sale_followup.dart';
import '../data/marketing_sale_followup_model.dart';

import '../../auth/data/user_dao.dart';
import '../../products/data/product_dao.dart';
import 'sync_result.dart';

import '../../marketing_place/data/marketing_place_dao.dart';

class MarketingSaleSyncService {
  final DaoMarketingSaleFollowup saleDao;
  final UserDao userDao;
  final ProductDao productDao;
  final DaoMarketingPlace placeDao;

  MarketingSaleSyncService({
    required this.saleDao,
    required this.userDao,
    required this.productDao,
    required this.placeDao,
  });

  /// ============================================================
  /// 🔁 SYNCHRONISATION MARKETING (LEGACY HTTP)
  /// SAFE + IDENTIQUE LOGIQUEMENT À ANDROID
  /// ============================================================
  Future<SyncResult> sync(MarketingSaleFollowup sale) async {
    // 1️⃣ UTILISATEUR CONNECTÉ
    final user = await userDao.getCurrentUser();
    if (user == null || (user.login ?? '').isEmpty) {
      await _fail(sale, 'autorisation refusée', 'Utilisateur non connecté');
      return const SyncResult(
        success: false,
        message: 'Utilisateur non connecté',
      );
    }

    // 2️⃣ VALIDATIONS MÉTIER
    if (sale.product == null) {
      await _fail(sale, 'données invalides', 'Produit manquant');
      return const SyncResult(
        success: false,
        message: 'Produit manquant',
      );
    }

    if (sale.place == null) {
      await _fail(sale, 'données invalides', 'Point de vente manquant');
      return const SyncResult(
        success: false,
        message: 'Point de vente manquant',
      );
    }

    final product = await productDao.getById(sale.product!);
    if (product == null || (product.productCode ?? '').isEmpty) {
      await _fail(sale, 'produit invalide', 'Produit non attribué au point de vente');
      return const SyncResult(
        success: false,
        message: 'Produit non attribué au point de vente',
      );
    }

    final place = await placeDao.getMarketingPlaceById(sale.place!);
    if (place == null || (place.placeToken ?? '').isEmpty) {
      await _fail(sale, 'lieu invalide', 'Point de vente invalide');
      return const SyncResult(
        success: false,
        message: 'Point de vente invalide',
      );
    }

    final companyToken = AppConfig.companyToken.trim();
    if (companyToken.isEmpty) {
      await _fail(sale, 'configuration', 'Company token manquant');
      return const SyncResult(
        success: false,
        message: 'Configuration entreprise manquante',
      );
    }

    // 3️⃣ PAYLOAD
    final body = <String, String>{
      'project_token': '',
      'marketing_sale_token': sale.marketingsaleToken ?? '',
      'product_ref': product.productCode!,
      'quantity': sale.qty.toString(),
      'pu': sale.pu.toString(),
      'total': sale.amountTotal.toString(),
      'name': sale.name ?? '',
      'state': sale.state ?? '',
      'date': _formatDateForLegacy(sale.date ?? ''),
      'place': place.name ?? '',
      'place_token': place.placeToken!,
      'longitude': sale.longitude ?? '',
      'latitude': sale.latitude ?? '',
      'user_login': user.login!,
      'device_number': (await AppConfig.deviceNumber()).toString(),
      'company_token': companyToken,
    };

    final headers = {
      'Content-Type': 'application/x-www-form-urlencoded; charset=utf-8',
      'Accept': 'application/json',
      'Authorization': AppConfig.serverAuthToken,
    };

    final uri = Uri.parse('${AppConfig.baseHttpBase}/marketing/synchronized');

    final resp = await http.post(uri, headers: headers, body: body);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      await _fail(sale, 'erreur serveur', 'HTTP ${resp.statusCode}');
      return SyncResult(
        success: false,
        message: 'Erreur serveur (${resp.statusCode})',
      );
    }

    if (resp.body.isEmpty) {
      await _fail(sale, 'erreur serveur', 'Réponse vide');
      return const SyncResult(
        success: false,
        message: 'Réponse serveur vide',
      );
    }

    final json = jsonDecode(resp.body);

    // AUTORISATION
    if (json.containsKey('authorisation_auth')) {
      await _fail(
        sale,
        'autorisation refusée',
        json['authorisation_auth'].toString(),
      );
      return SyncResult(
        success: false,
        message: json['authorisation_auth'].toString(),
      );
    }

    // RESULTAT
    final resultat = json['resultat'];
    if (resultat is List && resultat.isNotEmpty) {
      final status = resultat.first['status']?.toString();

      if (status == 'ok' || status == 'error_mark_exist') {
        sale
          ..state = 'synchronisé'
          ..stateOnServer = 'synchronisé'
          ..isSynchronized = 1;

        await saleDao.update(sale);
        return const SyncResult(
          success: true,
          message: 'Vente marketing synchronisée',
        );
      }

      await _fail(sale, 'non synchronisé', status ?? 'Erreur serveur');
      return SyncResult(
        success: false,
        message: status ?? 'Erreur serveur',
      );
    }

    await _fail(sale, 'erreur serveur', 'Réponse inattendue');
    return const SyncResult(
      success: false,
      message: 'Réponse serveur inattendue',
    );
  }


  // ─────────────────────────────────────────────
  // 🔴 ÉCHEC CENTRALISÉ
  // ─────────────────────────────────────────────
  Future<void> _fail(
      MarketingSaleFollowup sale,
      String state,
      String serverMsg,
      ) async {
    sale
      ..state = state
      ..stateOnServer = serverMsg
      ..isSynchronized = 0;

    await saleDao.update(sale);
  }

  /// Format attendu par le backend legacy : DD-MM-YYYY
  String _formatDateForLegacy(String isoDate) {
    // isoDate attendu : YYYY-MM-DD
    final parts = isoDate.split('-');
    if (parts.length != 3) return isoDate;

    final yyyy = parts[0];
    final mm = parts[1];
    final dd = parts[2];

    return '$dd-$mm-$yyyy';
  }

}
