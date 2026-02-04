import 'package:get/get.dart';
import 'app_parameter_controller.dart';

class AppParameterBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AppParameterController>(() => AppParameterController());
  }
}
