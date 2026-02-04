// lib/middlewares/auth_guard.dart
import 'package:flutter/material.dart'; // pour RouteSettings
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../routes/app_routes.dart';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

// Centralise les clés pour éviter les fautes de frappe
class StorageKeys {
  static const sessionId = 'session_id';
  static const isLoggedIn = 'is_logged_in';
}

// Petite utilitaire
bool _isAuthenticated(GetStorage box) {
  final session = (box.read(StorageKeys.sessionId) ?? '').toString().trim();
  final isLogged = box.read(StorageKeys.isLoggedIn) == true;
  return isLogged || session.isNotEmpty;
}

/// Protège les pages réservées aux utilisateurs authentifiés.
/// - Si NON connecté => redirige vers /login et mémorise la cible.
class AuthGuard extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    final box = GetStorage();
    if (!_isAuthenticated(box)) {
      return RouteSettings(
        name: Routes.login,
        arguments: {'redirectTo': route}, // pour revenir après login
      );
    }
    return null; // OK, accès autorisé
  }
}

/// Empêche l’accès aux pages "publiques" (login/register) si DÉJÀ connecté.
/// - Si connecté => redirige vers /home (ou /dashboard).
class NotAuthGuard extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    final box = GetStorage();
    if (_isAuthenticated(box)) {
      return const RouteSettings(name: Routes.dashboard);
    }
    return null; // OK, accès autorisé pour invité
  }
}
