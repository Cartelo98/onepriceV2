import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:async';
import 'package:get_storage/get_storage.dart';

import '../../../core/config/app_config.dart';
import '../../../core/db/app_db.dart';

import '../../../routes/app_routes.dart';
import '../../contacts/data/partner_dao.dart';
import '../../contacts/data/partner_model.dart';

import '../../stock/services/stock_sync_service.dart';

import '../../auth/data/user_dao.dart';
import '../../auth/data/user_model.dart';

import '../data/sale_order_dao.dart';
import '../data/sale_order_model.dart';
import '../data/sale_order_line_model.dart';

import '../services/sale_order_sync_service.dart';
import '../../products/data/product_dao.dart';


import '../../paiement/data/paiement_dao.dart';


class SaleOrderController extends GetxController {
  final SaleOrderDao saleOrderDao;
  final SaleOrderSyncService syncService;
  final PaiementDao paiementDao;
  final StockConsumedSyncService stockSyncService;
  final PartnerDao partnerDao;
  final UserDao userDao;

  final _box = GetStorage();

  // ✅ Form controllers (créés dans onInit pour stabilité)
  late final TextEditingController numberCtrl;
  late final TextEditingController dateCtrl;
  late final TextEditingController totalCtrl;
  late final TextEditingController partnerTextCtrl;

  // ✅ FocusNodes : évite le bug "controller disposed" quand focus actif
  late final FocusNode numberFocus;
  late final FocusNode dateFocus;
  late final FocusNode totalFocus;
  late final FocusNode partnerFocus;

  // Selections
  final selectedUser = Rxn<User>();
  final selectedPartner = Rxn<ResPartner>();
  final selectedZone = ''.obs;

  // Vente + lignes
  final sale = Rxn<SaleOrder>();
  final lines = <SaleOrderLine>[].obs;

  // Paiement
  final alreadyPaid = 0.0.obs;
  final reste = 0.0.obs;

  bool get isSynced => sale.value?.isSynchronized == 1;


  // UI
  final isLoading = false.obs;
  final users = <User>[].obs;
  final zones = <String>[].obs;

  final productNames = <int, String>{}.obs;

  final int? saleId; // null => nouvelle vente

  SaleOrderController({
    required this.saleOrderDao,
    required this.syncService,
    required this.partnerDao,
    required this.paiementDao,
    required this.userDao,
    required this.stockSyncService,
    this.saleId,
  });

  @override
  void onInit() {
    super.onInit();

    numberCtrl = TextEditingController();
    dateCtrl = TextEditingController();
    totalCtrl = TextEditingController();
    partnerTextCtrl = TextEditingController();

    numberFocus = FocusNode();
    dateFocus = FocusNode();
    totalFocus = FocusNode();
    partnerFocus = FocusNode();

    _initForm();
  }

  /// ✅ helper utilisé par la View avant navigation/back/sync
  void unfocusAll() {
    try {
      numberFocus.unfocus();
      dateFocus.unfocus();
      totalFocus.unfocus();
      partnerFocus.unfocus();
      FocusManager.instance.primaryFocus?.unfocus();
    } catch (_) {}
  }

  @override
  void onClose() {
    // ✅ CRITIQUE : enlever focus avant dispose
    unfocusAll();

    numberCtrl.dispose();
    dateCtrl.dispose();
    totalCtrl.dispose();
    partnerTextCtrl.dispose();

    numberFocus.dispose();
    dateFocus.dispose();
    totalFocus.dispose();
    partnerFocus.dispose();

    super.onClose();
  }

