// lib/modules/products/controllers/products_controller.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/network/odoo_rpc.dart';
import '../data/product_dao.dart';
import '../data/product_model.dart';

class ProductsController extends GetxController {
  final ProductDao dao = ProductDao();

  // UI state
  final RxBool loading = false.obs;
  final RxBool syncing = false.obs;
  final RxString query = ''.obs;

  // Tri & filtres
  final RxString currentSort = 'name_asc'.obs;
  final RxSet<String> activeFilters = <String>{}.obs;

  // Liste & pagination
  final RxList<Product> items = <Product>[].obs;
  final ScrollController scrollCtrl = ScrollController();
  final int pageSize = 50;
  int _offset = 0;
  bool _hasMore = true;
  bool get hasMore => _hasMore;

  // Compteurs
  final RxInt totalCount = 0.obs;

  Timer? _debounce;
  int _stamp = 0;

  // ================= INIT =================
  @override
  void onInit() {
    super.onInit();

    ever<String>(query, (_) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 250), refreshList);
    });

    scrollCtrl.addListener(() {
      if (scrollCtrl.position.pixels >=
          scrollCtrl.position.maxScrollExtent - 200 &&
          _hasMore &&
          !loading.value) {
        loadMore();
      }
    });
  }

  @override
  void onReady() async {
    await dao.ensureSchema();
    await _updateTotal();
    await refreshList();
    super.onReady();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    scrollCtrl.dispose();
    super.onClose();
  }

  // ================= QUERY =================
  void setQuery(String q) => query.value = q;

  // ================= COUNTERS =================
  Future<void> _updateTotal() async {
    try {
      totalCount.value = await dao.count();
    } catch (_) {
      totalCount.value = 0;
    }
  }

  // ================= LIST =================
  Future<void> refreshList() async {
    _offset = 0;
    _hasMore = true;
    items.clear();
    await _updateTotal();
    await loadMore(); // SQLITE ONLY
  }


  Future<void> loadMore() async {
    if (!_hasMore || loading.value) return;
    loading.value = true;

    final myStamp = _stamp;
    final q = query.value.trim();

    try {
      final page = await dao.page(
        q: q.isEmpty ? null : q,
        limit: pageSize,
        offset: _offset,
      );

      if (myStamp != _stamp) return;

      final filtered = page.where((p) {
        if (activeFilters.contains('low_stock') &&
            (p.productQty ?? 0) >= 5) return false;
        return true;
      }).toList();

      filtered.sort((a, b) {
        switch (currentSort.value) {
          case 'name_desc':
            return b.productName
                .toLowerCase()
                .compareTo(a.productName.toLowerCase());
          case 'price_asc':
            return (a.productPriceUnit ?? 0)
                .compareTo(b.productPriceUnit ?? 0);
          case 'price_desc':
            return (b.productPriceUnit ?? 0)
                .compareTo(a.productPriceUnit ?? 0);
          case 'qty_desc':
            return (b.productQty ?? 0).compareTo(a.productQty ?? 0);
          default:
            return a.productName
                .toLowerCase()
                .compareTo(b.productName.toLowerCase());
        }
      });

      items.addAll(filtered);
      _offset += page.length;
      _hasMore = page.length == pageSize;
    } finally {
      if (myStamp == _stamp) {
        loading.value = false;
      }
    }
  }

  // ================= TRI & FILTRES =================
  void changeSort(String v) {
    if (currentSort.value == v) return;
    currentSort.value = v;
    refreshList();
  }

  void toggleFilter(String key) {
    if (activeFilters.contains(key)) {
      activeFilters.remove(key);
    } else {
      activeFilters.add(key);
    }
    refreshList();
  }

  // ================= SYNC SERVEUR (COMME PARTNERS) =================
  Future<void> syncFromServer({int pageFetch = 200}) async {
    if (syncing.value) return;
    syncing.value = true;

    try {
      final touched = await dao.syncFromOdooJsonRpc(pageSize: pageFetch);

      Get.snackbar(
        'Synchro produits',
        'Importés / mis à jour : $touched',
        snackPosition: SnackPosition.BOTTOM,
      );

      await refreshList();
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Synchro produits : $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      syncing.value = false;
    }
  }


}
