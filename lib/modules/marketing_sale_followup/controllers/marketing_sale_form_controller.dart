import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/config/app_config.dart';
import '../../marketing_place/services/marketing_place_sync_service.dart';
import '../data/dao_marketing_sale_followup.dart';
import '../data/marketing_sale_followup_model.dart';
import '../services/marketing_sale_sync_service.dart';
import 'package:get_storage/get_storage.dart';
import '../../../core/network/legacy_backend_api.dart';


import '../../products/data/product_dao.dart';
import '../../products/data/product_model.dart';
import '../../marketing_place/data/marketing_place_dao.dart';
import '../../marketing_place/data/marketing_place_model.dart';
import '../../auth/data/user_dao.dart';

class MarketingSaleFormController extends GetxController {
  // ================= DEPENDENCIES =================
  final DaoMarketingSaleFollowup saleDao;
  final ProductDao productDao;
  final DaoMarketingPlace placeDao;
  final MarketingSaleSyncService syncService;
  final UserDao userDao;
  final LegacyBackendApi api;


  MarketingSaleFormController({
    required this.saleDao,
    required this.productDao,
    required this.placeDao,
    required this.syncService,
    required this.userDao,
    required this.api,
  });

  final GetStorage box = GetStorage();

  // ================= STATE =================
  final loading = false.obs;
  final sale = Rxn<MarketingSaleFollowup>();

  final products = <Product>[].obs;
  final places = <MarketingPlace>[].obs;

  // ================= CONTROLLERS =================
  final nameCtrl = TextEditingController();
  final dateCtrl = TextEditingController();
  final productCtrl = TextEditingController();
  final placeCtrl = TextEditingController();
  final qtyCtrl = TextEditingController();
  final puCtrl = TextEditingController();
  final totalCtrl = TextEditingController();

  final RxBool isDetailMode = false.obs;
  int? saleId;

  bool get isSynced => sale.value?.isSynchronized == 1;

  // ================= INIT =================
  @override
  void onInit() {
    super.onInit();

    final args = Get.arguments;
    debugPrint('📦 MarketingSaleForm args = $args');

    if (args is int) {
      saleId = args;
      isDetailMode.value = true;
    } else {
      isDetailMode.value = false;
    }

    qtyCtrl.addListener(_recalcTotal);
    puCtrl.addListener(_recalcTotal);

    _initAsync();
  }


  Future<void> _initAsync() async {
    loading.value = true;

    // 1️⃣ CHARGER LA VENTE EXISTANTE SI ID FOURNI
    if (isDetailMode.value && saleId != null) {
      await _loadExistingSale(saleId!);
    } else {
      await _initNewSale();
    }

    // 2️⃣ CHARGER LES DONNÉES ANNEXES
    products.assignAll(await productDao.getAll());
    places.assignAll(await placeDao.getAll());

    loading.value = false;
  }




  /// ================= NOUVELLE VENTE =================
  Future<void> _initNewSale() async {
    final maxId = await saleDao.getMaxId();
    final now = DateTime.now();

    final s = MarketingSaleFollowup(
      name: 'SV.HOT${maxId + 1}',
      date:
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      heure:
      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      marketingsaleToken: '${maxId}_${now.millisecondsSinceEpoch}',
      state: 'Brouillon',
      isSynchronized: 0,
    );

    sale.value = s;
    nameCtrl.text = s.name!;
    dateCtrl.text = s.date!;
  }

  // ================= CALCUL =================
  void _recalcTotal() {
    final q = double.tryParse(qtyCtrl.text) ?? 0;
    final p = double.tryParse(puCtrl.text) ?? 0;
    totalCtrl.text = (q * p).toStringAsFixed(0);
  }

  // ================= CHARGEMENT EXISTANT =================
  Future<void> _loadExistingSale(int id) async {
    final s = await saleDao.getById(id);

    if (s == null) {
      Get.snackbar('Erreur', 'Vente marketing introuvable');
      Get.back();
      return;
    }

    sale.value = s;

    nameCtrl.text = s.name ?? '';
    dateCtrl.text = s.date ?? '';
    qtyCtrl.text = s.qty?.toString() ?? '';
    puCtrl.text = s.pu?.toString() ?? '';
    totalCtrl.text = s.amountTotal?.toStringAsFixed(0) ?? '';

    if (s.product != null) {
      final p = await productDao.getById(s.product!);
      if (p != null) {
        productCtrl.text = p.productName ?? '';
      }
    }

    if (s.place != null) {
      final pl = await placeDao.getMarketingPlaceById(s.place!);
      if (pl != null) {
        placeCtrl.text = pl.name ?? '';
      }
    }
    debugPrint('🧪 MarketingSaleForm loaded with id=$saleId');

  }


  // ================= SELECTION =================
  void onProductSelected(Product p) {
    if (sale.value == null) return;
    sale.value = sale.value!..product = p.id;
    productCtrl.text = p.productName ?? '';
  }

  void onPlaceSelected(MarketingPlace p) {
    if (sale.value == null) return;
    sale.value = sale.value!..place = p.id;
    placeCtrl.text = p.name ?? '';
  }

  Future<void> refreshPlacesIfNeeded() async {
    final companyToken = AppConfig.companyToken;

    final device = box.read<String>('device_number') ?? '';

    final service = MarketingPlaceSyncService(api);

    await service.sync(
      device: device,
      companyToken: companyToken,
    );
    debugPrint('🧪 company_token from box = ${box.read('company_token')}');
    debugPrint('🧪 company_token from AppConfig = ${AppConfig.companyToken}');

    // Recharger la liste locale
    places.assignAll(await placeDao.getAll());
  }


  // ================= SAVE + SYNC =================
  Future<void> saveAndSync() async {
    if (sale.value == null) return;

    final user = await userDao.getCurrentUser();
    if (user == null) {
      Get.snackbar(
        'Connexion requise',
        'Veuillez vous reconnecter',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (sale.value!.product == null || sale.value!.place == null) {
      Get.snackbar(
        'Données manquantes',
        'Produit et point de vente requis',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    loading.value = true;

    final s = sale.value!
      ..user = user.id
      ..company = user.companyId
      ..qty = double.tryParse(qtyCtrl.text) ?? 0
      ..pu = double.tryParse(puCtrl.text) ?? 0
      ..amountTotal = double.tryParse(totalCtrl.text) ?? 0;

    sale.value = s.id == null
        ? await saleDao.insert(s)
        : await saleDao.update(s);

    final result = await syncService.sync(sale.value!);

    loading.value = false;

    if (result.success) {
      Get.snackbar(
        'Succès',
        result.message,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } else {
      Get.snackbar(
        'Non synchronisé',
        'Vente enregistrée mais non synchronisée\n${result.message}',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
      );
    }
  }

  // ================= CLEANUP (PLACÉ AU BON ENDROIT) =================
  @override
  void onClose() {
    qtyCtrl.removeListener(_recalcTotal);
    puCtrl.removeListener(_recalcTotal);

    nameCtrl.dispose();
    dateCtrl.dispose();
    productCtrl.dispose();
    placeCtrl.dispose();
    qtyCtrl.dispose();
    puCtrl.dispose();
    totalCtrl.dispose();

    super.onClose();
  }
}
