import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../controllers/sale_order_controller.dart';
import '../../contacts/data/partner_dao.dart';
import '../../contacts/data/partner_model.dart';

class SaleOrderFormView extends GetView<SaleOrderController> {
  const SaleOrderFormView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isSynced =
        controller.sale.value != null &&
            controller.sale.value!.isSynchronized == 1;


    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    );

    Future<void> _pickDate() async {
      final now = DateTime.now();
      final parts = controller.dateCtrl.text.split('/');
      DateTime? initial;
      if (parts.length == 3) {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (d != null && m != null && y != null) {
          initial = DateTime(y, m, d);
        }
      }
      final selected = await showDatePicker(
        context: context,
        initialDate: initial ?? now,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (selected != null) {
        controller.dateCtrl.text =
        '${selected.day.toString().padLeft(2, '0')}/${selected.month.toString().padLeft(2, '0')}/${selected.year}';
      }
    }

    Future<void> _pickPartner() async {
      final partnerDao = Get.find<PartnerDao>();
      final allPartners = await partnerDao.getAll();

      final filtered = RxList<ResPartner>(allPartners);
      final searchCtrl = TextEditingController();

      await showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Sélectionner un client'),
            content: SizedBox(
              width: size.width * 0.8,
              height: size.height * 0.6,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Recherche client…',
                    ),
                    onChanged: (val) {
                      final q = val.toLowerCase().trim();
                      filtered.assignAll(
                        allPartners.where(
                              (p) =>
                          (p.nom ?? '').toLowerCase().contains(q) ||
                              (p.phone ?? '').toLowerCase().contains(q) ||
                              (p.email ?? '').toLowerCase().contains(q),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Obx(
                          () => ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final p = filtered[i];
                          return ListTile(
                            title: Text(p.nom ?? ''),
                            subtitle: Text(
                              [
                                if ((p.phone ?? '').isNotEmpty) p.phone,
                                if ((p.email ?? '').isNotEmpty) p.email,
                              ].whereType<String>().join(' • '),
                            ),
                            onTap: () {
                              controller.onPartnerSelected(p);
                              Navigator.of(ctx).pop();
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      // ✅ IMPORTANT : dialog fermé → on dispose
      searchCtrl.dispose();
    }

    final numberField = TextFormField(
      controller: controller.numberCtrl,
      focusNode: controller.numberFocus,
      readOnly: true,
      decoration: InputDecoration(
        labelText: 'Numéro de vente',
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder,
      ),
    );

    final dateField = TextFormField(
      controller: controller.dateCtrl,
      focusNode: controller.dateFocus,
      readOnly: true,
      enabled: !isSynced,
      onTap: _pickDate,
      decoration: InputDecoration(
        labelText: 'Date',
        suffixIcon: const Icon(Icons.calendar_today, size: 18),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder,
      ),
    );

    /// ✅ Total = auto (PU*Qté des lignes). On n'écrit pas dedans.
    final totalField = TextFormField(
      controller: controller.totalCtrl,
      focusNode: controller.totalFocus,
      readOnly: true,
      decoration: InputDecoration(
        labelText: 'Montant total (FCFA)',
        helperText: 'Le total est calculé automatiquement via les lignes.',
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder,
      ),
    );

    final partnerField = TextFormField(
      controller: controller.partnerTextCtrl,
      focusNode: controller.partnerFocus,
      readOnly: true,
      enabled: !isSynced,
      onTap: isSynced ? null : _pickPartner,
      decoration: InputDecoration(
        labelText: 'Client',
        suffixIcon: const Icon(Icons.search, size: 18),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder,
      ),
    );

    final zoneField = Obx(
          () => DropdownButtonFormField<String>(
        isExpanded: true, // ✅
        value: controller.selectedZone.value.isEmpty
            ? null
            : controller.selectedZone.value,
        items: controller.zones.map((z) {
          return DropdownMenuItem<String>(
            value: z,
            child: Text(
              z,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          );
        }).toList(),
        onChanged: isSynced ? null : controller.onZoneChanged,
        decoration: InputDecoration(
          labelText: 'Zone',
          border: inputBorder,
          enabledBorder: inputBorder,
          focusedBorder: inputBorder,
        ),
      ),
    );


    final userField = Obx(
          () => DropdownButtonFormField<int>(
        isExpanded: true, // ✅ OBLIGATOIRE
        value: controller.selectedUser.value?.id,
        items: controller.users.map((u) {
          return DropdownMenuItem<int>(
            value: u.id,
            child: Text(
              '${u.id} - ${u.name}',
              overflow: TextOverflow.ellipsis, // ✅ sécurité texte long
              maxLines: 1,
            ),
          );
        }).toList(),
            onChanged: isSynced
                ? null
                : (id) {
              final u =
              controller.users.firstWhereOrNull((e) => e.id == id);
              controller.onUserChanged(u);
            },
        decoration: InputDecoration(
          labelText: 'Utilisateur',
          border: inputBorder,
          enabledBorder: inputBorder,
          focusedBorder: inputBorder,
        ),
      ),
    );


    Future<void> _goToAddLine() async {
      // ✅ Fermer clavier / focus si ouvert
      controller.unfocusAll();

      // 1) si vente pas encore créée => sauvegarder le header (sans revenir en arrière)
      if (controller.sale.value?.id == null) {
        final saved = await controller.saveHeaderOnly(); // ✅ ne fait pas Get.back()
        if (saved == null) return;
      }

      final id = controller.sale.value!.id!;
      await Get.toNamed(
        '/sales/lines/form',
        arguments: {'saleId': id},
      );

      // 2) au retour de l'écran ligne, on recharge
      await controller.refreshLinesAndTotals();
    }

    return Scaffold(
      backgroundColor: const Color(0xFF203266),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              left: -26,
              top: 51,
              child: Image.asset('assets/images/design-1.png', width: 92, height: 92),
            ),
            Positioned(
              right: 43,
              top: -103,
              child: Image.asset('assets/images/design-2.png', width: 268, height: 268),
            ),
            Positioned(
              right: -19,
              top: 31,
              child: Image.asset('assets/images/design-3.png', width: 65, height: 65),
            ),
            Positioned(
              left: 6,
              top: 6,
              child: IconButton(
                onPressed: () {
                  controller.unfocusAll();
                  Get.back();
                },
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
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
                                  controller.sale.value?.id == null
                                      ? 'Nouvelle vente'
                                      : 'Vente ${controller.sale.value?.name}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF203266),
                                  ),
                                ),
                                const Spacer(),
                                Builder(
                                  builder: (_) {
                                    final s = controller.sale.value;
                                    final synced = s != null && s.isSynchronized == 1;
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: synced ? Colors.green : Colors.orange,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            synced ? Icons.cloud_done : Icons.cloud_upload,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 4),
                                          InkWell(
                                            onTap: () {
                                              controller.unfocusAll();
                                              Get.offNamed(Routes.salesList);
                                            },
                                            child: const Icon(
                                              Icons.list_alt,
                                              size: 18,
                                              color: Colors.white,
                                            ),
                                          ),

                                          Text(
                                            synced ? 'Synchronisé' : 'Non sync',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Divider(),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(child: numberField),
                                        const SizedBox(width: 8),
                                        Expanded(child: dateField),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    userField,
                                    const SizedBox(height: 12),
                                    zoneField,
                                    const SizedBox(height: 12),
                                    partnerField,
                                    const SizedBox(height: 12),
                                    totalField,
                                    const SizedBox(height: 6),
                                    Text(
                                      'Payé : ${controller.alreadyPaid.value.toStringAsFixed(0)} FCFA   |   '
                                          'Reste : ${controller.reste.value.toStringAsFixed(0)} FCFA',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF203266),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Lignes de vente',
                                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                        ),
                                        TextButton.icon(
                                          onPressed: controller.isLoading.value ? null : _goToAddLine,
                                          icon: const Icon(Icons.add),
                                          label: const Text('Ajouter'),
                                        ),
                                      ],
                                    ),
                                    Obx(() {
                                      if (controller.lines.isEmpty) {
                                        return const Padding(
                                          padding: EdgeInsets.symmetric(vertical: 8.0),
                                          child: Text(
                                            'Aucune ligne pour le moment.',
                                            style: TextStyle(color: Colors.grey, fontSize: 12),
                                          ),
                                        );
                                      }
                                      return ListView.builder(
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        itemCount: controller.lines.length,
                                        itemBuilder: (_, i) {
                                          final line = controller.lines[i];
                                          return Card(
                                            elevation: 0.2,
                                            margin: const EdgeInsets.symmetric(vertical: 4),
                                            child: ListTile(
                                              title: Obx(() {
                                                final name =
                                                    controller.productNames[line.product] ?? 'Produit inconnu';
                                                return Text(
                                                  name,
                                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                                );
                                              }),

                                              subtitle: Text(
                                                'Qté: ${line.quantity}  |  PU: ${line.pu}  |  Total: ${line.subtotal}',
                                              ),
                                              trailing: IconButton(
                                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                                onPressed: () => controller.removeLine(line),
                                              ),
                                              onTap: isSynced ? null: () async {
                                                final sid = controller.sale.value?.id;
                                                if (sid == null) return;
                                                await Get.toNamed(
                                                  '/sales/lines/form',
                                                  arguments: {'saleId': sid, 'lineId': line.id},
                                                );
                                                await controller.refreshLinesAndTotals();
                                              },
                                            ),
                                          );
                                        },
                                      );
                                    }),
                                    const SizedBox(height: 80),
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
                                if (!isSynced)
                                  IconButton(
                                    onPressed: () async {
                                      controller.unfocusAll();

                                      final s = controller.sale.value;
                                      if (s == null || s.id == null) {
                                        Get.back();
                                        return;
                                      }

                                      final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Supprimer'),
                                          content: Text('Supprimer la vente ${s.name} ?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.of(ctx).pop(false),
                                              child: const Text('Annuler'),
                                            ),
                                            TextButton(
                                              onPressed: () => Navigator.of(ctx).pop(true),
                                              child: const Text(
                                                'Supprimer',
                                                style: TextStyle(color: Colors.red),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (ok == true) await controller.deleteSale();
                                    },
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  ),

                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: controller.openPaiement,
                                    icon: const Icon(Icons.payments_outlined),
                                    label: const Text('Paiement'),
                                  ),
                                ),

                                if (!isSynced) ...[
                                  const SizedBox(width: 8),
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
                                      label: const Text('Sync'),
                                    ),
                                  ),
                                ],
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
