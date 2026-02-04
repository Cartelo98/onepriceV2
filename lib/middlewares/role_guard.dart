import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../routes/app_routes.dart';

class RoleGuard extends GetMiddleware {
  final List<String> allowedRoles;
  RoleGuard(this.allowedRoles);

  @override
  RouteSettings? redirect(String? route) {
    final role = GetStorage().read<String>('role');

    if (role == null || !allowedRoles.contains(role)) {
      return const RouteSettings(name: Routes.dashboard);
    }
    return null;
  }
}
