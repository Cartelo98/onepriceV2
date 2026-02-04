import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../data/marketing_sale_followup_model.dart';
import '../data/dao_marketing_sale_followup.dart';

class MarketingSaleStatsController extends GetxController {
  final box = GetStorage();
  final dao = DaoMarketingSaleFollowup();

  // ================== STATE ==================
  final isLoading = false.obs;

  final totalSales = 0.obs;
  final totalAmount = 0.0.obs;
  final avgAmount = 0.0.obs;
  final syncedCount = 0.obs;
  final notSyncedCount = 0.obs;

  final statsByDay = <String, _StatsBucket>{}.obs;
  final statsByMonth = <String, _StatsBucket>{}.obs;
  final statsByPlace = <String, _StatsBucket>{}.obs;

  @override
  void onInit() {
    super.onInit();
    loadStats();
  }

  // ================== LOAD ==================
  Future<void> loadStats() async {
    isLoading.value = true;

    final int? uid = box.read<int>('uid');
    final role = box.read<String>('role');

    final List<MarketingSaleFollowup> sales =
    role == 'admin'
        ? await dao.getAll()
        : await dao.getByUser(uid!);

    _computeGlobal(sales);
    _computeByDay(sales);
    _computeByMonth(sales);
    _computeByPlace(sales);

    isLoading.value = false;
  }

  // ================== COMPUTATIONS ==================
  void _computeGlobal(List<MarketingSaleFollowup> sales) {
    totalSales.value = sales.length;
    totalAmount.value =
        sales.fold(0.0, (s, e) => s + (e.amountTotal ?? 0));

    avgAmount.value =
    sales.isEmpty ? 0 : totalAmount.value / sales.length;

    syncedCount.value =
        sales.where((e) => e.isSynchronized == 1).length;

    notSyncedCount.value =
        sales.where((e) => e.isSynchronized != 1).length;
  }

  void _computeByDay(List<MarketingSaleFollowup> sales) {
    statsByDay.clear();
    for (final s in sales) {
      final key = s.date ?? 'Inconnue';
      statsByDay.putIfAbsent(key, () => _StatsBucket());
      statsByDay[key]!.add(s.amountTotal ?? 0);
    }
  }

  void _computeByMonth(List<MarketingSaleFollowup> sales) {
    statsByMonth.clear();
    for (final s in sales) {
      if (s.date == null) continue;
      final d = DateTime.parse(s.date!);
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      statsByMonth.putIfAbsent(key, () => _StatsBucket());
      statsByMonth[key]!.add(s.amountTotal ?? 0);
    }
  }

  void _computeByPlace(List<MarketingSaleFollowup> sales) {
    statsByPlace.clear();
    for (final s in sales) {
      final key = s.name ?? 'Non défini';
      statsByPlace.putIfAbsent(key, () => _StatsBucket());
      statsByPlace[key]!.add(s.amountTotal ?? 0);
    }
  }
}

// ================== HELPER ==================
class _StatsBucket {
  int count = 0;
  double total = 0;

  void add(double amount) {
    count++;
    total += amount;
  }
}
