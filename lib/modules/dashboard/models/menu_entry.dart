import 'package:flutter/material.dart';
import '../../auth/services/permission_service.dart';

class MenuEntry {
  final String label;
  final IconData icon;
  final String route;
  final AppPermission? requiredPermission;

  const MenuEntry({
    required this.label,
    required this.icon,
    required this.route,
    this.requiredPermission,
  });
}
