// lib/modules/home/pages/home_router.dart
import 'package:flutter/material.dart';

// Imports corrects vers tes dashboards (dossier view)
import '../../admin/view/admin_dashboard.dart';
import '../../commercial/view/commercial_dashboard.dart';
import '../../promotrice/view/promotrice_dashboard.dart';
import '../../client/view/client_home_view.dart';

class HomeRouter extends StatelessWidget {
  final String role;
  const HomeRouter({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    switch (role.toLowerCase()) {
      case 'admin':
        return const AdminDashboardPage();
      case 'promotrice':
        return const PromotriceDashboardPage();
      case 'client':
        return const ClientDashboardPage();
      default:
        return const CommercialDashboardPage();
    }
  }
}
