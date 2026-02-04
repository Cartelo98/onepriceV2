import 'package:get/get.dart';
import 'package:oneprice/modules/marketing_sale_followup/controllers/marketing_stats_controller.dart';

import '../data/dao_marketing_sale_followup.dart';
import '../data/marketing_sale_followup_model.dart';

class MarketingSaleListController extends GetxController {
  // ================= DEPENDENCIES =================
  final DaoMarketingSaleFollowup saleDao;

  MarketingSaleListController({
    required this.saleDao,
  });

  // ================= STATE =================
  final loading = false.obs;
  final _allItems = <MarketingSaleFollowup>[].obs;
  final items = <MarketingSaleFollowup>[].obs;

  final total = 0.obs;
  final _query = ''.obs;

  // ================= INIT =================
  @override
  void onInit() {
    super.onInit();
    _load();
  }

  // ================= LOAD =================
  Future<void> _load() async {
    loading.value = true;

    final data = await saleDao.getAll();

    _allItems.assignAll(data);
    _applyFilter();

    total.value = _allItems.length;
    loading.value = false;
  }

  // ================= SEARCH =================
  void setQuery(String q) {
    _query.value = q.toLowerCase().trim();
    _applyFilter();
  }

  void _applyFilter() {
    if (_query.isEmpty) {
      items.assignAll(_allItems);
      return;
    }

    items.assignAll(
      _allItems.where(
            (e) =>
        (e.name ?? '').toLowerCase().contains(_query.value) ||
            (e.date ?? '').toLowerCase().contains(_query.value),
      ),
    );
  }

  // ================= ACTIONS =================
  void createNewSale() {
    Get.toNamed('/marketing-sales/form');
  }

  // ================= REFRESH =================
  Future<void> refreshList() async {
    await _load();
  }
}
