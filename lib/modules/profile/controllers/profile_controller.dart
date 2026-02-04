// lib/modules/profile/controllers/profile_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/legacy_backend_api.dart';
import '../../../routes/app_routes.dart';

class ProfileController extends GetxController {
  final LegacyBackendApi api;
  final box = GetStorage();

  ProfileController({required this.api});

  // --- Données profil (affichage) ---
  final displayName = ''.obs;
  final email       = ''.obs;
  final login       = ''.obs;
  final role        = ''.obs;
  final deviceNum   = ''.obs;
  final sessionId   = ''.obs;
  final groups      = <String>[].obs;

  final isRefreshing = false.obs;

  // --- Form infos personnelles ---
  final profileFormKey = GlobalKey<FormState>();
  final nameCtrl  = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();

  // --- Form mot de passe ---
  final passwordFormKey = GlobalKey<FormState>();
  final currentPwdCtrl  = TextEditingController();
  final newPwdCtrl      = TextEditingController();
  final confirmPwdCtrl  = TextEditingController();

  // --- Masquage des champs password ---
  final hideCurrent = true.obs;
  final hideNew     = true.obs;
  final hideConfirm = true.obs;

  @override
  void onInit() {
    super.onInit();
    _loadLocal();
    _loadDevice();
    _prefillFormsFromLocal();
  }

  @override
  void onClose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    currentPwdCtrl.dispose();
    newPwdCtrl.dispose();
    confirmPwdCtrl.dispose();
    super.onClose();
  }

  void _loadLocal() {
    displayName.value = box.read<String>('display_name') ?? '';
    email.value       = box.read<String>('email') ?? '';
    login.value       = box.read<String>('username') ?? '';
    role.value        = box.read<String>('role') ?? '';
    sessionId.value   = box.read<String>('session_id') ?? '';
    final gs = box.read<List>('groups_xml_id');
    groups.assignAll((gs ?? []).map((e) => e.toString()));
    // Optionnel : téléphone si tu le stockes (clé 'phone')
    final ph = box.read<String>('phone') ?? '';
    phoneCtrl.text = ph;
  }

  void _prefillFormsFromLocal() {
    nameCtrl.text  = displayName.value;
    emailCtrl.text = email.value;
  }

  Future<void> _loadDevice() async {
    deviceNum.value = await AppConfig.deviceNumber();
  }

  /// Rafraîchir depuis Odoo (si cookie/session encore valide dans LegacyBackendApi)
  Future<void> refreshFromServer() async {
    if (isRefreshing.value) return;
    isRefreshing.value = true;
    try {
      final uid = await api.odooGetUid();
      if (uid == null) return;

      final userMap = await api.odooReadUserByUid(uid: uid);
      if (userMap == null) return;

      displayName.value = (userMap['name']  ?? displayName.value).toString();
      email.value       = (userMap['email'] ?? email.value).toString();

      final gs = (userMap['groups_xml_id'] as List?) ?? const [];
      groups.assignAll(gs.map((e) => e.toString()));

      // Persistance locale
      box.write('display_name', displayName.value);
      box.write('email', email.value);
      box.write('groups_xml_id', groups.toList());

      // Remplir les champs du formulaire
      _prefillFormsFromLocal();

      Get.snackbar('Profil', 'Données rafraîchies depuis le serveur',
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Profil', 'Erreur de rafraîchissement: $e',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isRefreshing.value = false;
    }
  }

  // ---------------------------
  // Sauvegarde des infos perso
  // ---------------------------
  Future<void> saveProfile() async {
    if (!(profileFormKey.currentState?.validate() ?? false)) return;

    final newName  = nameCtrl.text.trim();
    final newEmail = emailCtrl.text.trim();
    final newPhone = phoneCtrl.text.trim();

    try {
      // 1) Persistance locale immédiate
      displayName.value = newName;
      email.value       = newEmail;
      box.write('display_name', newName);
      box.write('email', newEmail);
      if (newPhone.isNotEmpty) box.write('phone', newPhone);

      // 2) (Optionnel) Appel serveur
      // Décommente et adapte si tu as un endpoint côté LegacyBackendApi
      //
      // await api.updateUserProfile(
      //   name: newName,
      //   email: newEmail,
      //   phone: newPhone,
      //   // éventuellement session/cookie gérés dans api
      // );

      Get.snackbar('Profil', 'Informations mises à jour',
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Profil', 'Erreur lors de la sauvegarde: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  // ---------------------------
  // Changement de mot de passe
  // ---------------------------
  Future<void> changePassword() async {
    if (!(passwordFormKey.currentState?.validate() ?? false)) return;

    final current = currentPwdCtrl.text;
    final next    = newPwdCtrl.text;

    try {
      // Appel réel si tu disposes d’un endpoint.
      // Exemple (à adapter selon ton API legacy/odoo) :
      //
      // await api.changePassword(
      //   oldPassword: current,
      //   newPassword: next,
      // );

      // Si succès :
      currentPwdCtrl.clear();
      newPwdCtrl.clear();
      confirmPwdCtrl.clear();
      Get.snackbar('Mot de passe', 'Mis à jour avec succès',
          snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Mot de passe', 'Échec de la mise à jour: $e',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  // ---------------------------
  // Helpers de validation
  // ---------------------------
  String? validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email requis';
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
    return ok ? null : 'Email invalide';
  }

  String? validateNonEmpty(String? v, {String fieldName = 'Champ'}) {
    if (v == null || v.trim().isEmpty) return '$fieldName requis';
    return null;
  }

  String? validatePassword(String? v) {
    if (v == null || v.length < 6) return 'Min. 6 caractères';
    return null;
  }

  String? validateConfirm(String? v) {
    if (v == null || v.isEmpty) return 'Confirmation requise';
    if (v != newPwdCtrl.text) return 'Les mots de passe ne correspondent pas';
    return null;
  }
  // Déconnexion
  Future<void> logout() async {
    await box.remove('session_id');
    await box.remove('is_logged_in');
    await box.remove('role');
    await box.remove('display_name');
    await box.remove('username');
    Get.offAllNamed(Routes.login);
  }
}
