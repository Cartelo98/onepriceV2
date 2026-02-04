import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/project_controller.dart';
import '../data/project_model.dart';

class ProjectsView extends GetView<ProjectsController> {
  const ProjectsView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
    );

    final searchField = TextFormField(
      onChanged: (v) => controller.query.value = v,
      decoration: InputDecoration(
        hintText: 'Recherche (nom, code, token)…',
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
            // Décor (optionnel)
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

            // Back
            Positioned(
              left: 6, top: 6,
              child: IconButton(
                onPressed: Get.back,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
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
                    final isBusy = controller.loadingInit.value || controller.loadingPage.value;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header : logo + titre + compteur + bouton Ajouter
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
                                  'Projets',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF203266),
                                  ),
                                ),
                                const Spacer(),

                                // Compteur total
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF203266),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${controller.totalCount.value}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Ajouter
                                if (!narrow)
                                  FilledButton.icon(
                                    icon: const Icon(Icons.add),
                                    onPressed: () => _openForm(context),
                                    label: const Text('Ajouter'),
                                  )
                                else
                                  IconButton.filled(
                                    onPressed: () => _openForm(context),
                                    icon: const Icon(Icons.add),
                                    tooltip: 'Ajouter',
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        const Divider(),

                        // Barre d’outils
                        const SizedBox(height: 8),
                        searchField,
                        const SizedBox(height: 8),
                        _Toolbar(controller: controller),

                        // Liste + pagination progressive
                        Expanded(
                          child: (controller.items.isEmpty && isBusy)
                              ? const Center(child: CircularProgressIndicator())
                              : controller.items.isEmpty
                              ? const Center(
                            child: Text(
                              'Aucun projet trouvé.',
                              style: TextStyle(color: Color(0xFF203266)),
                            ),
                          )
                              : ListView.builder(
                            controller: controller.scrollCtrl,
                            padding: const EdgeInsets.only(bottom: 12),
                            itemCount: controller.items.length +
                                (controller.loadingPage.value ? 1 : 0),
                            itemBuilder: (_, i) {
                              if (i >= controller.items.length) {
                                // loader bas de liste
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              final p = controller.items[i];
                              return _ProjectCard(
                                project: p,
                                onEdit: () => _openForm(context, existing: p),
                                onDelete: () => _confirmDelete(context, p),
                                // Optionnel : action custom (ex. synchroniser)
                                onCustom: null,
                              );
                            },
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

  // --------- Popups ---------

  void _openForm(BuildContext context, {Project? existing}) {
    controller.newForm(p: existing);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ProjectFormSheet(controller: controller, existing: existing),
    );
  }

  void _confirmDelete(BuildContext context, Project p) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer le projet ?'),
        content: Text('Confirmer la suppression de "${p.projectName ?? "(sans nom)"}" (${p.projectCode ?? "-"}) ?'),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Get.back();
              await controller.remove(p);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// Toolbar (Tri + filtres simples)
// ───────────────────────────────────────────────────────────────

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.controller});
  final ProjectsController controller;

  @override
  Widget build(BuildContext context) {
    // Tri minimal : nom ↑ / nom ↓ / code ↑ / code ↓
    return LayoutBuilder(builder: (_, c) {
      final narrow = c.maxWidth < 360;
      final row = Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Comme ta ProductsView : Dropdown tri (ici on utilise juste la recherche côté requête,
          // tu peux ajouter un observable currentSort dans le controller si tu veux persister l’état)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE0E0E0)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: 'name_asc',
                items: const [
                  DropdownMenuItem(value: 'name_asc',  child: Text('Nom ↑')),
                  DropdownMenuItem(value: 'name_desc', child: Text('Nom ↓')),
                  DropdownMenuItem(value: 'code_asc',  child: Text('Code ↑')),
                  DropdownMenuItem(value: 'code_desc', child: Text('Code ↓')),
                ],
                onChanged: (v) async {
                  // Applique l’ordre via la requête (simple : rejoue avec query courante)
                  // Si tu veux un vrai tri persistant, ajoute currentSort dans controller.
                  final q = controller.query.value.trim();
                  controller.items.clear();
                  controller.loadingPage.value = true;
                  try {
                    final orderBy = switch (v) {
                      'name_desc' => 'project_name COLLATE NOCASE DESC',
                      'code_asc'  => 'project_code COLLATE NOCASE ASC',
                      'code_desc' => 'project_code COLLATE NOCASE DESC',
                      _           => 'project_name COLLATE NOCASE ASC',
                    };
                    final page = await controller.dao.getAllWhere(
                      q.isEmpty
                          ? '1=1'
                          : '(project_name LIKE ? OR project_code LIKE ? OR project_token LIKE ?)',
                      q.isEmpty ? [] : ['%$q%', '%$q%', '%$q%'],
                      orderBy: orderBy,
                      limit: controller.pageSize,
                      offset: 0,
                    );
                    controller.items.assignAll(page);
                  } finally {
                    controller.loadingPage.value = false;
                  }
                },
              ),
            ),
          ),
        ],
      );

      if (narrow) return row;
      return Row(children: [Expanded(child: row)]);
    });
  }
}

