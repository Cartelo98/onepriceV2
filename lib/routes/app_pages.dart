import 'package:get/get.dart';
import 'package:oneprice/modules/project/controllers/project_controller.dart';
import 'package:oneprice/modules/project/views/project_view.dart';
import 'package:oneprice/modules/task/views/task_view.dart';

import '../middlewares/auth_guard.dart';
import '../modules/auth/data/user_dao.dart';
import '../modules/caisse/data/caisse_dao.dart';
import '../modules/company/data/company_dao.dart';
import '../modules/contacts/data/partner_dao.dart';
import '../modules/marketing_sale_followup/binding/marketing_sale_list_binding.dart';
import '../modules/marketing_sale_followup/binding/marketing_sale_stats_binding.dart';
import '../modules/marketing_sale_followup/views/marketing_sale_list_view.dart';
import '../modules/marketing_sale_followup/views/marketing_stats_view.dart';
import '../modules/paiement/controllers/paiement_controller.dart';
import '../modules/products/data/product_dao.dart';
import '../modules/purchase/data/purchase_dao.dart';
import '../modules/sales/controllers/sale_order_controller.dart';
import '../modules/sales/controllers/sale_order_line_controller.dart';
import '../modules/sales/controllers/sale_order_list_controller.dart';
import '../modules/sales/controllers/sales_stats_controller.dart';
import '../modules/sales/data/sale_order_dao.dart';
import '../modules/sales/services/sale_order_sync_service.dart';
import '../modules/sales/views/sale_order_form_view.dart';
import '../modules/sales/views/sale_order_line_form_view.dart';
import '../modules/sales/views/sale_order_list_view.dart';
import '../modules/sales/views/sales_stats_view.dart';
import '../modules/stock/data/stock_consumed_dao.dart';
import 'app_routes.dart';

// Auth
import '../modules/auth/view/login_view.dart';
import '../modules/auth/controllers/login_binding.dart';

// Dashboard
import '../modules/dashboard/view/dashboard_view.dart';
import '../modules/dashboard/bindings/dashboard_binding.dart';

// App Parameter
import '../modules/app_parameter/view/app_parameter_view.dart';
import '../modules/app_parameter/controllers/app_parameter_controller.dart';

// Profile
import '../modules/profile/views/profile_view.dart';
import '../modules/profile/bindings/profile_binding.dart';

// Products
import '../modules/products/views/products_view.dart';
import '../modules/products/bindings/products_binding.dart';

// Partners (Contacts)
import '../modules/contacts/views/partners_view.dart';
import '../modules/contacts/controllers/partners_controller.dart';

//tasks
import '../modules/task/controllers/task_controller.dart';

//stock
import '../modules/stock/services/stock_sync_service.dart';



//paiement
import '../modules/paiement/views/paiement_view.dart';
import '../modules/paiement/data/paiement_dao.dart';
import '../modules/paiement/services/paiement_sync_service.dart';


//journal/caisse
import '../modules/caisse/controllers/caisse_controller.dart';
import '../modules/caisse/views/caisse_view.dart';

//marketing
import '../modules/marketing_sale_followup/controllers/marketing_sale_form_controller.dart';
import '../modules/marketing_sale_followup/views/marketing_sale_form_view.dart';
import '../modules/marketing_sale_followup/data/dao_marketing_sale_followup.dart';
import '../modules/marketing_place/data/marketing_place_dao.dart';
import '../modules/marketing_sale_followup/services/marketing_sale_sync_service.dart';


// Core
import '../core/network/legacy_backend_api.dart';

