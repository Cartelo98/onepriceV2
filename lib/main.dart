import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'routes/app_routes.dart';
import 'routes/app_pages.dart';
import 'theme/app_theme.dart';

// ✅ AJOUT
import 'core/bindings/network_binding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    print("⚠️ Fichier .env introuvable ou non chargé : $e");
  }

  runApp(const OnePriceApp());
}

class OnePriceApp extends StatelessWidget {
  const OnePriceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'OnePrice',
      debugShowCheckedModeBanner: false,
      theme: appTheme,

      // ✅ BINDING GLOBAL (OBLIGATOIRE)
      initialBinding: NetworkBinding(),

      initialRoute: Routes.login,

      getPages: AppPages.pages,

      unknownRoute: GetPage(
        name: '/not-found',
        page: () => const Scaffold(
          body: Center(child: Text('Route inconnue')),
        ),
      ),

      routingCallback: (routing) {
        if (routing?.current != null) {
          print('➡️ route: ${routing!.current}, prev: ${routing.previous}');
        }
      },
    );
  }
}