// ───────────────────────────────────────────────────────────────
// Card Projet (menu ⋯ : modifier / supprimer / (optionnel) action custom)
// ───────────────────────────────────────────────────────────────

class _ProjectCard extends StatelessWidget {
  final Project project;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onCustom;

  const _ProjectCard({
    required this.project,
    required this.onEdit,
    required this.onDelete,
    this.onCustom,
  });

  @override
  Widget build(BuildContext context) {
    final name = project.projectName ?? '(Sans nom)';
    final code = project.projectCode ?? '-';
    final token = project.projectToken ?? '';
    final partner = project.projectPartner?.toString() ?? '-';
    final company = project.company?.toString() ?? '-';

    return Card(
      elevation: 0.6,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Entête
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar carré (icône projet)
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F2F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(Icons.work_outline_rounded, color: Color(0xFF203266), size: 28),
                  ),
                ),
                const SizedBox(width: 12),
                // Infos
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nom (multi-lignes)
                      Text(
                        name,
                        softWrap: true,
                        maxLines: 3,
                        overflow: TextOverflow.visible,
                        style: const TextStyle(
                          fontSize: 15.5,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0C0D34),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Code: $code • Partner: $partner • Company: $company',
                        softWrap: true,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                      ),
                      if (token.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Token: $token',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: Colors.black45),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Menu contextuel
                PopupMenuButton<String>(
                  onSelected: (v) {
                    switch (v) {
                      case 'edit':   onEdit(); break;
                      case 'custom': onCustom?.call(); break;
                      case 'delete': onDelete(); break;
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(leading: Icon(Icons.edit), title: Text('Modifier')),
                    ),
                    if (onCustom != null)
                      const PopupMenuItem(
                        value: 'custom',
                        child: ListTile(leading: Icon(Icons.sync), title: Text('Action spécifique')),
                      ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline, color: Colors.red),
                        title: Text('Supprimer', style: TextStyle(color: Colors.red)),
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
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────────────
// BottomSheet Formulaire Projet (Add/Edit)
// ───────────────────────────────────────────────────────────────

class _ProjectFormSheet extends StatelessWidget {
  const _ProjectFormSheet({required this.controller, this.existing});

  final ProjectsController controller;
  final Project? existing;

  @override
  Widget build(BuildContext context) {
    final isEdit = existing != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: controller.formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barre titre sheet
              Row(
                children: [
                  Text(
                    isEdit ? 'Modifier le projet' : 'Nouveau projet',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  IconButton(onPressed: () => Get.back(), icon: const Icon(Icons.close))
                ],
              ),
              const Divider(),

              // Champs (alignés modèle)
              const SizedBox(height: 8),
              TextFormField(
                controller: controller.nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nom du projet',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: controller.codeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Code',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Code requis' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: controller.partnerCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Partner (id)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: controller.companyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Company (id)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: controller.objectCtrl,
                decoration: const InputDecoration(
                  labelText: 'Objectif',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: controller.descrCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: controller.tokenCtrl,
                decoration: const InputDecoration(
                  labelText: 'Project token',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: controller.serverTokenCtrl,
                decoration: const InputDecoration(
                  labelText: 'Server token',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),
              // Actions
              Row(
                children: [
                  TextButton(onPressed: () => Get.back(), child: const Text('Annuler')),
                  const Spacer(),
                  FilledButton.icon(
                    icon: const Icon(Icons.save),
                    onPressed: () async {
                      await controller.save(existing: existing);
                      if (context.mounted) Get.back();
                    },
                    label: Text(isEdit ? 'Enregistrer' : 'Créer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
