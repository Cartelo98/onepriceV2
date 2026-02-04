import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/sales_stats_controller.dart';

class SalesStatsView extends GetView<SalesStatsController> {
  const SalesStatsView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF203266),
      body: SafeArea(
        child: Stack(
          children: [
            // ────────────────────
            // DECORS (comme ailleurs)
            // ────────────────────
            Positioned(
              left: -26,
              top: 51,
              child: Image.asset(
                'assets/images/design-1.png',
                width: 92,
                height: 92,
              ),
            ),
            Positioned(
              right: 43,
              top: -103,
              child: Image.asset(
                'assets/images/design-2.png',
                width: 268,
                height: 268,
              ),
            ),
            Positioned(
              right: -19,
              top: 31,
              child: Image.asset(
                'assets/images/design-3.png',
                width: 65,
                height: 65,
              ),
            ),

            // ────────────────────
            // BOUTON RETOUR
            // ────────────────────
            Positioned(
              left: 6,
              top: 6,
              child: IconButton(
                onPressed: Get.back,
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                ),
              ),
            ),

            // ────────────────────
            // CONTAINER PRINCIPAL
            // ────────────────────
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: size.width * 0.9,
                height: size.height * 0.88,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(40),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Obx(
                        () => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ───────── HEADER ─────────
                        Row(
                          children: [
                            Image.asset(
                              'assets/images/logo.png',
                              height: size.height / 18,
                              width: size.height / 18,
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Statistiques',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF203266),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),
                        const Divider(),

                        // ───────── CONTENU ─────────
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                _statsSection(
                                  title: '📊 VENTES',
                                  items: [
                                    _statLine('Total ventes',
                                        controller.totalSales.value),
                                    _statLine('Synchronisées',
                                        controller.syncedSales.value),
                                    _statLine('Non synchronisées',
                                        controller.notSyncedSales.value),
                                    _statLine(
                                      'Chiffre d’affaires',
                                      controller.totalAmount.value
                                          .toStringAsFixed(0),
                                      suffix: 'FCFA',
                                    ),
                                  ],
                                ),

                                _statsSection(
                                  title: '💰 PAIEMENTS',
                                  items: [
                                    _statLine(
                                      'Montant encaissé',
                                      controller.totalPaid.value
                                          .toStringAsFixed(0),
                                      suffix: 'FCFA',
                                    ),
                                    _statLine(
                                      'Reste à encaisser',
                                      controller.totalRemaining.value
                                          .toStringAsFixed(0),
                                      suffix: 'FCFA',
                                    ),
                                  ],
                                ),

                                _statsSection(
                                  title: '📦 PRODUITS',
                                  items: [
                                    _statLine('Produits',
                                        controller.totalProducts.value),
                                    _statLine('Produits vendus',
                                        controller.soldProducts.value),
                                    _statLine('Produits non vendus',
                                        controller.unsoldProducts.value),
                                  ],
                                ),

                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────
  // UI HELPERS
  // ─────────────────────────────

  Widget _statsSection({
    required String title,
    required List<Widget> items,
  }) {
    return Card(
      elevation: 0.4,
      margin: const EdgeInsets.symmetric(vertical: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style:
              const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _statLine(String label, Object value, {String? suffix}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF203266),
              )),
          Text(
            suffix != null ? '$value $suffix' : '$value',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
