import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../../core/network/legacy_backend_api.dart';
import '../../../core/network/legacy_sync_service.dart';
import '../../../routes/app_routes.dart';
import '../../auth/services/first_time_sync_service.dart';
import '../../products/data/product_dao.dart';
import '../../contacts/data/partner_dao.dart'; // ✅ nouveau

// Petit modèle pour un item de menu
class MenuItemModel {
  final String label;
  final IconData icon;
  final String route;
  const MenuItemModel({required this.label, required this.icon, required this.route});
}

class DashboardController extends GetxController {
  final box = GetStorage();

  final LegacyBackendApi api;
  final LegacySyncService sync;
  final FirstTimeSyncService? firstSync;

  DashboardController({required this.api,required this.sync, this.firstSync});

  // Infos UI
  final RxString displayName = ''.obs;
  final RxString role = ''.obs;

  // Menus autorisés suivant le rôle
  final RxList<MenuItemModel> menus = <MenuItemModel>[].obs;

  // === KPI dynamiques ===
  final _productDao = ProductDao();
  final _partnerDao = PartnerDao();                 // ✅ nouveau

  final RxInt productCount   = 0.obs;
  final RxInt customersCount = 0.obs;               // ✅ nouveau
  final RxInt countResPartnerAll = 0.obs;               // ✅ nouveau
  final RxInt employeesCount = 0.obs;

  get currentUserId => null;

  get currentUserLogin => null;               // ✅ nouveau

  @override
  void onInit()async {
    super.onInit();

    // Récupère ce qui a été écrit au login
    displayName.value = box.read<String>('display_name') ?? 'Utilisateur';
    role.value        = box.read<String>('role') ?? '';
    var email       = box.read<String>('email') ?? 'email';

    // Construit la grille de menus selon le rôle
    _buildMenusForRole(role.value);

    // Assure les schémas puis charge les KPI
    Future.wait([
      _productDao.ensureSchema(),
      _partnerDao.ensureSchema(),
    ]).then((_) => refreshCounts());


 /*   await firstSync!.run(
      nameUser: displayName.value,
      userLogin: email,
      onStep: (m) => print(m),
    );*/
  }

  /// Recharge les KPI (appelé au démarrage et après synchro)
  Future<void> refreshCounts() async {
    final r = role.value;
    final int? uid = box.read<int>('uid');

    productCount.value = await _productDao.count();

    // 🔐 sécurité null
    if (r == 'admin' || uid == null) {
      customersCount.value = await _partnerDao.countAll();
    } else {
      customersCount.value = await _partnerDao.countByUser(uid);
    }
  }



  void _buildMenusForRole(String r) {
    // ⚠️ R ignoré volontairement
    final items = <MenuItemModel>[
      MenuItemModel(
        label: 'Projets',
        icon: Icons.work_outline_rounded,
        route: Routes.projects,
      ),
      MenuItemModel(
        label: 'Tâches',
        icon: Icons.checklist_rounded,
        route: Routes.tasks,
      ),
      MenuItemModel(
        label: 'Produits',
        icon: Icons.shopping_bag_outlined,
        route: Routes.products,
      ),
      MenuItemModel(
        label: 'Contacts',
        icon: Icons.contacts_outlined,
        route: Routes.partners,
      ),
      MenuItemModel(
        label: 'Ventes marketing',
        icon: Icons.campaign,
        route: Routes.marketingSaleForm,
      ),
      MenuItemModel(
        label: 'Ventes',
        icon: Icons.receipt_long,
        route: Routes.salesList,
      ),
      MenuItemModel(
        label: 'Paiements',
        icon: Icons.payments,
        route: Routes.paiements,
      ),
      MenuItemModel(
        label: 'Journaux',
        icon: Icons.assessment,
        route: Routes.journals,
      ),
    ];

    menus.assignAll(items);
  }


}
