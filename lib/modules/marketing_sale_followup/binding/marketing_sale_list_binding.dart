import 'package:get/get.dart';

import '../controllers/marketing_sale_list_controller.dart';
import '../data/dao_marketing_sale_followup.dart';

class MarketingSaleListBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
          () => MarketingSaleListController(
        saleDao: DaoMarketingSaleFollowup(),
      ),
    );
  }
}
