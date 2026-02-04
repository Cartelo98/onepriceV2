import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../../core/config/app_config.dart';

class AppParameterController extends GetxController {
  final box = GetStorage();

  // Champs UI
  final baseCtrl      = TextEditingController();
  final portCtrl      = TextEditingController();
  final tokenCtrl     = TextEditingController();
  final companyCtrl   = TextEditingController();
  final otherDaysCtrl = TextEditingController();

  // Sélecteurs
  final periodicMode  = 'journalier'.obs;
  final enableGps     = false.obs;

  // Un seul formKey partagé
  final formKey = GlobalKey<FormState>();

  @override
  void onInit() {
    super.onInit();
    baseCtrl.text      = AppConfig.baseDomain.isEmpty ? 'http://work.one-price.net' : AppConfig.baseDomain;
    portCtrl.text      = AppConfig.basePort;
    tokenCtrl.text     = AppConfig.serverAuthToken;
    companyCtrl.text   = AppConfig.companyId;
    otherDaysCtrl.text = AppConfig.periodicOther.toString(); // visible si "autre"
    periodicMode.value = AppConfig.periodicMode;
    enableGps.value    = AppConfig.enableGps;
  }

  @override
  void onClose() {
    baseCtrl.dispose();
    portCtrl.dispose();
    tokenCtrl.dispose();
    companyCtrl.dispose();
    otherDaysCtrl.dispose();
    super.onClose();
  }

  Future<void> saveNewParameter() async {
    final perOther = int.tryParse(otherDaysCtrl.text.trim()) ?? 1;
    await AppConfig.saveAll(
      base: baseCtrl.text,
      port: portCtrl.text,
      token: tokenCtrl.text,
      companyId: companyCtrl.text,
      periodicMode: periodicMode.value,
      periodicOtherDays: perOther,
      enableGps: enableGps.value,
      // pas de dbName ici (on ne l'affiche plus)
    );
  }
}
