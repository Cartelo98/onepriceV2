import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../products/data/product_dao.dart';
import '../data/sale_order_dao.dart';
import '../data/sale_order_model.dart';
import '../services/sale_order_sync_service.dart';

class SaleOrderListController extends GetxController {
  final SaleOrderDao saleOrderDao;
  final SaleOrderSyncService syncService;

  // Storage (user context)
  final box = GetStorage();

  // État UI
  final loading = false.obs;
  final items = <SaleOrder>[].obs;
  final total = 0.obs;

  final _productDao = ProductDao();

  // Recherche
  final _allSales = <SaleOrder>[];
  final _query = ''.obs;

  SaleOrderListController({
    required this.saleOrderDao,
    required this.syncService,
  });

  @override
  void onInit() {
    super.onInit();
    fetchSales();
  }

  /// Charge les ventes depuis SQLite
  /// - admin : toutes les ventes
  /// - autre : uniquement ses ventes
  Future<void> fetchSales() async {
    loading.value = true;
    try {
      final int userId = box.read<int>('uid') ?? 0;
      final String role = box.read<String>('role') ?? '';

      final list = await saleOrderDao.getForUser(
        userId: userId,
        isAdmin: role == 'admin',
      );

      _allSales
        ..clear()
        ..addAll(list);

      _applyFilter();
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible de charger les ventes: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      loading.value = false;
    }
  }

  /// Mise à jour du texte de recherche
  void setQuery(String value) {
    _query.value = value;
    _applyFilter();
  }

  void _applyFilter() {
    final q = _query.value.trim().toLowerCase();

    if (q.isEmpty) {
      items.assignAll(_allSales);
    } else {
      items.assignAll(
        _allSales.where((s) {
          final name = s.name.toLowerCase();
          final zone = (s.zone ?? '').toLowerCase();
          return name.contains(q) || zone.contains(q);
        }),
      );
    }

    total.value = items.length;
  }

  /// Ouvre l’écran de création d’une nouvelle vente
  void createNewSale() {
    Get.toNamed('/sales/form');
  }

  /// Popup statistiques (basée UNIQUEMENT sur les ventes visibles)
  Future<void> showStatsDialog() async {
    // -----------------------------
    // VENTES
    // -----------------------------
    final all = _allSales;
    final synced = all.where((s) => s.isSynchronized == 1).length;
    final notSynced = all.length - synced;

    final montantTotal = all.fold<double>(
      0.0,
          (sum, s) => sum + s.amountTotal,
    );

    // -----------------------------
// PRODUITS (FILTRÉS PAR USER)
// -----------------------------
    final products = await _productDao.getAll();

// ventes visibles (déjà filtrées par rôle)
    final saleIds = _allSales
        .where((s) => s.id != null)
        .map((s) => s.id!)
        .toList();

    final soldProductIds =
    await saleOrderDao.getDistinctProductIdsForSales(saleIds);

    final soldProductsCount =
        products.where((p) => soldProductIds.contains(p.id)).length;

    final unsoldProductsCount =
        products.length - soldProductsCount;


    // -----------------------------
    // UI
    // -----------------------------
    Get.defaultDialog(
      title: 'Statistiques',
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '📊 VENTES',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text('Total ventes : ${all.length}'),
          Text('Synchronisées : $synced'),
          Text('Non synchronisées : $notSynced'),
          Text('Montant cumulé : ${montantTotal.toStringAsFixed(0)}'),

          const SizedBox(height: 12),
          const Text(
            '📦 PRODUITS',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text('Produits vendus : $soldProductsCount'),
          Text('Produits non vendus : $unsoldProductsCount'),
        ],
      ),
    );
  }
}
