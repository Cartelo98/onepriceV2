// lib/helpers/company_token_fetcher.dart
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart' as dio;
import 'package:dio/io.dart' as dio_io;

import '../../core/config/app_config.dart';

class CompanyTokenFetcher {
  CompanyTokenFetcher();

  Future<String> ensureCompanyToken({required String name}) async {
    final baseUrl   = AppConfig.baseHttpBase;
    final auth      = AppConfig.serverAuthToken.trim();
    final companyId = AppConfig.companyId;
    final device    = await AppConfig.deviceNumber();

    final client = dio.Dio(
      dio.BaseOptions(
        baseUrl: baseUrl,
        headers: {
          if (auth.isNotEmpty) 'Authorization': auth,
          'Accept': 'application/json',
          'Content-Type': dio.Headers.formUrlEncodedContentType,
          'Connection': 'close',
        },
        validateStatus: (c) => c != null && c >= 200 && c < 600,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 60),
      ),
    )..httpClientAdapter = dio_io.IOHttpClientAdapter(
      createHttpClient: () {
        final c = HttpClient();
        c.connectionTimeout = const Duration(seconds: 15);
        c.idleTimeout       = const Duration(seconds: 10);
        c.autoUncompress    = true;
        return c;
      },
    );

    // ─────────────────────────────────────────────
    // Appel legacy
    // ─────────────────────────────────────────────
    final resp = await client.post(
      '/server/synchronized',
      data: {
        'name': name,
        'device_number': device,
        'id_company': companyId,
      },
    );

    // ─────────────────────────────────────────────
    // Parse robuste (String ou Map)
    // ─────────────────────────────────────────────
    dynamic body = resp.data;
    if (body is String) {
      try {
        body = jsonDecode(body);
      } catch (_) {}
    }

    Map<String, dynamic>? map;
    if (body is Map) {
      map = Map<String, dynamic>.from(body);
    }

    // Certaines implémentations renvoient dans "result"
    final root = (map != null && map['result'] is Map)
        ? Map<String, dynamic>.from(map['result'] as Map)
        : map;

    if (root == null) {
      return AppConfig.companyToken; // fallback
    }

    // ─────────────────────────────────────────────
    // 🔑 RÉCUPÉRATION DE LA LISTE ENTREPRISES
    // ─────────────────────────────────────────────
    dynamic companies =
        root['company'] ??
            root['companyId'] ??
            root['company_id'] ??
            root['company_info'] ??
            root['companies'];

    // ✅ FIX CRITIQUE :
    // Si "company" est une STRING JSON → on la décode
    if (companies is String && companies.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(companies);
        if (decoded is List || decoded is Map) {
          companies = decoded;
        }
      } catch (_) {
        // ignore
      }
    }

    List list;
    if (companies is List) {
      list = companies;
    } else if (companies is Map) {
      list = [companies];
    } else {
      list = const [];
    }

    // ─────────────────────────────────────────────
    // Extraction du token
    // ─────────────────────────────────────────────
    String tok = '';
    for (final e in list) {
      if (e is Map) {
        final m = Map<String, dynamic>.from(e);
        final candidate =
        (m['company_token'] ??
            m['token'] ??
            m['companyToken'] ??
            '')
            .toString()
            .trim();

        if (candidate.isNotEmpty) {
          tok = candidate;
          break;
        }
      }
    }

    if (tok.isNotEmpty) {
      await AppConfig.setCompanyToken(tok);
      return tok;
    }

    // Fallback final
    return AppConfig.companyToken;
  }
}
