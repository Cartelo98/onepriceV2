// lib/modules/products/views/products_view.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/products_controller.dart';
import '../data/product_model.dart';

class ProductsView extends GetView<ProductsController> {
  const ProductsView({super.key});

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
        hintText: 'Recherche (nom, code)…',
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
      body: SafeArea(
        child: Stack(
          children: [
            // Back
            Positioned(
              left: 6,
              top: 6,
              child: IconButton(
                onPressed: Get.back,
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white),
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
                    final isBusy =
                        controller.loading.value && controller.items.isEmpty;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ================= HEADER =================
                        LayoutBuilder(
                          builder: (ctx, c) {
                            final narrow = c.maxWidth < 420;
                            return Row(
                              children: [
                                const Icon(Icons.inventory_2,
                                    color: Color(0xFF203266)),
                                const SizedBox(width: 12),
                                const Text(
                                  'Produits',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF203266),
                                  ),
                                ),
                                const Spacer(),

                                // 🔄 SYNC
                                if (!narrow)
                                  OutlinedButton.icon(
                                    icon: Obx(() => controller.syncing.value
                                        ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                        : const Icon(Icons.sync)),
                                    label: const Text('Synchro'),
                                    onPressed: controller.syncing.value
                                        ? null
                                        : () =>
                                        controller.syncFromServer(pageFetch: 200),
                                  )
                                else
                                  IconButton.outlined(
                                    tooltip: 'Synchroniser',
                                    icon: Obx(() => controller.syncing.value
                                        ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                        : const Icon(Icons.sync)),
                                    onPressed: controller.syncing.value
                                        ? null
                                        : () =>
                                        controller.syncFromServer(pageFetch: 200),
                                  ),

                                const SizedBox(width: 8),

                                // 🔁 REFRESH
                                if (!narrow)
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Actualiser'),
                                    onPressed: controller.syncFromServer,
                                  )
                                else
                                  IconButton.outlined(
                                    tooltip: 'Actualiser',
                                    icon: const Icon(Icons.refresh),
                                    onPressed: controller.refreshList,
                                  ),

                                const SizedBox(width: 8),

                                // COUNTER
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF203266),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Obx(() => Text(
                                    '${controller.totalCount.value}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )),
                                ),
                              ],
                            );
                          },
                        ),

                        const SizedBox(height: 8),
                        const Divider(height: 1),

                        // ================= TOOLBAR =================
                        const SizedBox(height: 10),
                        searchField,
                        const SizedBox(height: 8),

                        _Toolbar(controller: controller),
                        const SizedBox(height: 8),

                        // ================= LIST =================
                        Expanded(
                          child: isBusy
                              ? const Center(
                              child: CircularProgressIndicator())
                              : controller.items.isEmpty
                              ? const Center(
                            child: Text(
                              'Aucun produit trouvé.',
                              style: TextStyle(
                                  color: Color(0xFF203266)),
                            ),
                          )
                              : RefreshIndicator(
                            onRefresh: controller.refreshList,
                            child: ListView.builder(
                              controller: controller.scrollCtrl,
                              padding:
                              const EdgeInsets.only(bottom: 12),
                              itemCount: controller.items.length +
                                  (controller.hasMore ? 1 : 0),
                              itemBuilder: (_, i) {
                                if (i >= controller.items.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Center(
                                        child:
                                        CircularProgressIndicator()),
                                  );
                                }

                                final p = controller.items[i];
                                return _ProductCard(product: p);
                              },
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

// ───────────────────────────────────────────────
// TOOLBAR
// ───────────────────────────────────────────────
class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.controller});
  final ProductsController controller;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        DropdownButtonHideUnderline(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE0E0E0)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Obx(() {
              return DropdownButton<String>(
                value: controller.currentSort.value,
                items: const [
                  DropdownMenuItem(
                      value: 'name_asc', child: Text('Nom ↑')),
                  DropdownMenuItem(
                      value: 'name_desc', child: Text('Nom ↓')),
                  DropdownMenuItem(
                      value: 'price_asc', child: Text('Prix ↑')),
                  DropdownMenuItem(
                      value: 'price_desc', child: Text('Prix ↓')),
                  DropdownMenuItem(
                      value: 'qty_desc', child: Text('Stock ↓')),
                ],
                onChanged: (v) =>
                    controller.changeSort(v ?? 'name_asc'),
              );
            }),
          ),
        ),

        Obx(() {
          final selected =
          controller.activeFilters.contains('low_stock');
          return FilterChip(
            label: const Text('Stock < 5'),
            selected: selected,
            onSelected: (_) => controller.toggleFilter('low_stock'),
          );
        }),
      ],
    );
  }
}

// ───────────────────────────────────────────────
// PRODUCT CARD (CLIQUABLE)
// ───────────────────────────────────────────────
class _ProductCard extends StatelessWidget {
  final Product product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final qty = product.productQty ?? 0;

    return InkWell(
      onTap: () {
        Get.bottomSheet(
          _ProductDetails(product: product),
          isScrollControlled: true,
        );
      },
      child: Card(
        elevation: 0.6,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: qty <= 0
                      ? Colors.red.shade100
                      : qty < 5
                      ? Colors.orange.shade100
                      : Colors.green.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    '$qty',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.productName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Code: ${product.productCode}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    if (product.productPriceUnit != null)
                      Text(
                        'PU: ${product.productPriceUnit}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────
// DETAILS PRODUIT
// ───────────────────────────────────────────────
class _ProductDetails extends StatelessWidget {
  final Product product;

  const _ProductDetails({required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
      EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.productName,
              style:
              const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text('Code : ${product.productCode}'),
            Text('Prix unitaire : ${product.productPriceUnit ?? '-'}'),
            Text('Stock disponible : ${product.productQty ?? 0}'),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: Get.back,
                child: const Text('Fermer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
