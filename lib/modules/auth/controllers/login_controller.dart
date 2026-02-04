
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:url_launcher/url_launcher.dart';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart' as dio;
import 'package:dio/io.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/legacy_backend_api.dart';
import '../../../core/network/legacy_sync_service.dart';
import '../../../core/network/odoo_rpc.dart';
import '../../../routes/app_routes.dart';

import '../../helpers/company_token_fetcher.dart';
import '../../dashboard/bindings/dashboard_binding.dart';
import '../../dashboard/view/dashboard_view.dart';

import '../../products/data/product_dao.dart';
import '../../products/controllers/products_controller.dart';
import '../../contacts/data/partner_dao.dart';

import '../data/user_dao.dart';
import '../data/user_model.dart';

import '../../company/data/company_dao.dart';
import '../../company/data/company_model.dart';

class LoginController extends GetxController {
  final LegacyBackendApi api;
  final LegacySyncService sync;

  LoginController({
    required this.api,
    required this.sync,
  });

  // =========================================================
  // 🔑 UI STATE — OBLIGATOIRE POUR LoginView
  // =========================================================
  final userCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  final formKey = GlobalKey<FormState>();

  final obscure = true.obs;
  final rememberMe = true.obs;

  final username = ''.obs;
  final password = ''.obs;

  final isLoading = false.obs;
  // =========================================================
// SYNC FLAGS (persistants)
// =========================================================
  static const _kSyncProducts = 'sync_products_done';
  static const _kSyncPartners = 'sync_partners_done';
  static const _kSyncLegacy   = 'sync_legacy_done';


  // =========================================================
  // STORAGE
  // =========================================================
  final _box = GetStorage();

  // =========================================================
  // DIO / COOKIES
  // =========================================================
  final CookieJar _cookieJar = CookieJar();
  late dio.Dio _dio;

  @override
  void onInit() {
    super.onInit();
    _dio = _createDio();
    userCtrl.text = _box.read<String>('remember_login') ?? '';
  }

  dio.Dio _createDio() {
    final d = dio.Dio(
      dio.BaseOptions(
        baseUrl: AppConfig.baseHttpBase,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 90),
        validateStatus: (c) => c != null && c >= 200 && c < 600,
      ),
    );