  Future<void> _initForm() async {
    isLoading.value = true;
    await AppDb.instance;

    zones.assignAll([
      'CENTRE',
      'LITTORAL',
      'OUEST',
      'NORD-OUEST',
      'SUD-OUEST',
      'NORD',
      'EXTREME-NORD',
      'ADAMAOUA',
      'SUD',
      'EST',
    ]);

    // 1) Charger users
    final allUsers = await userDao.getAllUsers();
    users.assignAll(allUsers);

    // 2) Pré-sélection utilisateur connecté
    final uidRaw = _box.read('uid'); // int ou String
    final int? uid = (uidRaw is int) ? uidRaw : int.tryParse(uidRaw?.toString() ?? '');

    if (uid != null) {
      final found = users.firstWhereOrNull((u) => u.id == uid) ?? await userDao.byId(uid);
      if (found != null) {
        selectedUser.value = found;
        if (!users.any((e) => e.id == found.id)) {
          users.add(found);
        }
      }
    }

    // Date par défaut
    final now = DateTime.now();
    dateCtrl.text =
    '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

    if (saleId == null) {
      // Nouvelle vente
      final maxId = await saleOrderDao.getMaxId();
      numberCtrl.text = 'SO${maxId + 1}';
      totalCtrl.text = '0';
      alreadyPaid.value = 0;
      reste.value = 0;
      selectedZone.value = '';
    } else {
      // Edition
      final s = await saleOrderDao.getById(saleId!);
      if (s != null) {
        sale.value = s;

        numberCtrl.text = s.name;
        dateCtrl.text = s.date;
        totalCtrl.text = s.amountTotal.toStringAsFixed(0);
        selectedZone.value = s.zone ?? '';

        // Partner
        final p = await partnerDao.getById(s.partner);
        if (p != null) {
          selectedPartner.value = p;
          partnerTextCtrl.text = '${p.id} - ${p.nom}';
        }

        // Lines
        final l = await saleOrderDao.getLinesForSale(s);
        lines.assignAll(l);

        // Paiements
        final paid = (s.id != null) ? await saleOrderDao.getPaymentAmountForSale(s.id!) : 0.0;
        alreadyPaid.value = paid;
        reste.value = (s.amountTotal - paid).clamp(0, double.infinity);
      }
    }
    await loadProductNames();

    isLoading.value = false;
  }

  // ================== UI callbacks ==================
  void onZoneChanged(String? z) {
    if (z != null) selectedZone.value = z;
  }

  void onUserChanged(User? u) {
    selectedUser.value = u;
  }

  void onPartnerSelected(ResPartner p) {
    selectedPartner.value = p;
    partnerTextCtrl.text = '${p.id ?? ''} - ${p.nom ?? ''}';
  }

  // ================== LIGNES ==================

  Future<void> addLine(SaleOrderLine line) async {
    if (sale.value == null) {
      final created = await _saveSale(localOnly: true);
      if (created == null) return;
      sale.value = created;
    }

    final currentSale = sale.value!;
    final sid = currentSale.id;
    if (sid == null) {
      Get.snackbar('Vente', 'Impossible de récupérer l’ID de vente.');
      return;
    }

    final inserted = await saleOrderDao.insertLine(
      line.copyWith(saleorder: sid),
    );
    lines.add(inserted);
    _recomputeTotal();
  }

  Future<void> removeLine(SaleOrderLine line) async {
    await saleOrderDao.deleteLine(line);
    lines.removeWhere((l) => l.id == line.id);
    _recomputeTotal();
  }

  Future<void> loadProductNames() async {
    final productDao = Get.find<ProductDao>();
    final products = await productDao.getAll();

    final map = <int, String>{};
    for (final p in products) {
      if (p.id != null) {
        map[p.id!] = p.productName;
      }
    }

    productNames.assignAll(map);
  }


  void _recomputeTotal() {
    final total = lines.fold<double>(0, (sum, l) => sum + l.subtotal);
    totalCtrl.text = total.toStringAsFixed(0);

    final current = sale.value;
    if (current != null && current.id != null) {
      sale.value = current.copyWith(amountTotal: total);
    }

    reste.value = (total - alreadyPaid.value).clamp(0, double.infinity);
  }

  // ================== SAVE / DELETE ==================

  bool _validateHeader() {
    if (selectedUser.value == null) {
      Get.snackbar('Utilisateur', 'Sélectionne un utilisateur');
      return false;
    }
    if (selectedPartner.value == null) {
      Get.snackbar('Client', 'Sélectionne un client');
      return false;
    }
    if (numberCtrl.text.trim().isEmpty) {
      Get.snackbar('Numéro', 'Numéro de vente manquant');
      return false;
    }
    if (dateCtrl.text.trim().isEmpty) {
      Get.snackbar('Date', 'Date manquante');
      return false;
    }
    return true;
  }

