import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/paiement_controller.dart';
import '../../contacts/data/partner_model.dart';
import '../../caisse/data/caisse_model.dart';

class PaiementFormView extends GetView<PaiementController> {
  const PaiementFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau paiement'),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: controller.formKey,
            child: Column(
              children: [
                // =============================
                // TYPE : client / fournisseur
                // =============================
                SizedBox(
                  width: double.infinity,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: controller.selectedType.value,
                    items: const [
                      DropdownMenuItem(
                        value: 'client',
                        child: Text('Client'),
                      ),
                      DropdownMenuItem(
                        value: 'fournisseur',
                        child: Text('Fournisseur'),
                      ),
                    ],
                    onChanged: controller.onTypeChanged,
                    decoration: const InputDecoration(
                      labelText: 'Type',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // =============================
                // PARTENAIRE
                // =============================
                SizedBox(
                  width: double.infinity,
                  child: DropdownButtonFormField<ResPartner>(
                    isExpanded: true,
                    value: controller.selectedPartner.value,
                    items: controller.partners.map((p) {
                      final label = '${p.id ?? ''} - ${p.nom ?? ''}';
                      return DropdownMenuItem<ResPartner>(
                        value: p,
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      );
                    }).toList(),
                    onChanged: controller.onPartnerChanged,
                    decoration: const InputDecoration(
                      labelText: 'Partenaire',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // =============================
                // CAISSE (AUTO / VERROUILLÉE)
                // =============================
                SizedBox(
                  width: double.infinity,
                  child: Obx(() {
                    return DropdownButtonFormField<Journal>(
                      isExpanded: true,
                      value: controller.selectedCaisse.value,
                      items: controller.caisses.map((j) {
                        final label = '${j.id ?? ''} - ${j.name ?? ''}';
                        return DropdownMenuItem<Journal>(
                          value: j,
                          child: Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        );
                      }).toList(),
                      onChanged: controller.isCaisseLocked.value
                          ? null // 🔒 verrouillage effectif
                          : controller.onCaisseChanged,
                      decoration: InputDecoration(
                        labelText: controller.isCaisseLocked.value
                            ? 'Caisse (auto – ${controller.currentUserCity.value})'
                            : 'Caisse',
                        border: const OutlineInputBorder(),
                        suffixIcon: controller.isCaisseLocked.value
                            ? const Icon(Icons.lock, size: 18)
                            : null,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),

                // =============================
                // MONTANT
                // =============================
                TextFormField(
                  controller: controller.montantCtrl,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Montant',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                // =============================
                // DATE
                // =============================
                TextFormField(
                  controller: controller.dateCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: now,
                      firstDate: DateTime(now.year - 5),
                      lastDate: DateTime(now.year + 5),
                    );
                    if (picked != null) {
                      controller.dateCtrl.text =
                      '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
                    }
                  },
                ),
                const SizedBox(height: 12),

                // =============================
                // NUMÉRO (AUTO)
                // =============================
                TextFormField(
                  controller: controller.numeroCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Numéro (auto)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                // =============================
                // UTILISATEUR CONNECTÉ
                // =============================
                TextFormField(
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Utilisateur',
                    border: const OutlineInputBorder(),
                    hintText: controller.currentUserName.value.isNotEmpty
                        ? controller.currentUserName.value
                        : controller.currentUserLogin.value,
                  ),
                ),
                const SizedBox(height: 24),

                // =============================
                // ACTION
                // =============================
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      try {
                        await controller.saveAndSyncCombined();
                        // Optionnel :
                        // Get.back();
                      } catch (e) {
                        Get.snackbar(
                          'Erreur',
                          e.toString(),
                          snackPosition: SnackPosition.BOTTOM,
                        );
                      }
                    },
                    icon: const Icon(Icons.save),
                    label: const Text('Enregistrer & synchroniser'),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
