import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:oneprice/modules/sales/data/sale_order_dao.dart';
import 'package:uuid/uuid.dart';

import '../../../core/db/app_db.dart';
import '../../../core/config/app_config.dart';

// DAO & models
import '../../contacts/data/partner_dao.dart';
import '../../contacts/data/partner_model.dart';

import '../../caisse/data/caisse_dao.dart';
import '../../caisse/data/caisse_model.dart';

import '../../sales/data/sale_order_model.dart';
import '../data/paiement_dao.dart';
import '../data/paiement_model.dart';
import '../services/paiement_sync_service.dart';

class PaiementController extends GetxController {
  final PaiementDao paiementDao;
  final PaiementSyncService syncService;
  final SaleOrderDao saleOrderDao;

  final int? saleOrderId;
  final String saleOrderToken;
  final String saleOrderName;
  final String nature;
  final int? partnerId;

  final PartnerDao partnerDao = PartnerDao();
  final JournalDao journalDao = JournalDao();

  // =============================
  // 🔑 CONTEXTE UTILISATEUR
  // =============================
  final _box = GetStorage();
  final currentUserName  = ''.obs;
  final currentUserLogin = ''.obs;
  final currentUserId    = RxnInt();
  final currentUserCity  = ''.obs;

  // =============================
  // 🔒 CAISSE AUTO / LOCK
  // =============================
  final isCaisseLocked = false.obs;

  // =============================
  // FORM CONTROLLERS
  // =============================
  final montantCtrl = TextEditingController();
  final dateCtrl    = TextEditingController();
  final numeroCtrl  = TextEditingController();

  final formKey = GlobalKey<FormState>();

  // =============================
  // LISTES
  // =============================
  final partners = <ResPartner>[].obs;
  final caisses  = <Journal>[].obs;

  // =============================
  // SÉLECTIONS
  // =============================
  final selectedPartner = Rxn<ResPartner>();
  final selectedCaisse  = Rxn<Journal>();
  final selectedType    = 'client'.obs;

  // =============================
  // UI STATE
  // =============================
  final isLoading = false.obs;
  final paiementsSynced = <Paiement>[].obs;

  PaiementController({
    required this.paiementDao,
    required this.syncService,
    required this.saleOrderId,
    required this.saleOrderDao,
    required this.saleOrderName,
    required this.saleOrderToken,
    this.partnerId,
    this.nature = 'sale',
  });

  // =========================================================
  // INIT
  // =========================================================
  @override
  void onInit() {
    super.onInit();
    _initForm();
  }

  @override
  void onClose() {
    montantCtrl.dispose();
    dateCtrl.dispose();
    numeroCtrl.dispose();
    super.onClose();
  }

  Future<void> _initForm() async {
    isLoading.value = true;
    await AppDb.instance;

    // 1) USER
    currentUserName.value  = _box.read<String>('display_name') ?? '';
    currentUserLogin.value = _box.read<String>('username') ?? '';
    final uid = _box.read('uid');
    if (uid is int) currentUserId.value = uid;
    if (uid is num) currentUserId.value = uid.toInt();

    // 2) PARTNERS
    await partnerDao.ensureSchema();
    partners.assignAll(await partnerDao.getAll());
    if(partnerId != null) {
      final match =partners.firstWhereOrNull(
          (p)=> p.id == partnerId,
      );

      if(match != null) {
        selectedPartner.value = match;
      }
    }
    partners.assignAll(await partnerDao.getAll());
    await _autoSelectPartnerFromSale();


    // 3) CITY depuis res.partner
    await _loadUserCityFromPartner();

    // 4) CAISSES
    await journalDao.ensureSchema();
    final allCaisses = await journalDao.getAll();

    final city = currentUserCity.value.trim().toLowerCase();

    final filteredCaisses = filterCommercialCaisseByCity(
      allCaisses,
      city,
    );

    caisses.assignAll(filteredCaisses);

// auto-sélection + verrouillage
    if (filteredCaisses.isNotEmpty) {
      selectedCaisse.value = filteredCaisses.first;
      isCaisseLocked.value = true;
    }


    // 5) DATE
    final now = DateTime.now();
    dateCtrl.text =
    '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

    // 6) SYNCED PAYMENTS
    await _loadSyncedPaiements();

    isLoading.value = false;
  }


  ///AUTO SELECT PARTNER FROM SALE
  Future<void> _autoSelectPartnerFromSale() async {
    if (saleOrderId == null) return;

    final SaleOrder? sale =
    await saleOrderDao.getById(saleOrderId!);

    if (sale == null) return;

    final partner =
    partners.firstWhereOrNull((p) => p.id == sale.partner);

    if (partner != null) {
      selectedPartner.value = partner;
    }
  }



