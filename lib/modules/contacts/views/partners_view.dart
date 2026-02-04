import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/partners_controller.dart';
import '../data/partner_model.dart';

class PartnersView extends GetView<PartnersController> {
  const PartnersView({super.key});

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
        hintText: 'Recherche (nom, téléphone, email)…',
        prefixIcon: const Icon(Icons.search, size: 18),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
            Positioned(
              left: -26, top: 51,
              child: Image.asset('assets/images/design-1.png', width: 92, height: 92),
            ),
            Positioned(
              right: 43, top: -103,
              child: Image.asset('assets/images/design-2.png', width: 268, height: 268),
            ),
            Positioned(
              right: -19, top: 31,
              child: Image.asset('assets/images/design-3.png', width: 65, height: 65),
            ),

            Positioned(
              left: 6, top: 6,
              child: IconButton(
                onPressed: Get.back,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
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
                    final isBusy = controller.loading.value && controller.items.isEmpty;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        LayoutBuilder(
                          builder: (ctx, c) {
                            final narrow = c.maxWidth < 420;
                            return Row(
                              children: [
                                Image.asset(
                                  'assets/images/logo.png',
                                  height: size.height / 16,
                                  width: size.height / 16,
                                ),
                                const SizedBox(width: 12),
                                const Text(
                                  'Contacts',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF203266),
                                  ),
                                ),
                                const Spacer(),
                                if (!narrow)
                                  OutlinedButton.icon(
                                    icon: Obx(() => controller.syncing.value
                                        ? const SizedBox(
                                      width: 14, height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                        : const Icon(Icons.sync)),
                                    label: const Text('Synchro'),
                                    onPressed: controller.syncing.value
                                        ? null
                                        : () => controller.syncFromServer(pageFetch: 300),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  )
                                else
                                  IconButton.outlined(
                                    tooltip: 'Synchroniser',
                                    icon: Obx(() => controller.syncing.value
                                        ? const SizedBox(
                                      width: 18, height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                        : const Icon(Icons.sync)),
                                    onPressed: controller.syncing.value
                                        ? null
                                        : () => controller.syncFromServer(pageFetch: 300),
                                  ),
                                const SizedBox(width: 8),
                                if (!narrow)
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Actualiser'),
                                    onPressed: controller.refreshList,
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  )
                                else
                                  IconButton.outlined(
                                    tooltip: 'Actualiser',
                                    icon: const Icon(Icons.refresh),
                                    onPressed: controller.refreshList,
                                  ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF203266),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Obx(() => Text(
                                    '${controller.total.value}',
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

                        // Barre d’outils : recherche + segments + ville
                        const SizedBox(height: 10),
                        searchField,
                        const SizedBox(height: 8),

                        _SegmentsBar(controller: controller),
                        const SizedBox(height: 6),

                        _CityFilter(controller: controller),
                        const SizedBox(height: 6),

                        _CountersStrip(controller: controller),
                        const SizedBox(height: 6),

                        // Liste
                        Expanded(
                          child: isBusy
                              ? const Center(child: CircularProgressIndicator())
                              : controller.items.isEmpty
                              ? const Center(
                            child: Text(
                              'Aucun contact trouvé.',
                              style: TextStyle(color: Color(0xFF203266)),
                            ),
                          )
                              : RefreshIndicator(
                            onRefresh: controller.refreshList,
                            child: ListView.builder(
                              controller: controller.scrollCtrl,
                              padding: const EdgeInsets.only(bottom: 12),
                              itemCount: controller.items.length + (controller.hasMore ? 1 : 0),
                              itemBuilder: (_, i) {
                                if (i >= controller.items.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Center(child: CircularProgressIndicator()),
                                  );
                                }
                                final p = controller.items[i];
                                return _PartnerCard(
                                  partner: p,
                                  onCopyRef: () => _copyRef(p),
                                );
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

  Future<void> _copyRef(ResPartner p) async {
    final ref = p.ref ?? p.partnerToken ?? '';
    if (ref.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: ref));
    Get.snackbar('Référence copiée', ref, snackPosition: SnackPosition.BOTTOM);
  }
}

// ───────────────────────────────────────────────────────────────
// Segments
// ───────────────────────────────────────────────────────────────
class _SegmentsBar extends StatelessWidget {
  const _SegmentsBar({required this.controller});
  final PartnersController controller;

  @override
  Widget build(BuildContext context) {
    const items = <({String key, String label, IconData icon})>[
      (key: 'all',        label: 'Tous',         icon: Icons.list_alt),
      (key: 'with_phone', label: 'Avec tél.',    icon: Icons.phone),
      (key: 'with_email', label: 'Avec email',   icon: Icons.email_outlined),
      (key: 'customers',   label: 'Clients',      icon: Icons.shopping_bag_outlined),
      (key: 'suppliers',   label: 'Fournisseurs', icon: Icons.local_shipping_outlined),
      (key: 'companies',   label: 'Sociétés',     icon: Icons.apartment),
      (key: 'persons',     label: 'Personnes',    icon: Icons.person_outline),
    ];

    return Obx(() {
      final selected = controller.segment.value;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final it in items) ...[
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: selected == it.key,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(it.icon, size: 16),
                      const SizedBox(width: 6),
                      Text(it.label),
                    ],
                  ),
                  selectedColor: const Color(0xFF203266),
                  labelStyle: TextStyle(
                    color: selected == it.key ? Colors.white : const Color(0xFF203266),
                    fontWeight: FontWeight.w600,
                  ),
                  backgroundColor: const Color(0xFFEFF3FF),
                  onSelected: (isSelected) {
                    controller.setSegment(isSelected ? it.key : 'all');
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: selected == it.key
                          ? const Color(0xFF203266)
                          : const Color(0xFF203266).withOpacity(.25),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}


// ───────────────────────────────────────────────────────────────
// Champ "Ville" -> segment "city:<ville>"
// ───────────────────────────────────────────────────────────────
class _CityFilter extends StatefulWidget {
  const _CityFilter({required this.controller});
  final PartnersController controller;

  @override
  State<_CityFilter> createState() => _CityFilterState();
}

class _CityFilterState extends State<_CityFilter> {
  late final TextEditingController _cityCtrl;

  @override
  void initState() {
    super.initState();
    _cityCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isCitySeg = widget.controller.segment.value.startsWith('city:');
      final currentCity = isCitySeg
          ? widget.controller.segment.value.substring('city:'.length)
          : '';
      if (_cityCtrl.text != currentCity) {
        _cityCtrl.text = currentCity;
      }

      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: _cityCtrl,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Filtrer par ville… (ex: Douala)',
                prefixIcon: Icon(Icons.location_on, size: 18),
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              ),
              onSubmitted: (v) {
                final city = v.trim();
                if (city.isEmpty) {
                  widget.controller.setSegment('all');
                } else {
                  widget.controller.setSegment('city:$city');
                }
              },
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: () {
              final city = _cityCtrl.text.trim();
              if (city.isEmpty) {
                widget.controller.setSegment('all');
              } else {
                widget.controller.setSegment('city:$city');
              }
            },
            child: const Text('Ville'),
          ),
        ],
      );
    });
  }
}

// ───────────────────────────────────────────────────────────────
// Bandeau de compteurs segmentés
// ───────────────────────────────────────────────────────────────
class _CountersStrip extends StatelessWidget {
  const _CountersStrip({required this.controller});
  final PartnersController controller;

  @override
  Widget build(BuildContext context) {
    TextStyle s(bool strong) => TextStyle(
      fontSize: 12.5,
      color: strong ? Colors.white : const Color(0xFF203266),
      fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
    );

    Widget pill(String label, String value, {bool strong = false}) {
      return Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: strong ? const Color(0xFF203266) : const Color(0xFFEFF3FF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: strong ? const Color(0xFF203266) : const Color(0xFF203266).withOpacity(.25),
          ),
        ),
        child: Row(
          children: [
            Text(label, style: s(strong)),
            const SizedBox(width: 6),
            Text(value, style: s(strong)),
          ],
        ),
      );
    }

    return Obx(() {
      final seg = controller.segment.value;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            pill('Total',     '${controller.total.value}',      strong: seg == 'all'),
            pill('Tél.',      '${controller.cWithPhone.value}', strong: seg == 'with_phone'),
            pill('Email',     '${controller.cWithEmail.value}', strong: seg == 'with_email'),
            pill('Clients',   '${controller.cCustomers.value}', strong: seg == 'customers'),
            pill('Fourn.',    '${controller.cSuppliers.value}', strong: seg == 'suppliers'),
            pill('Sociétés',  '${controller.cCompanies.value}', strong: seg == 'companies'),
          ],
        ),
      );
    });
  }
}