  Future<SaleOrder?> _saveSale({bool localOnly = false}) async {
    if (!_validateHeader()) return null;

    final user = selectedUser.value!;
    final partner = selectedPartner.value!;

    final total = double.tryParse(totalCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final companyId = (partner.company != null && partner.company! > 0)
        ? partner.company!
        : AppConfig.companyIdInt; // fallback config

    final base = SaleOrder(
      id: sale.value?.id,
      name: numberCtrl.text,
      date: dateCtrl.text,
      partner: partner.id ?? 0,
      company: companyId,
      project: 0, // ✅ obligatoire dans ton model
      user: user.id, // ✅ id = odoo_id
      isSynchronized: 0,
      amountTotal: total,
      saleorderToken: sale.value?.saleorderToken ?? DateTime.now().millisecondsSinceEpoch.toString(),
      state: 'non syn',
      stateOnServer: 'en attente',
      latitude: sale.value?.latitude,
      longitude: sale.value?.longitude,
      avance: alreadyPaid.value,
      reste: reste.value,
      typeSale: 'sale',
      place: sale.value?.place,
      zone: selectedZone.value,
    );

    if (sale.value == null) {
      final inserted = await saleOrderDao.insert(base);
      sale.value = inserted;
      return inserted;
    } else {
      final id = sale.value!.id;
      if (id == null) return null;
      final updated = base.copyWith(id: id);
      await saleOrderDao.update(updated);
      sale.value = updated;
      return updated;
    }
  }

  Future<void> saveAndBackToList() async {
    final s = await _saveSale(localOnly: true);
    if (s != null) {
      unfocusAll();
      Get.back();
    }
  }

  Future<void> saveAndSync() async {
    unfocusAll();

    final currentUser = await userDao.getCurrentUser();
    if (currentUser == null || currentUser.id <= 0) {
      Get.snackbar(
        'Connexion requise',
        'Utilisateur non valide',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final s = await _saveSale(localOnly: true);
    if (s == null) return;

    // ✅ IMMUTABILITÉ RESPECTÉE
    final saleToSync = s.copyWith(
      user: currentUser.id, // ✅ ID ODOO (RESUSER.odoo_id)
    );

    try {
      isLoading.value = true;

      // 1️⃣ sync vente
      await syncService.syncSaleOrder(saleToSync);

      // 2️⃣ recharger depuis DB
      final refreshed = await saleOrderDao.getById(saleToSync.id!);
      if (refreshed != null) {
        sale.value = refreshed;
      }

      // 3️⃣ sync stock (background, non bloquant)
      unawaited(
        stockSyncService.syncForSale(
          sale: saleToSync,
          lines: lines.toList(),
          user: currentUser, // ✅ cohérent
        ),
      );

      if (isClosed) return;

      Get.snackbar(
        'Vente',
        'Synchronisation réussie',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    } catch (e, st) {
      debugPrint('[SYNC ERROR] $e');
      debugPrintStack(stackTrace: st);

      if (isClosed) return;

      Get.snackbar(
        'Erreur',
        _shortError(e),
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 5),
        maxWidth: 360,
      );
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }



  String _shortError(Object e) {
    final s = e.toString();
    final cleaned = s.replaceFirst('Exception: ', '').trim();
    const max = 140;
    if (cleaned.length <= max) return cleaned;
    return '${cleaned.substring(0, max)}…';
  }

  Future<SaleOrder?> saveHeaderOnly() async {
    return await _saveSale(localOnly: true);
  }

  Future<void> refreshLinesAndTotals() async {
    final s = sale.value;
    if (s == null || s.id == null) return;

    final l = await saleOrderDao.getLinesForSale(s);
    lines.assignAll(l);

    final paid = await saleOrderDao.getPaymentAmountForSale(s.id!);
    alreadyPaid.value = paid;

    _recomputeTotal();
  }

  Future<void> deleteSale() async {
    unfocusAll();

    final s = sale.value;
    final id = s?.id;
    if (id == null) return;

    await saleOrderDao.delete(s!);
    Get.back();
  }

  // ================== PAIEMENT ==================

  Future<void> openPaiement() async {
    unfocusAll();

    final s = sale.value;

    if (s == null || s.id == null) {
      Get.snackbar('Paiement', 'Vente invalide');
      return;
    }

    if (s.isSynchronized != 1) {
      Get.snackbar(
        'Paiement',
        'Veuillez synchroniser la vente avant le paiement',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if ((s.saleorderToken ?? '').isEmpty) {
      Get.snackbar(
        'Paiement',
        'Token de vente manquant',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    // ================================
    // ✅ NAVIGATION AVEC ATTENTE
    // ================================
    await Get.toNamed(
      Routes.paiements,
      arguments: {
        'saleOrderId': s.id,                // ✅ ID LOCAL (CRITIQUE)
        'saleOrderToken': s.saleorderToken, // ✅ TOKEN SERVEUR
        'saleOrderName': s.name,
        'nature': 'sale',
        'partnerId': s.partner,
      },
    );

    // ================================
    // ✅ RAFRAÎCHISSEMENT AU RETOUR
    // ================================
    await refreshLinesAndTotals();   // total vente
    await refreshPaiements();        // payé / reste
  }

  Future<void> refreshPaiements() async {
    final s = sale.value;
    if (s == null || s.id == null) return;

    // Total payé
    final paid = await paiementDao.sumPaidBySale(s.id!);
    alreadyPaid.value = paid;

    // Total vente (depuis le champ calculé)
    final total = double.tryParse(
      totalCtrl.text.replaceAll(',', '.'),
    ) ?? 0.0;

    // Reste à payer
    reste.value = (total - paid).clamp(0, double.infinity);
  }

}
