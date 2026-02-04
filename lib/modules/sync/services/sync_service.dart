import 'package:get/get.dart';

class SyncService extends GetxService {
  final RxBool running = false.obs;

  Future<void> initialSyncForRole(String role) async {
    if (running.value) return;
    running.value = true;
    try {
      // TODO: appelle ici tes syncs selon le rôle
      // ex: await productsSync(); await paymentsSync(); await salesSync();
      await Future.delayed(const Duration(milliseconds: 600)); // placeholder
    } finally {
      running.value = false;
    }
  }
}
