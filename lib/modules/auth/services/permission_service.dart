import 'package:get_storage/get_storage.dart';

/// Permissions connues par l’app (tu peux en ajouter)
enum AppPermission {
  viewOrders,
  viewProducts,
  viewPlaces,
  viewEmployees,
  viewReports,
  viewSettings,
}

/// Calcule les permissions à partir de groups_xml_id Odoo + rôle mappé.
class PermissionService {
  final _box = GetStorage();

  /// Lis depuis le storage ce que tu as déjà mis lors du login :
  /// - role: String ('admin','promotrice','commercial','client')
  /// - groups_xml_id: List<String> (si tu l’as stockée; sinon déduis des endpoints)
  List<AppPermission> compute() {
    final role = (_box.read<String>('role') ?? 'commercial').toLowerCase();
    final groups = (_box.read<List>('groups_xml_id') ?? const [])
        .map((e) => e.toString())
        .toSet();

    final perms = <AppPermission>{};

    // Règles par groupes Odoo (exemples)
    if (groups.contains('sales_team.group_sale_manager') ||
        groups.contains('base.group_system') ||
        groups.contains('base.group_erp_manager')) {
      perms.addAll(AppPermission.values); // admin => tout
    }

    if (groups.contains('sales_team.group_sale_salesman') ||
        groups.contains('sales_team.group_sale_salesman_all_leads')) {
      perms.addAll({
        AppPermission.viewOrders,
        AppPermission.viewProducts,
        AppPermission.viewPlaces,
        AppPermission.viewReports,
      });
    }

    if (groups.contains('oneprice.group_promotrice') ||
        groups.contains('oneprice.group_sale_promoter')) {
      perms.addAll({
        AppPermission.viewProducts,
        AppPermission.viewPlaces,
        AppPermission.viewReports,
      });
    }

    if (groups.contains('base.group_portal')) {
      perms.addAll({
        AppPermission.viewProducts,
        AppPermission.viewReports,
      });
    }

    // Garde-fous par rôle (si jamais groups est vide)
    switch (role) {
      case 'admin':
        perms.addAll(AppPermission.values);
        break;
      case 'promotrice':
        perms.addAll({
          AppPermission.viewProducts,
          AppPermission.viewPlaces,
          AppPermission.viewReports,
        });
        break;
      case 'client':
        perms.addAll({
          AppPermission.viewProducts,
          AppPermission.viewReports,
        });
        break;
      default: // commercial
        perms.addAll({
          AppPermission.viewOrders,
          AppPermission.viewProducts,
          AppPermission.viewPlaces,
          AppPermission.viewReports,
        });
    }

    // Réglage fin : seul admin voit les paramètres
    if (role != 'admin') {
      perms.remove(AppPermission.viewSettings);
    } else {
      perms.add(AppPermission.viewSettings);
    }

    return perms.toList();
  }
}
