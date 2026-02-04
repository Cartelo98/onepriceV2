import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/caisse_controller.dart';
import '../data/caisse_model.dart';
import '../../../core/network/legacy_backend_api.dart';
import '../../../core/config/app_config.dart';

class JournalView extends GetView<JournalController> {
  JournalView({super.key});

  final LegacyBackendApi _api = LegacyBackendApi();

  Future<void> _sync() async {
    final device = await AppConfig.deviceNumber();
    await controller.syncFromApi(
      _api,
      companyToken: AppConfig.companyToken,
      deviceNumber: device,
    );
  }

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
        hintText: 'Recherche (nom, token)…',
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
            // Décor comme Produits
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

            // Back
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

            // Carte contenu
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
                        // Header
                        LayoutBuilder(
                          builder: (ctx, c) {
                            return Row(
                              children: [
                                Image.asset(
                                  'assets/images/logo.png',
                                  height: size.height / 16,
                                  width: size.height / 16,
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'Caisses',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF203266),
                                  ),
                                ),
                                const Spacer(),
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
                                const SizedBox(width: 8),
                                // Bouton synchro
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                    const Color(0xFF203266),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: isBusy ? null : _sync,
                                  icon: const Icon(
                                    Icons.sync,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Sync',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        const Divider(),

                        if (isBusy) const LinearProgressIndicator(),

                        const SizedBox(height: 8),
                        // Barre d’outils
                        searchField,
                        const SizedBox(height: 8),

                        // Liste
                        Expanded(
                          child: (controller.items.isEmpty && isBusy)
                              ? const Center(
                            child: CircularProgressIndicator(),
                          )
                              : controller.items.isEmpty
                              ? const Center(
                            child: Text(
                              'Aucune caisse trouvée.',
                              style: TextStyle(
                                color: Color(0xFF203266),
                              ),
                            ),
                          )
                              : ListView.builder(
                            padding:
                            const EdgeInsets.only(bottom: 12),
                            itemCount: controller.items.length,
                            itemBuilder: (_, i) => _JournalCard(
                              journal: controller.items[i],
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

class _JournalCard extends StatelessWidget {
  final Journal journal;
  const _JournalCard({required this.journal});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0.6,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.point_of_sale),
        ),
        title: Text(
          journal.name ?? '(Sans nom)',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          'Token: ${journal.token ?? '-'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: () {
          // 👉 Si tu veux l’utiliser comme sélection de caisse pour le paiement :
          // Get.back(result: journal);
        },
      ),
    );
  }
}