// ───────────────────────────────────────────────────────────────
// Carte Contact
// ───────────────────────────────────────────────────────────────
class _PartnerCard extends StatelessWidget {
  final ResPartner partner;
  final VoidCallback onCopyRef;

  const _PartnerCard({
    required this.partner,
    required this.onCopyRef,
  });

  @override
  Widget build(BuildContext context) {
    final name = partner.displayName;
    final secondary = partner.secondaryLine;
    final ref = partner.displayRef;

    return Card(
      elevation: 0.6,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 64,
                height: 64,
                color: const Color(0xFFF1F2F6),
                child: Center(
                  child: Text(
                    partner.initials,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF203266),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Infos
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre + rôles
                  Text(
                    partner.primaryLine,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.visible,
                    style: const TextStyle(
                      fontSize: 15.5,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0C0D34),
                    ),
                  ),
                  const SizedBox(height: 6),

                  if (secondary.isNotEmpty)
                    _kvRow(Icons.info_outline, secondary),

                  // Société (company_id)
                  _kvRow(Icons.apartment, partner.displayCompanyId, subtle: true),

                  if (ref.isNotEmpty)
                    _kvRow(Icons.tag, 'Ref: $ref', subtle: true),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Menu contextuel
            PopupMenuButton<String>(
              onSelected: (v) {
                switch (v) {
                  case 'copy_ref':
                    onCopyRef();
                    break;
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'copy_ref',
                  child: ListTile(
                    leading: Icon(Icons.copy),
                    title: Text('Copier la référence'),
                  ),
                ),
              ],
              child: const Padding(
                padding: EdgeInsets.all(6.0),
                child: Icon(Icons.more_horiz),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kvRow(IconData icon, String value, {bool subtle = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.black45),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: subtle ? Colors.black54 : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