  // =========================================================
  // CITY → CAISSE AUTO
  // =========================================================
  Future<void> _loadUserCityFromPartner() async {
    final login = currentUserLogin.value.trim();
    if (login.isEmpty) return;

    final list = await partnerDao.getAllWhere(
      'email = ? OR phone = ?',
      [login, login],
      limit: 1,
    );

    if (list.isNotEmpty) {
      final city = list.first.city;
      if (city != null && city.trim().isNotEmpty) {
        currentUserCity.value = city.trim().toLowerCase();
      }
    }
  }

  void _autoSelectCaisseByCity(List<Journal> allCaisses) {
    if (currentUserCity.value.isEmpty) return;

    final city = currentUserCity.value;

    final match = allCaisses.firstWhereOrNull(
          (j) => (j.name ?? '').toLowerCase().contains(city),
    );

    if (match != null) {
      selectedCaisse.value = match;
      isCaisseLocked.value = true;
    }
  }

  // =========================================================
  // UI HANDLERS
  // =========================================================
  void onTypeChanged(String? v) {
    if (v != null) {
      selectedType.value = v;
      numeroCtrl.clear();
    }
  }

  void onPartnerChanged(ResPartner? p) {
    selectedPartner.value = p;
  }

  void onCaisseChanged(Journal? j) {
    if (!isCaisseLocked.value) {
      selectedCaisse.value = j;
    }
  }

  // =========================================================
  // VALIDATION
  // =========================================================
  bool _validateForm() {
    if (selectedPartner.value == null) {
      Get.snackbar('Partenaire', 'Choisis un partenaire');
      return false;
    }
    if (selectedCaisse.value == null) {
      Get.snackbar('Caisse', 'Choisis une caisse');
      return false;
    }
    if (montantCtrl.text.trim().isEmpty) {
      Get.snackbar('Montant', 'Saisis un montant');
      return false;
    }
    if (dateCtrl.text.trim().isEmpty) {
      Get.snackbar('Date', 'Saisis une date');
      return false;
    }
    return true;
  }

  // =========================================================
  // SAVE LOCAL
  // =========================================================
  Future<void> _generateNumeroIfEmpty() async {
    if (numeroCtrl.text.isNotEmpty) return;
    final maxId = await paiementDao.getMaxId();
    numeroCtrl.text =
    selectedType.value == 'client'
        ? 'CUST.IN${maxId + 1}'
        : 'SUPP.OUT${maxId + 1}';
  }

  Future<Paiement?> savePaiementLocal() async {
    if (!_validateForm()) return null;

    await _generateNumeroIfEmpty();

    final montant =
        double.tryParse(montantCtrl.text.replaceAll(',', '.')) ?? 0.0;

    final paiement = Paiement(
      id: null,
      name: numeroCtrl.text,
      date: dateCtrl.text,
      partner: selectedPartner.value!.id!,
      company: int.tryParse(AppConfig.companyId) ?? 1,
      user: currentUserId.value ?? 0,
      isSynchronized: 0,
      amountTotal: montant,
      paiementToken: const Uuid().v4(),
      state: 'non sync',
      stateOnServer: 'non sync',
      saleorder: saleOrderId,
      latitude: null,
      longitude: null,
      type: selectedType.value,
      nature: nature,
      saleOrderToken: saleOrderToken,
      purchase: null,
      caisse: selectedCaisse.value!.id,
    );

    return await paiementDao.insert(paiement);
  }

  // =========================================================
  // SYNC
  // =========================================================
  Future<void> _loadSyncedPaiements() async {
    paiementsSynced.assignAll(await paiementDao.getSynced());
  }

  Future<void> saveAndSyncCombined() async {
    final local = await savePaiementLocal();
    if (local == null) return;

    try {
      await syncService.syncPaiement(local);
      await _loadSyncedPaiements();
      Get.snackbar('Succès', 'Paiement enregistré et synchronisé');
    } catch (e) {
      Get.snackbar(
        'Synchro',
        'Enregistré localement, mais échec synchro',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  List<Journal> filterCommercialCaisseByCity(
      List<Journal> allCaisses,
      String city,
      ) {
    final c = city.toLowerCase();

    return allCaisses.where((j) {
      final name = (j.name ?? '').toLowerCase();

      return name.startsWith('recette commerciale') &&
          name.contains(c);
    }).toList();
  }

}
