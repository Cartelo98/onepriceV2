import 'package:get/get.dart';

import '../../../core/network/legacy_backend_api.dart';
import '../../../core/network/legacy_sync_service.dart';
import '../controllers/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    // Services
    Get.put<LegacyBackendApi>(
      LegacyBackendApi(),
      permanent: true,
    );

    Get.put<LegacySyncService>(
      LegacySyncService(Get.find<LegacyBackendApi>()),
      permanent: true,
    );

    // Controller
    Get.lazyPut<LoginController>(
          () => LoginController(
        api: Get.find<LegacyBackendApi>(),
        sync: Get.find<LegacySyncService>(),
      ),
    );
  }
}