class AppPages {
  static final pages = <GetPage>[

    // 🔐 LOGIN + LoginController
    GetPage(
      name: Routes.login,
      page: () => const LoginView(),
      middlewares: [NotAuthGuard()],
      binding: LoginBinding(),
    ),

    // 🏠 Dashboard Admin (ou générique selon ton routing)
    GetPage(
      name: Routes.dashboard,
      middlewares:[AuthGuard()],
      page: () => const DashboardView(),
      binding: DashboardBinding(),
    ),

    // ⚙️ Paramètres
    GetPage(
      name: Routes.appParameter,
      page: () => const AppParameterView(),
      middlewares: [NotAuthGuard()],
      binding: BindingsBuilder(() {
        Get.put(AppParameterController());
      }),
    ),

    // 👤 Profil
    GetPage(
      name: Routes.profile,
      page: () => const ProfileView(),
      binding: ProfileBinding(),
      middlewares:[AuthGuard()],
    ),

    // 🛍 Produits
    GetPage(
      name: Routes.products,
      page: () => const ProductsView(),
      binding: ProductsBinding(),
      middlewares:[AuthGuard()],
    ),

    // 🗑 Corbeille produits
    // GetPage(
    //   name: Routes.productsRecycleBin,
    //   page: () => const ProductsRecycleBinView(),
    //   middlewares:[AuthGuard()],
    //   binding: BindingsBuilder(() {
    //     if (!Get.isRegistered<ProductsController>()) {
    //       Get.put(ProductsController());
    //     }
    //   }),
    // ),

    // 👥 Contacts (Partners)
    GetPage(
      name: Routes.partners,
      page: () => const PartnersView(),
      binding: BindingsBuilder(() {
        Get.put(PartnersController());
      }),
    ),

    //tasks
    GetPage(
      name: Routes.tasks,
      page: () => const TasksView(),
      middlewares:[AuthGuard()],
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<TasksController>()) {
          Get.put(TasksController());
        }
      }),
    ),

    //project
    GetPage(
      name: Routes.projects,
      page: () => const ProjectsView(),
      middlewares:[AuthGuard()],
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<ProjectsController>()) {
          Get.put(ProjectsController());
        }
      }),
    ),

    //Journal
    GetPage(
      name: Routes.journals,
      page: () => JournalView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<JournalController>(() => JournalController());
      }),
    ),

    //Paiement - CORRIGÉ
    GetPage(
      name: Routes.paiements,
      page: () => const PaiementView(),
      middlewares: [AuthGuard()],
      binding: BindingsBuilder(() {
        final args = Get.arguments;

        // ❌ NE JAMAIS throw dans un binding
        if (args == null || args is! Map<String, dynamic>) {
          Get.snackbar(
            'Navigation',
            'PaiementView appelée sans arguments',
            snackPosition: SnackPosition.BOTTOM,
          );
          Get.back();
          return;
        }

        final saleOrderId = args['saleOrderId'] as int?;
        final saleOrderToken = args['saleOrderToken'] as String?;
        final saleOrderName = args['saleOrderName'] as String?;
        final nature = args['nature'] as String? ?? 'sale';

        if (saleOrderId == null ||
            saleOrderToken == null ||
            saleOrderName == null) {
          Get.snackbar(
            'Paiement',
            'Arguments Paiement invalides',
            snackPosition: SnackPosition.BOTTOM,
          );
          Get.back();
          return;
        }

        // ====== DEPENDANCES (SAFE PUT) ======
        if (!Get.isRegistered<LegacyBackendApi>()) {
          Get.put<LegacyBackendApi>(LegacyBackendApi());
        }
        if (!Get.isRegistered<PaiementDao>()) {
          Get.put<PaiementDao>(PaiementDao());
        }
        if (!Get.isRegistered<PartnerDao>()) {
          Get.put<PartnerDao>(PartnerDao());
        }
        if (!Get.isRegistered<JournalDao>()) {
          Get.put<JournalDao>(JournalDao());
        }
        if (!Get.isRegistered<SaleOrderDao>()) {
          Get.put<SaleOrderDao>(SaleOrderDao());
        }
        if (!Get.isRegistered<PurchaseDao>()) {
          Get.put<PurchaseDao>(PurchaseDao());
        }

        if (!Get.isRegistered<PaiementSyncService>()) {
          Get.put<PaiementSyncService>(
            PaiementSyncService(
              api: Get.find<LegacyBackendApi>(),
              paiementDao: Get.find<PaiementDao>(),
              partnerDao: Get.find<PartnerDao>(),
              journalDao: Get.find<JournalDao>(),
              saleOrderDao: Get.find<SaleOrderDao>(),
              purchaseDao: Get.find<PurchaseDao>(),
            ),
          );
        }

        if (!Get.isRegistered<PaiementController>()) {
          Get.put<PaiementController>(
            PaiementController(
              paiementDao: Get.find<PaiementDao>(),
              syncService: Get.find<PaiementSyncService>(),
              saleOrderDao: Get.find <SaleOrderDao>(),
              saleOrderId: saleOrderId,
              saleOrderToken: saleOrderToken,
              saleOrderName: saleOrderName,
              nature: nature,
            ),
          );
        }
      }),
    ),





    /// 🧾 Formulaire de vente (création / édition)
    /// - création : Get.toNamed(AppRoutes.salesForm)
    /// - édition  : Get.toNamed(AppRoutes.salesForm, arguments: sale.id)

    GetPage(
      name: Routes.salesForm,
      middlewares: [AuthGuard()],
      page: () => const SaleOrderFormView(),
      binding: BindingsBuilder(() {

        // ─────────────────────────────────────────────
        // Récupération de l’ID (édition ou création)
        // ─────────────────────────────────────────────
        int? saleId;
        final args = Get.arguments;
        if (args is int) {
          saleId = args;
        } else if (args is Map && args['saleId'] is int) {
          saleId = args['saleId'] as int;
        }

        // ─────────────────────────────────────────────
        // DAOs (⚠️ ORDRE IMPORTANT)
        // ─────────────────────────────────────────────
        Get.lazyPut(() => SaleOrderDao(), fenix: true);
        Get.lazyPut(() => PaiementDao(), fenix: true); // ✅ OBLIGATOIRE ET AVANT LE CONTROLLER
        Get.lazyPut(() => PartnerDao(), fenix: true);
        Get.lazyPut(() => UserDao(), fenix: true);
        Get.lazyPut(() => CompanyDao(), fenix: true);
        Get.lazyPut(() => ProductDao(), fenix: true);
        Get.lazyPut(() => StockConsumedDao(), fenix: true);

        // ─────────────────────────────────────────────
        // API
        // ─────────────────────────────────────────────
        Get.lazyPut(() => LegacyBackendApi(), fenix: true);

        // ─────────────────────────────────────────────
        // STOCK SYNC SERVICE
        // ─────────────────────────────────────────────
        Get.lazyPut<StockConsumedSyncService>(
              () => StockConsumedSyncService(
            api: Get.find<LegacyBackendApi>(),
            stockDao: Get.find<StockConsumedDao>(),
          ),
          fenix: true,
        );

        // ─────────────────────────────────────────────
        // SALE SYNC SERVICE
        // ─────────────────────────────────────────────
        Get.lazyPut<SaleOrderSyncService>(
              () => SaleOrderSyncService(
            api: Get.find<LegacyBackendApi>(),
            saleOrderDao: Get.find<SaleOrderDao>(),
            partnerDao: Get.find<PartnerDao>(),
            userDao: Get.find<UserDao>(),
            companyDao: Get.find<CompanyDao>(),
          ),
          fenix: true,
        );

        // ─────────────────────────────────────────────
        // CONTROLLER (TOUJOURS EN DERNIER)
        // ─────────────────────────────────────────────
        Get.lazyPut<SaleOrderController>(
              () => SaleOrderController(
            saleOrderDao: Get.find<SaleOrderDao>(),
            paiementDao: Get.find<PaiementDao>(), // ✅ maintenant disponible
            syncService: Get.find<SaleOrderSyncService>(),
            partnerDao: Get.find<PartnerDao>(),
            userDao: Get.find<UserDao>(),
            stockSyncService: Get.find<StockConsumedSyncService>(),
            saleId: saleId,
          ),
          fenix: false,
        );
      }),
    ),

    //formulaire saleorderline
    GetPage(
      name: '/sales/lines/form',
      middlewares: [AuthGuard()],
      page: () => const SaleOrderLineFormView(),
      binding: BindingsBuilder(() {
        final args = (Get.arguments as Map?) ?? {};
        final int saleId = args['saleId'] as int;
        final int? lineId = args['lineId'] as int?;

        Get.lazyPut(() => SaleOrderDao());
        Get.lazyPut(() => ProductDao());

        Get.put(
          SaleOrderLineController(
            saleOrderDao: Get.find<SaleOrderDao>(),
            productDao: Get.find<ProductDao>(),
            saleId: saleId,
            lineId: lineId,
          ),
        );
      }),
    ),




    //liste saleorder
    GetPage(
      name: Routes.salesList,
      middlewares: [AuthGuard()],
      page: () => const SaleOrderListView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SaleOrderDao());
        Get.lazyPut(() => PartnerDao());
        Get.lazyPut(() => UserDao());
        Get.lazyPut(() => CompanyDao()); // ✅ OBLIGATOIRE

        Get.lazyPut(
              () => SaleOrderSyncService(
            api: Get.find<LegacyBackendApi>(),
            saleOrderDao: Get.find<SaleOrderDao>(),
            partnerDao: Get.find<PartnerDao>(),
            userDao: Get.find<UserDao>(),
            companyDao: Get.find<CompanyDao>(),
          ),
        );

        Get.lazyPut(
              () => SaleOrderListController(
            saleOrderDao: Get.find<SaleOrderDao>(),
            syncService: Get.find<SaleOrderSyncService>(),
          ),
        );
      }),
    ),



    //saleorder Line
    GetPage(
      name: '/sales/lines/form',
      middlewares: [AuthGuard()],
      page: () => const SaleOrderLineFormView(),
      binding: BindingsBuilder(() {
        final args = (Get.arguments as Map?) ?? {};
        final int saleId = args['saleId'] as int;
        final int? lineId = args['lineId'] as int?;

        Get.lazyPut(() => SaleOrderDao());
        Get.lazyPut(() => ProductDao());

        Get.put(
          SaleOrderLineController(
            saleOrderDao: Get.find<SaleOrderDao>(),
            productDao: Get.find<ProductDao>(),
            saleId: saleId,
            lineId: lineId,
          ),
        );
      }),
    ),


    // 🧾 Formulaire Vente Marketing
    GetPage(
      name: Routes.marketingSaleForm,
      middlewares: [AuthGuard()],
      page: () => const MarketingSaleFormView(),
      binding: BindingsBuilder(() {

        // ─────────────────────────────────────────────
        // API
        // ─────────────────────────────────────────────
        Get.lazyPut<LegacyBackendApi>(
              () => LegacyBackendApi(),
          fenix: true,
        );

        // ─────────────────────────────────────────────
        // DAOs
        // ─────────────────────────────────────────────
        Get.lazyPut<DaoMarketingSaleFollowup>(
              () => DaoMarketingSaleFollowup(),
          fenix: true,
        );

        Get.lazyPut<DaoMarketingPlace>(
              () => DaoMarketingPlace(),
          fenix: true,
        );

        Get.lazyPut<ProductDao>(
              () => ProductDao(),
          fenix: true,
        );

        Get.lazyPut<UserDao>(
              () => UserDao(),
          fenix: true,
        );

        // ─────────────────────────────────────────────
        // SERVICE (⚠️ constructeur NOMMÉ)
        // ─────────────────────────────────────────────
        Get.lazyPut<MarketingSaleSyncService>(
              () => MarketingSaleSyncService(
            saleDao: Get.find<DaoMarketingSaleFollowup>(),
            userDao: Get.find<UserDao>(),
            productDao: Get.find<ProductDao>(),
            placeDao: Get.find<DaoMarketingPlace>(),
          ),
          fenix: true,
        );

        // ─────────────────────────────────────────────
        // CONTROLLER (TOUJOURS EN DERNIER)
        // ─────────────────────────────────────────────
        Get.lazyPut<MarketingSaleFormController>(
              () => MarketingSaleFormController(
            saleDao: Get.find(),
            productDao: Get.find(),
            placeDao: Get.find(),
            userDao: Get.find(),
            syncService: Get.find(),
            api: Get.find(),
          ),
          fenix: false,
        );


      }),
    ),

    // liste marketing sales
    GetPage(
      name: '/marketing-sales',
      page: () => const MarketingSaleListView(),
      binding: MarketingSaleListBinding(),
    ),

    //details marketing sale
    // GetPage(
    //   name: '/marketing-sales/detail',
    //   middlewares: [AuthGuard()],
    //   page: () => const MarketingSaleFormView(),
    //   binding: BindingsBuilder(() {
    //     // ─────────────────────────────────────────────
    //     // API
    //     // ─────────────────────────────────────────────
    //     Get.lazyPut<LegacyBackendApi>(() => LegacyBackendApi(), fenix: true);
    //
    //     // ─────────────────────────────────────────────
    //     // DAOs
    //     // ─────────────────────────────────────────────
    //     Get.lazyPut<DaoMarketingSaleFollowup>(() => DaoMarketingSaleFollowup(), fenix: true);
    //     Get.lazyPut<DaoMarketingPlace>(() => DaoMarketingPlace(), fenix: true);
    //     Get.lazyPut<ProductDao>(() => ProductDao(), fenix: true);
    //     Get.lazyPut<UserDao>(() => UserDao(), fenix: true);
    //
    //     // ─────────────────────────────────────────────
    //     // SERVICE
    //     // ─────────────────────────────────────────────
    //     Get.lazyPut<MarketingSaleSyncService>(
    //           () => MarketingSaleSyncService(
    //         saleDao: Get.find(),
    //         userDao: Get.find(),
    //         productDao: Get.find(),
    //         placeDao: Get.find(),
    //       ),
    //       fenix: true,
    //     );
    //
    //     // ─────────────────────────────────────────────
    //     // CONTROLLER
    //     // ─────────────────────────────────────────────
    //     Get.put<MarketingSaleFormController>(
    //       MarketingSaleFormController(
    //         saleDao: Get.find(),
    //         productDao: Get.find(),
    //         placeDao: Get.find(),
    //         userDao: Get.find(),
    //         syncService: Get.find(),
    //       ),
    //     );
    //   }),
    // ),





    //statistiques saleorder
    GetPage(
      name: Routes.salesStats,
      middlewares: [AuthGuard()],
      page: () => const SalesStatsView(),
      binding: BindingsBuilder(() {
        Get.lazyPut(() => SaleOrderDao());
        Get.lazyPut(() => ProductDao());
        Get.lazyPut(() => PaiementDao());
        Get.lazyPut(() => SalesStatsController(
          saleDao: Get.find(),
          productDao: Get.find(),
          paiementDao: Get.find(),
        ));
      }),
    ),

    GetPage(
      name: Routes.marketingSalesStats,
      page: () => const MarketingSaleStatsView(),
      binding: MarketingSaleStatsBinding(),
    ),







  ];
}