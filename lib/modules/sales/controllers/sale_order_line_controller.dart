import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sale_order_dao.dart';
import '../data/sale_order_line_model.dart';

import '../../products/data/product_dao.dart';
import '../../products/data/product_model.dart';

class SaleOrderLineController extends GetxController {
  final SaleOrderDao saleOrderDao;
  final ProductDao productDao;

  final int saleId;
  final int? lineId;

  SaleOrderLineController({
    required this.saleOrderDao,
    required this.productDao,
    required this.saleId,
    this.lineId,
  });

  // UI
  final isLoading = false.obs;

  // Champs
  final productCtrl = TextEditingController(); // contient l'id local du produit (int)
  final productTextCtrl = TextEditingController(); // affichage "id - name"
  final qtyCtrl = TextEditingController(text: '1');
  final puCtrl = TextEditingController(text: '0');
  final uomCtrl = TextEditingController(); // pas dans ton ProductModel -> laissé libre

  // Produit sélectionné
  final selectedProduct = Rxn<Product>();

  @override
  void onInit() {
    super.onInit();
    _loadIfEdit();
    // recalcul auto si l'utilisateur modifie quantité / PU
    qtyCtrl.addListener(_recomputeSubtotalPreview);
    puCtrl.addListener(_recomputeSubtotalPreview);
  }

  @override
  void onClose() {
    qtyCtrl.removeListener(_recomputeSubtotalPreview);
    puCtrl.removeListener(_recomputeSubtotalPreview);

    productCtrl.dispose();
    productTextCtrl.dispose();
    qtyCtrl.dispose();
    puCtrl.dispose();
    uomCtrl.dispose();
    super.onClose();
  }

  // -------- EDIT MODE (optionnel) --------
  Future<void> _loadIfEdit() async {
    if (lineId == null) return;

    isLoading.value = true;
    try {
      final line = await saleOrderDao.getLineById(lineId!);

      if (line == null) {
        Get.snackbar('Erreur', 'Ligne de vente introuvable');
        Get.back();
        return;
      }

      // ───────── REMPLISSAGE DES CHAMPS ─────────
      qtyCtrl.text = line.quantity.toString();
      puCtrl.text = line.pu.toString();
      uomCtrl.text = line.uom ?? '';

      // Produit
      final product = await productDao.getById(line.product);
      if (product != null) {
        selectedProduct.value = product;
        productCtrl.text = product.id.toString();
        productTextCtrl.text = '${product.id} - ${product.productName}';
      }

      debugPrint('🧪 Ligne chargée: id=$lineId');
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible de charger la ligne');
    } finally {
      isLoading.value = false;
    }
  }


  // -------- PRODUIT --------
  void onProductSelected(Product p) {
    selectedProduct.value = p;

    // ✅ on stocke l'id local produit (PRODUCT.id)
    productCtrl.text = '${p.id ?? 0}';

    // ✅ affichage lisible
    productTextCtrl.text = '${p.id ?? ''} - ${p.productName}';

    // ✅ auto fill PU si dispo
    final pu = (p.productPriceUnit is num) ? (p.productPriceUnit as num).toDouble() : 0.0;
    if (pu > 0) {
      puCtrl.text = pu.toStringAsFixed(0);
    }

    // uom: pas dans ProductModel -> laisser saisissable
    _recomputeSubtotalPreview();
  }

  // -------- SAVE --------
  Future<void> saveLine() async {
    final pid = int.tryParse(productCtrl.text.trim()) ?? 0;
    if (pid <= 0) {
      Get.snackbar('Produit', 'Sélectionne un produit');
      return;
    }

    final q = double.tryParse(qtyCtrl.text.replaceAll(',', '.').trim()) ?? 0;
    if (q <= 0) {
      Get.snackbar('Quantité', 'Quantité invalide');
      return;
    }

    final pu = double.tryParse(puCtrl.text.replaceAll(',', '.').trim()) ?? 0;
    if (pu < 0) {
      Get.snackbar('Prix', 'Prix invalide');
      return;
    }

    final subtotal = q * pu;

    final line = SaleOrderLine(
      id: lineId,
      product: pid,
      quantity: q,
      pu: pu,
      uom: uomCtrl.text.trim(),
      subtotal: subtotal,
      project: 0,
      isSynchronized: 0,
      saleorder: saleId,
    );

    isLoading.value = true;
    try {
      if (lineId == null) {
        await saleOrderDao.insertLine(line);
      } else {
        await saleOrderDao.updateLine(line);
      }
      Get.back(result: true); // ✅ retourner "OK" au form vente
    } catch (e) {
      Get.snackbar('Erreur', 'Impossible d’enregistrer la ligne: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _recomputeSubtotalPreview() {
    // si tu veux afficher un aperçu plus tard, tu peux créer un RxDouble
    // final q = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0;
    // final pu = double.tryParse(puCtrl.text.replaceAll(',', '.')) ?? 0;
    // subtotalPreview.value = q * pu;
  }
}
