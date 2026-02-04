import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/marketing_stats_controller.dart';

class MarketingSaleStatsView
    extends GetView<MarketingSaleStatsController> {
  const MarketingSaleStatsView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF203266),
      body: SafeArea(
        child: Stack(
          children: [
            // ────────────────────
            // DECORS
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
            // BACK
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
            // MAIN CARD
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
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    return Column(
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
                              'Statistiques marketing',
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

                        // ───────── CONTENT ─────────
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                // ================= GLOBAL =================
                                _statsSection(
                                  title: '📊 RÉSUMÉ GLOBAL',
                                  items: [
                                    _statLine(
                                      'Total ventes',
                                      controller.totalSales.value,
                                    ),
                                    _statLine(
                                      'Montant total',
                                      controller.totalAmount.value
                                          .toStringAsFixed(0),
                                      suffix: 'FCFA',
                                    ),
                                    _statLine(
                                      'Panier moyen',
                                      controller.avgAmount.value
                                          .toStringAsFixed(0),
                                      suffix: 'FCFA',
                                    ),
                                    _statLine(
                                      'Synchronisées',
                                      controller.syncedCount.value,
                                    ),
                                    _statLine(
                                      'Non synchronisées',
                                      controller.notSyncedCount.value,
                                    ),
                                  ],
                                ),

                                // ================= PAR JOUR =================
                                _statsSection(
                                  title: '📅 PAR JOUR',
                                  items: controller.statsByDay.entries
                                      .map(
                                        (e) => _statLine(
                                      e.key,
                                      '${e.value.count} | ${e.value.total.toStringAsFixed(0)}',
                                      suffix: 'FCFA',
                                    ),
                                  )
                                      .toList(),
                                ),

                                // ================= PAR MOIS =================
                                _statsSection(
                                  title: '🗓️ PAR MOIS',
                                  items: controller.statsByMonth.entries
                                      .map(
                                        (e) => _statLine(
                                      e.key,
                                      '${e.value.count} | ${e.value.total.toStringAsFixed(0)}',
                                      suffix: 'FCFA',
                                    ),
                                  )
                                      .toList(),
                                ),

                                // ================= PAR POINT DE VENTE =================
                                _statsSection(
                                  title: '🏪 PAR POINT DE VENTE',
                                  items: controller.statsByPlace.entries
                                      .map(
                                        (e) => _statLine(
                                      e.key,
                                      '${e.value.count} | ${e.value.total.toStringAsFixed(0)}',
                                      suffix: 'FCFA',
                                    ),
                                  )
                                      .toList(),
                                ),

                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────
  // UI HELPERS (IDENTIQUES SALEORDER)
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
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF203266),
            ),
          ),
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
