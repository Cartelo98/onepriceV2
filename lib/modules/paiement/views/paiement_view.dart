import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/paiement_controller.dart';
import '../../contacts/data/partner_model.dart';
import '../../caisse/data/caisse_model.dart';

class PaiementView extends GetView<PaiementController> {
  const PaiementView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    );

    return Scaffold(
      backgroundColor: const Color(0xFF203266),
      body: SafeArea(
        child: Stack(
          children: [
            // 🎨 Décor comme JournalView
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

            // 🔙 Back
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

            // 🧾 Carte contenant le formulaire + liste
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
                    final isBusy = controller.isLoading.value;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 🧩 Header (logo, titre, compteur)
                        Row(
                          children: [
                            Image.asset(
                              'assets/images/logo.png',
                              height: size.height / 16,
                              width: size.height / 16,
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Paiements',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF203266),
                              ),
                            ),
                            const Spacer(),
                            // Compteur : nb de paiements synchronisés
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
                                  '${controller.paiementsSynced.length}',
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

                        // 🔄 Tout le contenu scrollable (formulaire + liste)
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Nouveau paiement',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF203266),
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // TYPE : client / fournisseur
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
                                    decoration: InputDecoration(
                                      labelText: 'Type',
                                      border: inputBorder,
                                      enabledBorder: inputBorder,
                                      focusedBorder: inputBorder,
                                      isDense: true,
                                      contentPadding:
                                      const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // PARTENAIRE
                                SizedBox(
                                  width: double.infinity,
                                  child: DropdownButtonFormField<ResPartner>(
                                    isExpanded: true,
                                    value: controller.selectedPartner.value,
                                    items: controller.partners.map((p) {
                                      final label =
                                          '${p.id ?? ''} - ${p.nom ?? ''}';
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
                                    decoration: InputDecoration(
                                      labelText: 'Partenaire',
                                      border: inputBorder,
                                      enabledBorder: inputBorder,
                                      focusedBorder: inputBorder,
                                      isDense: true,
                                      contentPadding:
                                      const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // CAISSE (Journal)
                                SizedBox(
                                  width: double.infinity,
                                  child: DropdownButtonFormField<Journal>(
                                    isExpanded: true,
                                    value: controller.selectedCaisse.value,
                                    items: controller.caisses.map((j) {
                                      final label =
                                          '${j.id ?? ''} - ${j.name}';
                                      return DropdownMenuItem<Journal>(
                                        value: j,
                                        child: Text(
                                          label,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: controller.onCaisseChanged,
                                    decoration: InputDecoration(
                                      labelText: 'Caisse',
                                      border: inputBorder,
                                      enabledBorder: inputBorder,
                                      focusedBorder: inputBorder,
                                      isDense: true,
                                      contentPadding:
                                      const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // MONTANT
                                TextFormField(
                                  controller: controller.montantCtrl,
                                  keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Montant',
                                    border: inputBorder,
                                    enabledBorder: inputBorder,
                                    focusedBorder: inputBorder,
                                    isDense: true,
                                    contentPadding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // DATE
                                TextFormField(
                                  controller: controller.dateCtrl,
                                  readOnly: true,
                                  decoration: InputDecoration(
                                    labelText: 'Date',
                                    border: inputBorder,
                                    enabledBorder: inputBorder,
                                    focusedBorder: inputBorder,
                                    isDense: true,
                                    contentPadding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    suffixIcon:
                                    const Icon(Icons.calendar_today),
                                  ),
                                  onTap: () async {
                                    final now = DateTime.now();
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: now,
                                      firstDate: DateTime(now.year - 2),
                                      lastDate: DateTime(now.year + 2),
                                    );
                                    if (picked != null) {
                                      controller.dateCtrl.text =
                                      '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
                                    }
                                  },
                                ),
                                const SizedBox(height: 12),

                                // NUMÉRO (généré, readonly)
                                TextFormField(
                                  controller: controller.numeroCtrl,
                                  readOnly: true,
                                  decoration: InputDecoration(
                                    labelText: 'Numéro',
                                    border: inputBorder,
                                    enabledBorder: inputBorder,
                                    focusedBorder: inputBorder,
                                    isDense: true,
                                    contentPadding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // UTILISATEUR CONNECTÉ
                                TextFormField(
                                  readOnly: true,
                                  decoration: InputDecoration(
                                    labelText: 'Utilisateur',
                                    border: inputBorder,
                                    enabledBorder: inputBorder,
                                    focusedBorder: inputBorder,
                                    isDense: true,
                                    contentPadding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    hintText: controller
                                        .currentUserName.value.isEmpty
                                        ? controller.currentUserLogin.value
                                        : controller.currentUserName.value,
                                  ),
                                ),
                                const SizedBox(height: 18),

                                // BOUTON ENREGISTRER + SYNC
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                      const Color(0xFF203266),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    icon: const Icon(Icons.save),
                                    label: const Text('Enregistrer'),
                                    onPressed: () async {
                                      await controller.saveAndSyncCombined();
                                    },
                                  ),
                                ),

                                const SizedBox(height: 24),
                                const Divider(),
                                const SizedBox(height: 8),

                                // 📜 Liste des paiements synchronisés
                                const Text(
                                  'Paiements synchronisés',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF203266),
                                  ),
                                ),
                                const SizedBox(height: 8),

                                Obx(() {
                                  final items =
                                  controller.paiementsSynced.toList();

                                  if (items.isEmpty) {
                                    return const Text(
                                      'Aucun paiement synchronisé pour le moment.',
                                      style: TextStyle(
                                        color: Color(0xFF203266),
                                      ),
                                    );
                                  }

                                  return ListView.builder(
                                    shrinkWrap: true,
                                    physics:
                                    const NeverScrollableScrollPhysics(),
                                    itemCount: items.length,
                                    itemBuilder: (ctx, i) {
                                      final p = items[i];
                                      return Card(
                                        elevation: 0.6,
                                        margin: const EdgeInsets.symmetric(
                                            vertical: 6),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(16),
                                        ),
                                        child: ListTile(
                                          leading: const CircleAvatar(
                                            child: Icon(Icons.payments),
                                          ),
                                          title: Text(
                                            p.name ?? 'Sans numéro',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          subtitle: Text(
                                            '${p.date ?? ''} — ${p.amountTotal?.toStringAsFixed(2) ?? '0.00'}',
                                          ),
                                          trailing: const Icon(
                                            Icons.cloud_done,
                                            color: Colors.green,
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                }),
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
}
