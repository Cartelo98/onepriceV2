import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/sale_order_line_controller.dart';
import '../../products/data/product_dao.dart';
import '../../products/data/product_model.dart';

class SaleOrderLineFormView extends GetView<SaleOrderLineController> {
  const SaleOrderLineFormView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    );

    Future<void> _pickProduct() async {
      final productDao = Get.find<ProductDao>();
      await productDao.ensureSchema();

      final items = <Product>[].obs;
      final isLoading = false.obs;

      final searchCtrl = TextEditingController();
      Timer? debounce;

      int offset = 0;
      const limit = 50;
      String currentQuery = '';

      Future<void> load({bool reset = false}) async {
        if (isLoading.value) return;
        isLoading.value = true;
        try {
          if (reset) {
            offset = 0;
            items.clear();
          }
          final page = await productDao.page(
            q: currentQuery.isEmpty ? null : currentQuery,
            limit: limit,
            offset: offset,
          );
          if (page.isNotEmpty) {
            items.addAll(page);
            offset += page.length;
          }
        } finally {
          isLoading.value = false;
        }
      }

      await load(reset: true);

      await showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Sélectionner un produit'),
            content: SizedBox(
              width: size.width * 0.85,
              height: size.height * 0.65,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Recherche produit (nom / code)…',
                    ),
                    onChanged: (val) {
                      debounce?.cancel();
                      debounce = Timer(const Duration(milliseconds: 250), () async {
                        currentQuery = val.trim();
                        await load(reset: true);
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Obx(
                          () => Stack(
                        children: [
                          NotificationListener<ScrollNotification>(
                            onNotification: (n) {
                              if (n.metrics.pixels >= n.metrics.maxScrollExtent - 60) {
                                load(reset: false);
                              }
                              return false;
                            },
                            child: ListView.builder(
                              itemCount: items.length,
                              itemBuilder: (_, i) {
                                final p = items[i];
                                final pu = (p.productPriceUnit is num)
                                    ? (p.productPriceUnit as num).toDouble()
                                    : 0.0;

                                return ListTile(
                                  title: Text(p.productName),
                                  subtitle: Text(
                                    [
                                      if (p.productCode.isNotEmpty) p.productCode,
                                      if (pu > 0) 'PU: ${pu.toStringAsFixed(0)}',
                                      if ((p.productQty ?? 0) != 0) 'Stock: ${p.productQty}',
                                    ].whereType<String>().join(' • '),
                                  ),
                                  onTap: () {
                                    controller.onProductSelected(p);
                                    Navigator.of(ctx).pop();
                                  },
                                );
                              },
                            ),
                          ),
                          if (isLoading.value)
                            const Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: LinearProgressIndicator(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      debounce?.cancel();
      searchCtrl.dispose();
    }

    TextFormField field({
      required TextEditingController ctrl,
      required String label,
      TextInputType? keyboardType,
      Widget? suffix,
      bool readOnly = false,
      VoidCallback? onTap,
    }) {
      return TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        readOnly: readOnly,
        onTap: onTap,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: suffix,
          border: inputBorder,
          enabledBorder: inputBorder,
          focusedBorder: inputBorder,
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF203266),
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
                height: size.height * 0.88,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(40),
                ),
                child: Obx(
                      () => Stack(
                    children: [
                      if (controller.isLoading.value) const LinearProgressIndicator(),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Image.asset(
                                  'assets/images/logo.png',
                                  height: size.height / 18,
                                  width: size.height / 18,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  controller.lineId == null ? 'Ajouter une ligne' : 'Modifier la ligne',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF203266),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF203266).withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'Vente #${controller.saleId}',
                                    style: const TextStyle(
                                      color: Color(0xFF203266),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Divider(),

                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  children: [
                                    const SizedBox(height: 8),

                                    // ✅ Produit sélectionnable
                                    field(
                                      ctrl: controller.productTextCtrl,
                                      label: 'Produit',
                                      readOnly: true,
                                      onTap: _pickProduct,
                                      suffix: const Icon(Icons.search, size: 18),
                                    ),

                                    const SizedBox(height: 12),

                                    field(
                                      ctrl: controller.qtyCtrl,
                                      label: 'Quantité',
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      suffix: const Icon(Icons.numbers, size: 18),
                                    ),

                                    const SizedBox(height: 12),

                                    field(
                                      ctrl: controller.puCtrl,
                                      label: 'Prix unitaire (FCFA)',
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      suffix: const Icon(Icons.payments_outlined, size: 18),
                                    ),

                                    const SizedBox(height: 12),

                                    field(
                                      ctrl: controller.uomCtrl,
                                      label: 'Unité (UoM)',
                                      suffix: const Icon(Icons.straighten_outlined, size: 18),
                                    ),

                                    const SizedBox(height: 90),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
                            boxShadow: [
                              BoxShadow(
                                offset: const Offset(0, -1),
                                blurRadius: 4,
                                color: Colors.black.withOpacity(0.05),
                              ),
                            ],
                          ),
                          child: SafeArea(
                            top: false,
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: Get.back,
                                    icon: const Icon(Icons.close),
                                    label: const Text('Annuler'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: controller.saveLine,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF203266),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.save),
                                    label: const Text('Enregistrer'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
