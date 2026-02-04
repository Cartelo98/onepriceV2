// lib/modules/sales/views/sale_order_list_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ⬇️ on importe maintenant le bon controller
import '../controllers/sale_order_list_controller.dart';
import '../data/sale_order_model.dart';

class SaleOrderListView extends GetView<SaleOrderListController> {
  const SaleOrderListView({super.key});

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
        hintText: 'Recherche (nom, client)…',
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
                        Row(
                          children: [
                            Image.asset(
                              'assets/images/logo.png',
                              height: size.height / 16,
                              width: size.height / 16,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Ventes',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF203266),
                              ),
                            ),
                            const Spacer(),
                            // Stats bouton
                            IconButton(
                              onPressed: () => Get.toNamed('/sales/stats'),
                              icon: const Icon(
                                Icons.bar_chart,
                                color: Color(0xFF203266),
                              ),
                            ),

                            // Compteur
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF203266),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Obx(
                                    () => Text(
                                  '${controller.total.value}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Divider(),

                        if (isBusy) const LinearProgressIndicator(),
                        const SizedBox(height: 8),

                        searchField,
                        const SizedBox(height: 8),

                        Expanded(
                          child: controller.items.isEmpty && isBusy
                              ? const Center(
                            child: CircularProgressIndicator(),
                          )
                              : controller.items.isEmpty
                              ? const Center(
                            child: Text(
                              'Aucune vente trouvée.',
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
                                _SaleOrderCard(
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

class _SaleOrderCard extends StatelessWidget {
  final SaleOrder sale;
  const _SaleOrderCard({required this.sale});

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
          child: const Icon(Icons.receipt_long, color: Colors.white),
        ),
        title: Text(
          sale.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Date: ${sale.date}\nTotal: ${sale.amountTotal.toStringAsFixed(0)}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(
          isSynced ? Icons.cloud_done : Icons.cloud_upload,
          color: isSynced ? Colors.green : Colors.grey,
        ),
        onTap: () => Get.toNamed('/sales/form', arguments: sale.id),
      ),
    );
  }
}
