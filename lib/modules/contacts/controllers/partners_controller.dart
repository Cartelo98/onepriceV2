// lib/modules/partners/controllers/partners_controller.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/partner_dao.dart';
import '../data/partner_model.dart';

class PartnersController extends GetxController {
  final PartnerDao dao = PartnerDao();

  // UI state
  final RxBool loading  = false.obs;
  final RxBool syncing  = false.obs;
  final RxString query  = ''.obs;
  final RxString segment = 'all'.obs;

  // Liste & pagination
  final RxList<ResPartner> items = <ResPartner>[].obs;
  final ScrollController scrollCtrl = ScrollController();
  final int pageSize = 50;
  int _offset = 0;
  bool _hasMore = true;
  bool get hasMore => _hasMore;

  // Compteurs
  final RxInt total         = 0.obs;
  final RxInt cWithPhone    = 0.obs;
  final RxInt cWithEmail    = 0.obs;
  final RxInt cCustomers    = 0.obs;
  final RxInt cSuppliers    = 0.obs;
  final RxInt cCompanies    = 0.obs;
  final RxInt cPersons      = 0.obs;
  final RxInt cInCity       = 0.obs;

  // Anti course/retard (race guard)
  int _stamp = 0;
  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();

    // Debounce recherche pour fluidité
    ever<String>(query, (_) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 250), () => refreshList());
    });

    // Quand le segment change, on recharge
    ever<String>(segment, (_) => refreshList());

    // Scroll infini
    scrollCtrl.addListener(() {
      if (scrollCtrl.position.pixels >= scrollCtrl.position.maxScrollExtent - 200 &&
          _hasMore && !loading.value) {
        loadMore();
      }
    });
  }

  @override
  void onReady() async {
    await dao.ensureSchema();
    await _refreshCounters();
    await refreshList();
    super.onReady();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    scrollCtrl.dispose();
    super.onClose();
  }

  // ------- Actions depuis la vue -------
  void setQuery(String q) => query.value = q;

  void setSegment(String s) {
    if (segment.value == s) return;
    segment.value = s;
    if (scrollCtrl.hasClients) scrollCtrl.jumpTo(0);
  }

  Future<void> refreshList() async {
    _offset = 0;
    _hasMore = true;
    items.clear();
    _stamp++;                 // invalide les loads en cours
    await _refreshCounters(); // compteurs en haut toujours à jour
    await loadMore();         // charge la 1ère page
  }

  Future<void> refreshAll() async {
    await _refreshCounters();
    await refreshList();
  }

  // ------- Compteurs (rapides, SQLite) -------
  Future<void> _refreshCounters() async {
    try {
      final city = segment.value.startsWith('city:')
          ? segment.value.substring('city:'.length).trim()
          : null;
      final map = await dao.segmentedCounters(city: city);
      total.value       = map['total'] ?? 0;
      cWithPhone.value  = map['with_phone'] ?? 0;
      cWithEmail.value  = map['with_email'] ?? 0;
      cCustomers.value  = map['customers'] ?? 0;
      cSuppliers.value  = map['suppliers'] ?? 0;
      cPersons.value    = map['persons'] ?? 0;
      cCompanies.value  = map['companies'] ?? 0;
      cInCity.value     = map['in_city'] ?? 0;
    } catch (_) {
      // on ne bloque pas l'UI en cas d'erreur
    }
  }

  // ------- Chargement paginé avec garde anti-course -------
  Future<void> loadMore() async {
    if (!_hasMore || loading.value) return;
    loading.value = true;

    final myStamp = _stamp;
    final q = query.value.trim();
    final seg = segment.value;

    try {
      // WHERE dynamique selon le segment
      String where = '1=1';
      final List<Object?> args = [];

      switch (seg) {
        case 'with_phone':
          where += ' AND ${ResPartnerTable.phone} IS NOT NULL AND TRIM(${ResPartnerTable.phone}) <> ""';
          break;
        case 'with_email':
          where += ' AND ${ResPartnerTable.email} IS NOT NULL AND TRIM(${ResPartnerTable.email}) <> ""';
          break;
        case 'customers':
          where += ' AND ${ResPartnerTable.customerRank} > 0';
          break;
        case 'suppliers':
          where += ' AND ${ResPartnerTable.supplierRank} > 0';
          break;
        case 'companies':
          where += ' AND LOWER(${ResPartnerTable.companyType}) = "company"';
          break;
        case 'persons':
          where += ' AND LOWER(${ResPartnerTable.companyType}) = "person"';
          break;
        default:
          if (seg.startsWith('city:')) {
            final city = seg.substring('city:'.length).trim();
            if (city.isNotEmpty) {
              where += ' AND ${ResPartnerTable.city} LIKE ?';
              args.add('%$city%');
            }
          }
          break;
      }

      if (q.isNotEmpty) {
        where += ' AND (' +
            '${ResPartnerTable.nom}   LIKE ? OR ' +
            '${ResPartnerTable.email} LIKE ? OR ' +
            '${ResPartnerTable.phone} LIKE ?)';
        args.addAll(['%$q%', '%$q%', '%$q%']);
      }

      final page = await dao.getAllWhere(
        where,
        args,
        orderBy: '${ResPartnerTable.nom} COLLATE NOCASE ASC',
        limit: pageSize,
        offset: _offset,
      );

      if (myStamp != _stamp) return; // contexte changé

      items.addAll(page);
      _offset += page.length;
      _hasMore = page.length == pageSize;
    } finally {
      if (myStamp == _stamp) {
        loading.value = false;
      }
    }
  }

  // ------- Synchro serveur (optionnelle) -------
  Future<void> syncFromServer({int pageFetch = 200}) async {
    if (syncing.value) return;
    syncing.value = true;
    try {
      final touched = await dao.syncFromOdooJsonRpc(pageSize: pageFetch);
      Get.snackbar('Synchro partenaires', 'Importés/Mis à jour : $touched');
      await refreshAll();
    } catch (e) {
      Get.snackbar('Erreur', 'Synchro partenaires: $e');
    } finally {
      syncing.value = false;
    }
  }
}