    d.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        client.connectionTimeout = const Duration(seconds: 15);
        return client;
      },
    );

    d.interceptors.add(CookieManager(_cookieJar));
    return d;
  }

  @override
  void onClose() {
    userCtrl.dispose();
    passCtrl.dispose();
    super.onClose();
  }

  // =========================================================
  // LOGIN
  // =========================================================
  Future<void> login() async {
    final login = userCtrl.text.trim();
    final pwd = passCtrl.text;

    if (login.isEmpty || pwd.isEmpty) {
      Get.snackbar('Erreur', 'Identifiant et mot de passe requis');
      return;
    }

    isLoading.value = true;
    try {
      await _loginFlow(login, pwd);
    } catch (e, st) {
      log('LOGIN ERROR', error: e, stackTrace: st);
      Get.snackbar('Erreur', 'Connexion impossible');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loginFlow(String login, String pwd) async {
    // -------------------------------
    // 1) AUTH ODOO
    // -------------------------------
    final resp = await _odooAuthenticate(
      db: AppConfig.odooDbName,
      login: login,
      password: pwd,
    );

    final payload = _asJson(resp.data);
    final result = payload['result'];

    if (result == null || result['uid'] == null) {
      Get.snackbar('Erreur', 'Identifiants incorrects');
      return;
    }

    final int uid = result['uid'];

    await _box.write('uid', uid);
    await _box.write('is_logged_in', true);
    await _box.write('username', login);



    // -------------------------------
    // 2) USER INFO
    // -------------------------------
    final userInfo = await _odooReadUser(uid);
    final displayName = (userInfo['name'] ?? login).toString();
    final email = (userInfo['email'] ?? '').toString();
    await _box.write('display_name', displayName);


    await AppConfig.setCurrentUser(
      id: uid,
      login: login,
      name: displayName,
    );

    // -------------------------------
    // 3) AUTH OdooRpc
    // -------------------------------
    final odooRpc = Get.find<OdooRpc>();
    await odooRpc.authenticate(login: login, password: pwd);

    // -------------------------------
    // 4) SQLITE USER
    // -------------------------------
    final userDao = UserDao();
    await userDao.ensureSchema();
    await userDao.upsert(
      User(
        id: uid,
        login: login,
        name: displayName,
        email: email,
        isConnected: true,
        lastLoginIso: DateTime.now().toIso8601String(),
      ),
    );
    await userDao.setStatus(
      uid,
      connected: true,
      dateIso: DateTime.now().toIso8601String(),
    );


    // -------------------------------
// 5) ROLE (avec log Odoo réel)
// -------------------------------
    log('[LOGIN] uid=$uid');

    await _logOdooGroups(); // 👈 LOG DES GROUPES ODOO

    final role = await _computeRole();
    await _box.write('role', role);

    log('[LOGIN] ROLE FINAL = $role');


    // -------------------------------
    // 6) NAVIGATION IMMÉDIATE
    // -------------------------------
    _goToHome(role);

    // -------------------------------
    // 7) SYNCHRO BACKGROUND (NON BLOQUANTE)
    // -------------------------------
    unawaited(_startBackgroundSync(displayName, login));
  }

  bool _isDone(String key) => _box.read<bool>(key) == true;

  Future<void> _markDone(String key) async {
    await _box.write(key, true);
  }

  Future<void> resetAllSyncFlags() async {
    await _box.remove(_kSyncProducts);
    await _box.remove(_kSyncPartners);
    await _box.remove(_kSyncLegacy);
  }


  // =========================================================
  // BACKGROUND SYNC
  // =========================================================
  Future<void> _startBackgroundSync(String displayName, String login) async {
    try {
      // -------------------------------
      // 1) COMPANY TOKEN (UNE FOIS)
      // -------------------------------
      final fetcher = CompanyTokenFetcher();
      final ensuredToken = await fetcher.ensureCompanyToken(name: login);

      final companyToken = ensuredToken.trim().isNotEmpty
          ? ensuredToken.trim()
          : AppConfig.companyToken.trim();

      if (companyToken.isEmpty) {
        log('[SYNC] company_token manquant — sync annulée');
        return;
      }

      await AppConfig.setCompanyToken(companyToken);
      await _box.write('company_token', companyToken);


      final companyDao = CompanyDao();
      await companyDao.ensureSchema();
      await companyDao.insertCompany(
        Company(
          id: AppConfig.companyIdInt,
          companyToken: companyToken,
        ),
      );

      // -------------------------------
      // 2) PRODUITS (UNE SEULE FOIS)
      // -------------------------------
      if (!_isDone(_kSyncProducts)) {
        log('[SYNC] produits → start');
        await _syncProducts();
        await _markDone(_kSyncProducts);
        log('[SYNC] produits → done');
      } else {
        log('[SYNC] produits déjà synchronisés → skip');
      }

      // -------------------------------
      // 3) PARTNERS (UNE SEULE FOIS)
      // -------------------------------
      if (!_isDone(_kSyncPartners)) {
        log('[SYNC] partners → start');
        await _syncPartners();
        await _markDone(_kSyncPartners);
        log('[SYNC] partners → done');
      } else {
        log('[SYNC] partners déjà synchronisés → skip');
      }

      // -------------------------------
      // 4) LEGACY (UNE SEULE FOIS)
      // -------------------------------
      if (!_isDone(_kSyncLegacy)) {
        log('[SYNC] legacy → start');
        await sync.runFullSync(
          displayName: displayName,
          userLogin: login,
        );
        await _markDone(_kSyncLegacy);
        log('[SYNC] legacy → done');
      } else {
        log('[SYNC] legacy déjà synchronisé → skip');
      }

      log('[SYNC] background sync terminé');
    } catch (e, st) {
      log('[BACKGROUND SYNC ERROR]', error: e, stackTrace: st);
    }
  }


  // =========================================================
  // ODOO HELPERS
  // =========================================================
  Future<dio.Response> _odooAuthenticate({
    required String db,
    required String login,
    required String password,
  }) {
    return _dio.post(
      '/web/session/authenticate',
      data: {
        'jsonrpc': '2.0',
        'method': 'call',
        'params': {
          'db': db,
          'login': login,
          'password': password,
        }
      },
    );
  }

  Future<Map<String, dynamic>> _odooReadUser(int uid) async {
    final res = await _dio.post(
      '/web/dataset/call_kw',
      data: {
        'jsonrpc': '2.0',
        'method': 'call',
        'params': {
          'model': 'res.users',
          'method': 'read',
          'args': [[uid]],
          'kwargs': {
            'fields': ['name', 'email', 'login', 'groups_id'],
          },
        }
      },
    );

    final data = _asJson(res.data);
    final result = data['result'];

    if (result is List && result.isNotEmpty) {
      final user = Map<String, dynamic>.from(result.first);

      log('[LOGIN] USER ODOO RAW = $user'); // 👈 🔥 LOG COMPLET

      return user;
    }
    return {};
  }


  Future<String> _computeRole() async {
    if (await _hasGroup('base.group_system')) return 'admin';
    if (await _hasGroup('oneprice.group_promotrice')) return 'hotesse';
    return 'commercial';
  }

  Future<bool> _hasGroup(String xmlId) async {
    final res = await _dio.post(
      '/web/dataset/call_kw',
      data: {
        'jsonrpc': '2.0',
        'method': 'call',
        'params': {
          'model': 'res.users',
          'method': 'has_group',
          'args': [xmlId],
          'kwargs': {},
        }
      },
    );

    final data = _asJson(res.data);
    return data['result'] == true;
  }

  // =========================================================
  // ODOO SYNC
  // =========================================================
  Future<void> _syncProducts() async {
    final dao = ProductDao();
    await dao.ensureSchema();
    await dao.syncSellableTemplatesFromOdooToLocal(
      pageSize: 500,
      maxPages: 1000,
    );

    if (Get.isRegistered<ProductsController>()) {
      Get.find<ProductsController>().refreshList();
    }
  }

  Future<void> _syncPartners() async {
    final dao = PartnerDao();
    await dao.ensureSchema();
    await dao.syncFromOdooJsonRpc(pageSize: 400);
  }

  // =========================================================
  // UI
  // =========================================================
  void _goToHome(String role) {
    switch (role) {
      case 'admin':
        Get.offAll(() => const DashboardView(), binding: DashboardBinding());
        break;
      case 'promotrice':
        Get.offAllNamed(Routes.dashboard);
        break;
      default:
        Get.offAllNamed(Routes.dashboard);
    }
  }
  Future<void> _logOdooGroups() async {
    final groupsToCheck = <String>[
      'base.group_system',
      'oneprice.group_promotrice',
      'base.group_user',
    ];

    for (final g in groupsToCheck) {
      final has = await _hasGroup(g);
      log('[LOGIN] ODOO GROUP $g = $has');
    }
  }


  Map<String, dynamic> _asJson(dynamic d) {
    if (d is Map<String, dynamic>) return d;
    if (d is String) {
      try {
        return jsonDecode(d);
      } catch (_) {}
    }
    return {};
  }
}

extension ForgotPassword on LoginController {
  Future<void> openForgotPassword() async {
    const url =
        'http://work.one-price.net:8077/web/reset_password?db=onepricedb';

    final uri = Uri.parse(url);

    final ok = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!ok) {
      Get.snackbar(
        'Erreur',
        'Impossible d’ouvrir la page de réinitialisation',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
