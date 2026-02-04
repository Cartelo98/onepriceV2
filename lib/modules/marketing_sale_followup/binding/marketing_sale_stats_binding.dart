import 'package:get/get.dart';
import '../controllers/marketing_stats_controller.dart';

class MarketingSaleStatsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MarketingSaleStatsController>(
          () => MarketingSaleStatsController(),
    );
  }
}
