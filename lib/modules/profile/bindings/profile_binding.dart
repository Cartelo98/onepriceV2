// lib/modules/profile/bindings/profile_binding.dart
import 'package:get/get.dart';
import '../../../core/network/legacy_backend_api.dart';
import '../controllers/profile_controller.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    // LegacyBackendApi doit déjà être enregistré au démarrage (ou fais Get.put si besoin)
    final api = Get.find<LegacyBackendApi>();
    Get.lazyPut<ProfileController>(() => ProfileController(api: api));
  }
}
