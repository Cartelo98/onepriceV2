import 'dart:developer';

import '../../../core/network/legacy_backend_api.dart';
import '../../../core/config/app_config.dart';

import '../data/stock_consumed_dao.dart';
import '../data/stock_consumed_model.dart';

import '../../sales/data/sale_order_model.dart';
import '../../sales/data/sale_order_line_model.dart';
import '../../auth/data/user_model.dart';

import '../../products/data/product_dao.dart';
import '../../project/data/project_dao.dart';

class StockConsumedSyncService {
  final LegacyBackendApi _api;
  final StockConsumedDao _stockDao;
  final ProductDao _productDao;
  final ProjectDao _projectDao;

  StockConsumedSyncService({
    LegacyBackendApi? api,
    StockConsumedDao? stockDao,
    ProductDao? productDao,
    ProjectDao? projectDao,
  })  : _api = api ?? LegacyBackendApi(),
        _stockDao = stockDao ?? StockConsumedDao(),
        _productDao = productDao ?? ProductDao(),
        _projectDao = projectDao ?? ProjectDao();

  // ============================================================
  // 🔹 Synchronisation d’un stock unique
  // (équivalent stockconsumedSendPost Android)
  // ============================================================
  Future<void> syncOne({
    required StockConsumed stock,
    required String companyToken,
    required String deviceNumber,
    required String projectToken,
    required String productRef,
    required String userLogin,
  }) async {
    final response = await _api.postForm(
      '/stock/synchronized',
      {
        'company_token': companyToken,
        'device_number': deviceNumber,
        'project_token': projectToken,
        'product_ref': productRef,
        'qty_init': stock.qtyInit.toString(),
        'qty_deliver': stock.qtyDeliver.toString(),
        'qty_consumed': stock.qtyConsumed.toString(),
        'qty_rest': stock.qtyRest.toString(),
        'stock_token': stock.stockToken,
        'date_stock': stock.dateConsumed,
        'user_login': userLogin,
      },
    );

    await _handleResult(stock, response);
  }

  // ===========================================================
  // 🔁 SYNC STOCK POUR UNE VENTE (BACKGROUND)
  // ===========================================================
  Future<void> syncForSale({
    required SaleOrder sale,
    required List<SaleOrderLine> lines,
    required User user,
  }) async {
    if (lines.isEmpty) return;

    final deviceNumber = await AppConfig.deviceNumber();
    final companyToken = AppConfig.companyToken;

    for (final line in lines) {
      try {
        // 1️⃣ Produit
        final product = await _productDao.getById(line.product);
        if (product == null || product.productCode == null) {
          log('[STOCK SYNC] produit introuvable: ${line.product}');
          continue;
        }

        // 2️⃣ Projet (optionnel)
        final project = sale.project > 0
            ? await _projectDao.getById(sale.project)
            : null;

        final projectToken = project?.projectToken ?? '';

        // 3️⃣ Création stock local
        final stock = StockConsumed(
          product: line.product,
          qtyInit: 0,
          qtyDeliver: 0,
          qtyConsumed: line.quantity,
          qtyRest: 0,
          company: sale.company,
          project: sale.project,
          user: user.id,
          dateConsumed: sale.date,
          isSynchronized: 0,
          state: 'non synchronisé',
          stockToken: DateTime.now().millisecondsSinceEpoch.toString(),
        );

        final saved = await _stockDao.insert(stock);

        // 4️⃣ Payload legacy STRICT
        final payload = {
          'project_token': projectToken,
          'product_ref': product.productCode,
          'qty_init': '0',
          'qty_deliver': '0',
          'qty_consumed': line.quantity.toString(),
          'qty_rest': '0',
          'stock_token': saved.stockToken,
          'date_stock': sale.date,
          'user_login': user.login,
          'device_number': deviceNumber,
          'company_token': companyToken,
        };

        // 5️⃣ Appel serveur
        final res = await _api.postForm('/stock/synchronized', payload);

        final resultat = res['resultat'];
        if (resultat is List && resultat.isNotEmpty) {
          final status = resultat.first['status'];

          if (status == 'ok' || status == 'error_stock_exist') {
            saved
              ..isSynchronized = 1
              ..state = 'synchronisé';
            await _stockDao.update(saved); // ✅ FIX
          } else {
            log('[STOCK SYNC] erreur serveur: $status');
          }
        }
      } catch (e, st) {
        log('[STOCK SYNC ERROR]', error: e, stackTrace: st);
      }
    }
  }

  // ============================================================
  // 🔹 Synchronisation de tous les stocks non synchronisés
  // ============================================================
  Future<void> syncAllPending({
    required String companyToken,
    required String deviceNumber,
    required Future<String> Function(int projectId) projectTokenResolver,
    required Future<String> Function(int productId) productRefResolver,
    required Future<String> Function(int userId) userLoginResolver,
  }) async {
    final stocks =
    await _stockDao.getAllWhere("state != 'synchronisé'");

    for (final stock in stocks) {
      try {
        await syncOne(
          stock: stock,
          companyToken: companyToken,
          deviceNumber: deviceNumber,
          projectToken: await projectTokenResolver(stock.project),
          productRef: await productRefResolver(stock.product),
          userLogin: await userLoginResolver(stock.user),
        );
      } catch (e) {
        log('[STOCK SYNC ERROR] ${stock.stockToken}', error: e);
      }
    }
  }

  // ============================================================
  // 🔹 Gestion résultat serveur (LEGACY STRICT)
  // ============================================================
  Future<void> _handleResult(
      StockConsumed stock,
      Map<String, dynamic> response,
      ) async {
    if (!response.containsKey('resultat')) return;

    final List resultat = response['resultat'];
    if (resultat.isEmpty) return;

    final status = resultat.first['status'];

    switch (status) {
      case 'ok':
      case 'error_stock_exist':
        stock
          ..isSynchronized = 1
          ..state = 'synchronisé';
        await _stockDao.update(stock);
        break;

      case 'error_project_get':
      case 'error_product_get':
      case 'error_product_stock':
      default:
        break;
    }
  }
}
