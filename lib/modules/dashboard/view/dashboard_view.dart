import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../routes/app_routes.dart';
import '../controllers/dashboard_controller.dart';
import '../../profile/views/profile_view.dart';
import '../../profile/bindings/profile_binding.dart';
import '../../../routes/app_pages.dart';

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF1C2541),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              right: -40,
              top: -60,
              child: Opacity(
                opacity: 0.15,
                child: Image.asset('assets/images/design-2.png', width: 320),
              ),
            ),
            Positioned(
              left: -30,
              top: 80,
              child: Opacity(
                opacity: 0.15,
                child: Image.asset('assets/images/design-1.png', width: 120),
              ),
            ),
            Column(
              children: [
                _buildHeader(size),
                const SizedBox(height: 8),
                Expanded(
                  child: Container(
                    width: size.width * 0.9,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                      child: Obx(() {
                        final menus = controller.menus;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tableau de bord One Price Sarl',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF203266),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Divider(),
                            const SizedBox(height: 12),
                            _buildStatsSection(),
                            const SizedBox(height: 18),
                            const Text(
                              'Modules & gestion',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0C0D34),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: GridView.builder(
                                physics: const BouncingScrollPhysics(),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 1.1,
                                ),
                                itemCount: menus.length,
                                itemBuilder: (_, i) => _menuTile(menus[i]),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 6, bottom: 10),
                  child: Text(
                    '© 2025 Cartelo OnePrice • OnePrice_App v2.0',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Size size) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Image.asset('assets/images/logo.png', height: size.height / 15, width: size.height / 15),
          const SizedBox(width: 10),
          Expanded(
            child: Obx(() => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.displayName.value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  controller.role.value,
                  style: const TextStyle(
                    color: Color(0xFFFE9879),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            )),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline_rounded, color: Colors.white),
            onPressed: () => Get.to(() => const ProfileView(), binding: ProfileBinding()),
            tooltip: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Obx(() => _kpiTile('Produits', controller.productCount.value.toString(), Icons.inventory_2_rounded)),
        _kpiTile('Vendeurs', controller.countResPartnerAll.value.toString(), Icons.store_mall_directory_rounded),
        _kpiTile('Clients', '—', Icons.people_alt_rounded),
      ],
    );
  }

  Widget _kpiTile(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8FC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF203266).withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 30, color: const Color(0xFF203266)),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF203266)),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF707070), fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile(dynamic m) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        final String? route = m.route is String ? (m.route as String).trim() : null;
        print('🧭 Navigation vers: $route');

        // ✅ CORRECTION CRITIQUE — INTERDICTION D’ACCÈS DIRECT AU PAIEMENT
        if (route == Routes.paiements) {
          Get.snackbar(
            'Paiement',
            'Veuillez ouvrir une vente pour accéder au paiement',
            snackPosition: SnackPosition.BOTTOM,
          );
          return;
        }

        if (route != null && route.isNotEmpty) {
          final exists = AppPages.pages.any((p) => p.name == route);
          if (!exists) {
            Get.snackbar(
              'Navigation',
              'Route "$route" introuvable dans AppPages.',
              snackPosition: SnackPosition.BOTTOM,
            );
            return;
          }
          Get.toNamed(route);
          return;
        }

        if (m.page != null) {
          if (m.binding != null) {
            Get.to(m.page as Widget Function(), binding: m.binding);
          } else {
            Get.to(m.page as Widget Function());
          }
        } else {
          Get.snackbar('Navigation', 'Aucune route définie pour ce menu.');
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF203266).withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(m.icon, size: 36, color: const Color(0xFF203266)),
            const SizedBox(height: 10),
            Text(
              m.label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0C0D34),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
