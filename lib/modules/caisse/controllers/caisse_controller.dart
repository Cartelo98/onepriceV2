// lib/modules/journal/controllers/journal_controller.dart
import 'dart:developer';
import 'package:get/get.dart';

import '../data/caisse_dao.dart';
import '../data/caisse_model.dart';
import '../../../core/network/legacy_backend_api.dart';
import '../../../core/config/app_config.dart';
// Chemin corrigé : on remonte de modules/journal/controllers -> lib/helpers
import '../../helpers/company_token_fetcher.dart';

class JournalController extends GetxController {
  final JournalDao dao = JournalDao();

  final items = <Journal>[].obs;
  final loading = false.obs;
  final total = 0.obs;
  final query = ''.obs;

  @override
  void onInit() {
    super.onInit();
    ever(query, (_) => _applyFilter());
  }

  @override
  void onReady() async {
    await _loadFromDb();
    super.onReady();
  }

  Future<void> _loadFromDb() async {
    loading.value = true;
    try {
      await dao.ensureSchema();
      final all = await dao.all();
      items.assignAll(all);
      total.value = all.length;
    } finally {
      loading.value = false;
    }
  }

  Future<void> _applyFilter() async {
    final q = query.value.trim();
    if (q.isEmpty) {
      await _loadFromDb();
    } else {
      final found = await dao.search(q);
      items.assignAll(found);
      total.value = found.length;
    }
  }

  void setQuery(String v) => query.value = v;

  /// Sync avec garde-fous sur company_token et device_number
  Future<void> syncFromApi(
      LegacyBackendApi api, {
        String? companyToken,
        String? deviceNumber,
      }) async {
    loading.value = true;
    try {
      await dao.ensureSchema();

      // 1) Company token (persisté si récupéré)
      var token = (companyToken ?? AppConfig.companyToken).trim();
      if (token.isEmpty) {
        // ✅ Instanciation sans argument
        final fetcher = CompanyTokenFetcher();
        token = await fetcher.ensureCompanyToken(name: 'mobile-user');
      }
      if (token.isEmpty) {
        Get.snackbar(
          'Synchronisation',
          'company_token manquant : ouvre la session (login) ou vérifie les paramètres serveur.',
          snackPosition: SnackPosition.BOTTOM,
        );
        await _loadFromDb();
        return;
      }

      // 2) Device number
      final devNum = deviceNumber ?? await AppConfig.deviceNumber();

      // 3) Logs utiles (masque les secrets)
      final masked = '${token.substring(0, token.length > 6 ? 6 : token.length)}***';
      log('[CAISSE] Appel /journal/synchronized');
      log('[CAISSE] baseUrl=${AppConfig.baseHttpBase}');
      log('[CAISSE] companyToken=$masked');
      log('[CAISSE] deviceNumber=$devNum');
      log('[CAISSE] auth=${AppConfig.serverAuthHeader.isEmpty ? '(vide)' : '(présent)'}');

      // 4) Appel API avec le token local calculé
      final res = await api.journals(
        companyToken: token,
        deviceNumber: devNum,
      );

      log('[CAISSE] Réponse brute: $res');

      final raw = (res is Map)
          ? (res['journal'] ?? res['journals'] ?? res['Journal'] ?? res['JOURNAL'])
          : null;

      if (raw is! List) {
        log('[CAISSE] Clé "journal" absente ou non-liste. raw.runtimeType=${raw.runtimeType}');
        Get.snackbar(
          'Synchronisation',
          'Aucune caisse détectée dans la réponse (clé "journal" absente).',
          snackPosition: SnackPosition.BOTTOM,
        );
        await _loadFromDb();
        return;
      }

      final list = <Journal>[];
      for (final e in raw) {
        if (e is Map) {
          list.add(Journal.fromJsonAPI(e.cast<String, dynamic>()));
        }
      }

      log('[CAISSE] Journaux parsés: ${list.length}');
      if (list.isEmpty) {
        Get.snackbar(
          'Synchronisation',
          'Réponse reçue mais aucune caisse à enregistrer.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }

      await dao.upsertMany(list);

      final all = await dao.all();
      items.assignAll(all);
      total.value = all.length;

      Get.snackbar(
        'Synchronisation',
        'Caisses synchronisées: ${list.length} (total local: ${all.length}).',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e, st) {
      log('[CAISSE] Erreur syncFromApi: $e\n$st');
      Get.snackbar(
        'Erreur',
        'Synchronisation caisses échouée: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      loading.value = false;
    }
  }
}
