import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../marketing_place/services/marketing_place_sync_service.dart';
import '../controllers/marketing_sale_form_controller.dart';
import '../../marketing_place/data/marketing_place_model.dart';
import '../../products/data/product_model.dart';

class MarketingSaleFormView extends GetView<MarketingSaleFormController> {
  const MarketingSaleFormView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    );

    Future<void> _pickDate() async {
      FocusScope.of(context).unfocus();
      final now = DateTime.now();
      final selected = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (selected != null) {
        controller.dateCtrl.text =
        '${selected.day.toString().padLeft(2, '0')}/'
            '${selected.month.toString().padLeft(2, '0')}/'
            '${selected.year}';
      }
    }

    Future<void> _pickProduct() async {
      FocusScope.of(context).unfocus();

      final all = controller.products;
      final filtered = RxList<Product>.from(all);
      final searchCtrl = TextEditingController(); // ❌ PAS DE DISPOSE

      await Get.dialog(
        AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Sélectionner un produit'),
          content: SizedBox(
            width: size.width * 0.85,
            height: size.height * 0.6,
            child: Column(
              children: [
                TextField(
                  controller: searchCtrl,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Recherche produit…',
                  ),
                  onChanged: (v) {
                    final q = v.toLowerCase().trim();
                    filtered.assignAll(
                      all.where(
                            (p) =>
                        (p.productName ?? '').toLowerCase().contains(q) ||
                            (p.productCode ?? '').toLowerCase().contains(q),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Obx(
                        () => ListView.builder(
                      keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final p = filtered[i];
                        return ListTile(
                          title: Text(p.productName ?? ''),
                          subtitle: Text(p.productCode ?? ''),
                          onTap: () {
                            controller.onProductSelected(p);
                            Get.back();

                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              FocusManager.instance.primaryFocus?.unfocus();
                            });
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        barrierDismissible: false,
      );
    }


    Future<void> _pickPlace() async {
      FocusScope.of(context).unfocus();

      final all = controller.places;
      final filtered = RxList<MarketingPlace>.from(all);
      final searchCtrl = TextEditingController(); // ❌ PAS DE DISPOSE*
      await controller.refreshPlacesIfNeeded();


      await Get.dialog(
        WillPopScope(
          onWillPop: () async => true,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Point de vente'),
            content: SizedBox(
              width: size.width * 0.85,
              height: size.height * 0.6,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Recherche point de vente…',
                    ),
                    onChanged: (v) {
                      final q = v.toLowerCase().trim();
                      filtered.assignAll(
                        all.where(
                              (p) => (p.name ?? '').toLowerCase().contains(q),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Obx(
                          () => ListView.builder(
                        keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final p = filtered[i];
                          return ListTile(
                            title: Text(p.name ?? ''),
                            onTap: () {
                              controller.onPlaceSelected(p);

                              // ✅ fermer dialog
                              Get.back();

                              // ✅ unfocus FRAME SUIVANTE
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                FocusManager.instance.primaryFocus?.unfocus();
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        barrierDismissible: false,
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
              child: Image.asset('assets/images/design-1.png', width: 92),
            ),
            Positioned(
              right: 43,
              top: -103,
              child: Image.asset('assets/images/design-2.png', width: 268),
            ),
            Positioned(
              left: 6,
              top: 6,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                onPressed: () {
                  FocusScope.of(context).unfocus();
                  Get.back();
                },
              ),
            ),

            /// =================== CARD ===================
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
                      if (controller.loading.value)
                        const LinearProgressIndicator(),

                      /// ===== CONTENU SCROLLABLE (FIX) =====
                      Positioned.fill(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Image.asset('assets/images/logo.png', height: 36),
                                  const SizedBox(width: 10),
                                  const Text(
                                    'Market',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF203266),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Liste des ventes marketing',
                                    icon: const Icon(
                                      Icons.list_alt_rounded,
                                      color: Color(0xFF203266),
                                    ),
                                    onPressed: () {
                                      FocusManager.instance.primaryFocus?.unfocus();
                                      Get.toNamed('/marketing-sales');
                                    },
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: controller.isSynced ? Colors.green : Colors.orange,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      controller.isSynced ? 'Synchronisé' : 'Non synchronisé',
                                      style: const TextStyle(color: Colors.white, fontSize: 11),
                                    ),
                                  ),
                                ],
                              ),

                              const Divider(),
                              const SizedBox(height: 12),

                              TextFormField(
                                controller: controller.nameCtrl,
                                readOnly: true,
                                decoration: InputDecoration(
                                  labelText: 'Numéro',
                                  border: inputBorder,
                                ),
                              ),
                              const SizedBox(height: 12),

                              TextFormField(
                                controller: controller.dateCtrl,
                                readOnly: true,
                                onTap: _pickDate,
                                decoration: InputDecoration(
                                  labelText: 'Date',
                                  suffixIcon: const Icon(Icons.calendar_today, size: 18),
                                  border: inputBorder,
                                ),
                              ),
                              const SizedBox(height: 12),

                              TextFormField(
                                controller: controller.productCtrl,
                                readOnly: true,
                                onTap: _pickProduct,
                                decoration: InputDecoration(
                                  labelText: 'Produit',
                                  suffixIcon: const Icon(Icons.search),
                                  border: inputBorder,
                                ),
                              ),
                              const SizedBox(height: 12),

                              TextFormField(
                                controller: controller.placeCtrl,
                                readOnly: true,
                                onTap: _pickPlace,
                                decoration: InputDecoration(
                                  labelText: 'Point de vente',
                                  suffixIcon: const Icon(Icons.search),
                                  border: inputBorder,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Actualiser les points de vente',
                                icon: const Icon(Icons.refresh),
                                onPressed: () async {
                                  await controller.refreshPlacesIfNeeded();
                                  Get.snackbar(
                                    'Mise à jour',
                                    'Liste des points de vente actualisée',
                                  );
                                },
                              ),
                              const SizedBox(height: 12),

                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: controller.qtyCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText: 'Quantité',
                                        border: inputBorder,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      controller: controller.puCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText: 'PU',
                                        border: inputBorder,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              TextFormField(
                                controller: controller.totalCtrl,
                                readOnly: true,
                                decoration: InputDecoration(
                                  labelText: 'Total',
                                  border: inputBorder,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      /// =================== FOOTER ===================
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(40),
                            ),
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
                            child: Obx(() {
                              if (controller.isSynced) {
                                return const SizedBox.shrink(); // 🔒 vente déjà synchronisée
                              }

                              return Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: controller.saveAndSync,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF203266),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                      ),
                                      icon: const Icon(Icons.cloud_upload),
                                      label: Text(
                                        controller.isDetailMode.value
                                            ? 'Synchroniser'
                                            : 'Enregistrer & Synchroniser',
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
