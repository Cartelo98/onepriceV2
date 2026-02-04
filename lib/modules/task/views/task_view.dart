import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/task_controller.dart';
import '../data/task_model.dart';

class TasksView extends GetView<TasksController> {
  const TasksView({super.key});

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
        hintText: 'Recherche (nom, description, token)…',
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
            // décor optionnel
            Positioned(left: -26, top: 51, child: Image.asset('assets/images/design-1.png', width: 92, height: 92)),
            Positioned(right: 43, top: -103, child: Image.asset('assets/images/design-2.png', width: 268, height: 268)),
            Positioned(right: -19, top: 31, child: Image.asset('assets/images/design-3.png', width: 65, height: 65)),

            // back
            Positioned(
              left: 6, top: 6,
              child: IconButton(
                onPressed: Get.back,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
              ),
            ),

            // carte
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
                        // Header
                        LayoutBuilder(builder: (ctx, c) {
                          final narrow = c.maxWidth < 420;
                          return Row(
                            children: [
                              Image.asset('assets/images/logo.png', height: size.height / 16, width: size.height / 16),
                              const SizedBox(width: 12),
                              const Text(
                                'Tâches',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF203266),
                                ),
                              ),
                              const Spacer(),
                              // Compteur
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF203266),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${controller.totalCount.value}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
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
                        }),
                        const SizedBox(height: 8),
                        const Divider(),

                        // Toolbar
                        const SizedBox(height: 8),
                        searchField,
                        const SizedBox(height: 8),
                        _TaskToolbar(controller: controller),

                        // Liste + pagination progressive
                        Expanded(
                          child: (controller.items.isEmpty && isBusy)
                              ? const Center(child: CircularProgressIndicator())
                              : controller.items.isEmpty
                              ? const Center(
                            child: Text('Aucune tâche trouvée.', style: TextStyle(color: Color(0xFF203266))),
                          )
                              : ListView.builder(
                            controller: controller.scrollCtrl,
                            padding: const EdgeInsets.only(bottom: 12),
                            itemCount: controller.items.length + (controller.loadingPage.value ? 1 : 0),
                            itemBuilder: (_, i) {
                              if (i >= controller.items.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              final t = controller.items[i];
                              return _TaskCard(
                                task: t,
                                onEdit: () => _openForm(context, existing: t),
                                onSync: () => controller.syncTask(t),
                                onDelete: () => _confirmDelete(context, t),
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

  void _openForm(BuildContext context, {Task? existing}) {
    controller.newForm(existing: existing);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _TaskFormSheet(controller: controller, existing: existing),
    );
  }

  void _confirmDelete(BuildContext context, Task t) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer la tâche ?'),
        content: Text('Confirmer la suppression de "${t.taskName}".'),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Get.back();
              await controller.remove(t);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

// Toolbar (tri, filtre projet)
class _TaskToolbar extends StatelessWidget {
  const _TaskToolbar({required this.controller});
  final TasksController controller;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // TRI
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
                  DropdownMenuItem(value: 'name_asc', child: Text('Nom ↑')),
                  DropdownMenuItem(value: 'name_desc', child: Text('Nom ↓')),
                  DropdownMenuItem(value: 'project_asc', child: Text('Projet ↑')),
                  DropdownMenuItem(value: 'project_desc', child: Text('Projet ↓')),
                ],
                onChanged: (v) => controller.changeSort(v ?? 'name_asc'),
              );
            }),
          ),
        ),
      ],
    );
  }
}

// Carte Tâche
class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onEdit,
    required this.onSync,
    required this.onDelete,
  });

  final Task task;
  final VoidCallback onEdit;
  final VoidCallback onSync;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (task.project != null) 'Projet: ${task.project}',
      if ((task.taskToken ?? '').isNotEmpty) 'Token: ${task.taskToken}',
      if ((task.taskDescription ?? '').isNotEmpty) (task.taskDescription!.length > 120
          ? '${task.taskDescription!.substring(0, 120)}…'
          : task.taskDescription!),
    ].join(' • ');

    return Card(
      elevation: 0.6,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // pictogramme
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF203266).withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.task_alt_rounded, color: Color(0xFF203266)),
            ),
            const SizedBox(width: 10),
            // infos
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.taskName,
                    softWrap: true, maxLines: 2, overflow: TextOverflow.visible,
                    style: const TextStyle(
                      fontSize: 15.5, height: 1.2, fontWeight: FontWeight.w700, color: Color(0xFF0C0D34),
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      softWrap: true, maxLines: 3, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // menu ⋯
            PopupMenuButton<String>(
              onSelected: (v) {
                switch (v) {
                  case 'edit':  onEdit();  break;
                  case 'sync':  onSync();  break;
                  case 'delete': onDelete(); break;
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: ListTile(leading: Icon(Icons.edit), title: Text('Modifier')),
                ),
                PopupMenuItem(
                  value: 'sync',
                  child: ListTile(leading: Icon(Icons.sync), title: Text('Synchroniser')),
                ),
                PopupMenuDivider(),
                PopupMenuItem(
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
      ),
    );
  }
}

// BottomSheet formulaire
class _TaskFormSheet extends StatelessWidget {
  const _TaskFormSheet({required this.controller, this.existing});
  final TasksController controller;
  final Task? existing;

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
              Row(
                children: [
                  Text(isEdit ? 'Modifier la tâche' : 'Nouvelle tâche',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  IconButton(onPressed: () => Get.back(), icon: const Icon(Icons.close))
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),

              TextFormField(
                controller: controller.nameCtrl,
                decoration: const InputDecoration(labelText: 'Nom de la tâche', border: OutlineInputBorder()),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
              ),
              const SizedBox(height: 10),

              TextFormField(
                controller: controller.descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: controller.projectCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Projet (id)', border: OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: controller.companyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Société (id)', border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              TextFormField(
                controller: controller.tokenCtrl,
                decoration: const InputDecoration(labelText: 'Token', border: OutlineInputBorder()),
              ),

              const SizedBox(height: 12),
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
