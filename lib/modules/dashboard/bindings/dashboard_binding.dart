import 'package:get/get.dart';
import '../../../core/network/legacy_backend_api.dart';
import '../../../core/network/legacy_sync_service.dart';
import '../../auth/services/first_time_sync_service.dart';
import '../controllers/dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<LegacyBackendApi>(LegacyBackendApi(), permanent: true);
    Get.put<LegacySyncService>(LegacySyncService(Get.find<LegacyBackendApi>()), permanent: true);
    Get.put<FirstTimeSyncService>(FirstTimeSyncService(Get.find<LegacyBackendApi>()), permanent: true);

    Get.lazyPut<DashboardController>(() => DashboardController(
      api: Get.find<LegacyBackendApi>(),
      sync: Get.find<LegacySyncService>(),
      firstSync: Get.find<FirstTimeSyncService>(),
    ));
  }
}
