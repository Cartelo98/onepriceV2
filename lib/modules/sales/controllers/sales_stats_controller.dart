import 'package:get/get.dart';
import '../../sales/data/sale_order_dao.dart';
import '../../products/data/product_dao.dart';
import '../../paiement/data/paiement_dao.dart';

class SalesStatsController extends GetxController {
  final SaleOrderDao saleDao;
  final ProductDao productDao;
  final PaiementDao paiementDao;

  SalesStatsController({
    required this.saleDao,
    required this.productDao,
    required this.paiementDao,
  });

  // VENTES
  final totalSales = 0.obs;
  final syncedSales = 0.obs;
  final notSyncedSales = 0.obs;
  final totalAmount = 0.0.obs;

  // PAIEMENTS
  final totalPaid = 0.0.obs;
  final totalRemaining = 0.0.obs;
  final paymentRate = 0.0.obs;

  // PRODUITS
  final totalProducts = 0.obs;
  final soldProducts = 0.obs;
  final unsoldProducts = 0.obs;

  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadStats();
  }

  Future<void> loadStats() async {
    isLoading.value = true;

    // -------------------------
    // VENTES
    // -------------------------
    final sales = await saleDao.getAll();
    totalSales.value = sales.length;
    syncedSales.value = sales.where((s) => s.isSynchronized == 1).length;
    notSyncedSales.value = totalSales.value - syncedSales.value;

    totalAmount.value =
        sales.fold(0.0, (sum, s) => sum + s.amountTotal);

    // -------------------------
    // PAIEMENTS
    // -------------------------
    totalPaid.value = await paiementDao.sumAllPaid();
    totalRemaining.value =
        (totalAmount.value - totalPaid.value).clamp(0, double.infinity);

    if (totalAmount.value > 0) {
      paymentRate.value =
          (totalPaid.value / totalAmount.value) * 100;
    }

    // -------------------------
    // PRODUITS (GLOBAL)
    // -------------------------
    final products = await productDao.getAll();
    final soldIds = await saleDao.getDistinctProductIds();

    totalProducts.value = products.length;
    soldProducts.value =
        products.where((p) => soldIds.contains(p.id)).length;
    unsoldProducts.value =
        totalProducts.value - soldProducts.value;

    isLoading.value = false;
  }
}
