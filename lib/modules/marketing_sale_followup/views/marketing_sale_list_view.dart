// lib/modules/marketing_sale_followup/views/marketing_sale_list_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../controllers/marketing_sale_form_controller.dart';
import '../controllers/marketing_sale_list_controller.dart';
import '../data/marketing_sale_followup_model.dart';

class MarketingSaleListView extends GetView<MarketingSaleListController> {
  const MarketingSaleListView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    );

    final searchField = TextFormField(
      onChanged: controller.setQuery,
      decoration: InputDecoration(
        hintText: 'Recherche (numéro, point de vente)…',
        prefixIcon: const Icon(Icons.search, size: 18),
        isDense: true,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder,
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF203266),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF203266),
        onPressed: controller.createNewSale,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // ====== DECOR ======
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

            // ====== BACK ======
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

            // ====== CARD ======
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: size.width * 0.9,
                height: size.height * 0.85,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                  child: Obx(() {
                    final isBusy = controller.loading.value;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ===== HEADER =====
                        Row(
                          children: [
                            Image.asset(
                              'assets/images/logo.png',
                              height: size.height / 16,
                              width: size.height / 16,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Ventes marketing',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF203266),
                              ),
                            ),
                            const Spacer(),

// ===== STAT ICON =====
                            IconButton(
                              tooltip: 'Statistiques',
                              icon: const Icon(
                                Icons.bar_chart_rounded,
                                color: Color(0xFF203266),
                                size: 26,
                              ),
                              onPressed: () {
                                Get.toNamed(Routes.marketingSalesStats);
                              },
                            ),

// ===== COMPTEUR =====
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF203266),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${controller.total.value}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),

                          ],
                        ),

                        const SizedBox(height: 8),
                        const Divider(),

                        if (isBusy) const LinearProgressIndicator(),
                        const SizedBox(height: 8),

                        // ===== SEARCH =====
                        searchField,
                        const SizedBox(height: 8),

                        // ===== LIST =====
                        Expanded(
                          child: controller.items.isEmpty && isBusy
                              ? const Center(
                            child: CircularProgressIndicator(),
                          )
                              : controller.items.isEmpty
                              ? const Center(
                            child: Text(
                              'Aucune vente marketing trouvée.',
                              style: TextStyle(
                                color: Color(0xFF203266),
                              ),
                            ),
                          )
                              : ListView.builder(
                            padding:
                            const EdgeInsets.only(bottom: 12),
                            itemCount: controller.items.length,
                            itemBuilder: (_, i) =>
                                _MarketingSaleCard(
                                  sale: controller.items[i],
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
}

// ===================================================================
// CARD
// ===================================================================
class _MarketingSaleCard extends StatelessWidget {
  final MarketingSaleFollowup sale;
  const _MarketingSaleCard({required this.sale});

  @override
  Widget build(BuildContext context) {
    final isSynced = sale.isSynchronized == 1;

    return Card(
      elevation: 0.6,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isSynced ? Colors.green : Colors.orange,
          child: const Icon(Icons.campaign, color: Colors.white),
        ),
        title: Text(
          sale.name ?? '',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Date : ${sale.date}\nTotal : ${sale.amountTotal.toStringAsFixed(0)}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(
          isSynced ? Icons.cloud_done : Icons.cloud_upload,
          color: isSynced ? Colors.green : Colors.grey,
        ),
        onTap: () {
          Get.delete<MarketingSaleFormController>(force: true);

          Get.toNamed(
            Routes.marketingSaleForm,
            arguments: sale.id,
          );
        },

      ),
    );
  }
}
