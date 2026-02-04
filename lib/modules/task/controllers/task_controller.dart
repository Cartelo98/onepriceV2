import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/task_dao.dart';
import '../data/task_model.dart';

class TasksController extends GetxController {
  final TaskDao dao = TaskDao();

  // UI state
  final RxBool loadingInit = false.obs;
  final RxBool loadingPage = false.obs;

  // Search & sort
  final RxString query = ''.obs;
  final RxString currentSort = 'name_asc'.obs; // name_asc | name_desc | project_asc | project_desc

  // Filters (optionnels)
  final RxnInt projectFilter = RxnInt(); // si tu veux filtrer par projet

  // Count
  final RxInt totalCount = 0.obs;

  // Pagination
  final int pageSize = 50;
  final RxList<Task> items = <Task>[].obs;
  final ScrollController scrollCtrl = ScrollController();
  int _offset = 0;
  bool _hasMore = true;
  bool get hasMore => _hasMore;

  // Form
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final companyCtrl = TextEditingController();
  final projectCtrl = TextEditingController();
  final tokenCtrl = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    ever(query, (_) => refreshPage());
    ever(currentSort, (_) => refreshPage());

    scrollCtrl.addListener(() {
      if (scrollCtrl.position.pixels >= scrollCtrl.position.maxScrollExtent - 200 &&
          _hasMore && !loadingPage.value) {
        loadMore();
      }
    });

    bootstrap();
  }

  Future<void> bootstrap() async {
    loadingInit.value = true;
    try {
      await _refreshCounts();
      await refreshPage();
    } finally {
      loadingInit.value = false;
    }
  }

  @override
  void onClose() {
    scrollCtrl.dispose();
    nameCtrl.dispose();
    descCtrl.dispose();
    companyCtrl.dispose();
    projectCtrl.dispose();
    tokenCtrl.dispose();
    super.onClose();
  }

  // KPI
  Future<void> _refreshCounts() async {
    totalCount.value = await dao.countAll();
  }

  // Listing
  Future<void> refreshPage() async {
    _offset = 0;
    _hasMore = true;
    items.clear();
    await loadMore();
  }

  Future<void> loadMore() async {
    if (!_hasMore) return;
    loadingPage.value = true;
    try {
      final built = _buildWhereAndArgs();
      final orderBy = _buildOrderBy();

      final page = await dao.getAllWhere(
        built.$1,
        built.$2,
        orderBy: orderBy,
        limit: pageSize,
        offset: _offset,
      );

      items.addAll(page);
      _offset += page.length;
      _hasMore = page.length == pageSize;
    } finally {
      loadingPage.value = false;
    }
  }

  (String where, List<Object?> args) _buildWhereAndArgs() {
    final parts = <String>[];
    final args = <Object?>[];

    final q = query.value.trim();
    if (q.isNotEmpty) {
      parts.add('(${TaskTable.taskName} LIKE ? OR ${TaskTable.taskDescription} LIKE ? OR ${TaskTable.taskToken} LIKE ?)');
      args.addAll(['%$q%', '%$q%', '%$q%']);
    }

    final pf = projectFilter?.value;
    if (pf != null) {
      parts.add('${TaskTable.project} = ?');
      args.add(pf);
    }

    final where = parts.isEmpty ? '1=1' : parts.join(' AND ');
    return (where, args);
  }

  String _buildOrderBy() {
    switch (currentSort.value) {
      case 'name_desc':
        return '${TaskTable.taskName} COLLATE NOCASE DESC';
      case 'project_asc':
        return '${TaskTable.project} ASC, ${TaskTable.taskName} COLLATE NOCASE ASC';
      case 'project_desc':
        return '${TaskTable.project} DESC, ${TaskTable.taskName} COLLATE NOCASE ASC';
      case 'name_asc':
      default:
        return '${TaskTable.taskName} COLLATE NOCASE ASC';
    }
  }

  // Exposés à la vue
  void setQuery(String v) => query.value = v;
  void changeSort(String v) => currentSort.value = v;

  // Actions
  Future<void> remove(Task t) async {
    if (t.id == null) return;
    await dao.deleteById(t.id!);
    items.removeWhere((e) => e.id == t.id);
    await _refreshCounts();
  }

  // Synchronisation (équivalent au fragment Java)
  Future<void> syncTask(Task t) async {
    // Placeholder — branche ton LegacyBackendApi si besoin.
    Get.snackbar('Synchronisation', 'Tâche "${t.taskName}" en cours de synchro…',
        snackPosition: SnackPosition.BOTTOM);
  }

  // Form helpers
  void newForm({Task? existing}) {
    nameCtrl.text = existing?.taskName ?? '';
    descCtrl.text = existing?.taskDescription ?? '';
    companyCtrl.text = existing?.company?.toString() ?? '';
    projectCtrl.text = existing?.project?.toString() ?? '';
    tokenCtrl.text = existing?.taskToken ?? '';
  }

  Future<void> save({Task? existing}) async {
    if (!(formKey.currentState?.validate() ?? false)) return;

    final t = Task(
      id: existing?.id,
      taskName: nameCtrl.text.trim(),
      taskDescription: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      company: int.tryParse(companyCtrl.text.trim()),
      project: int.tryParse(projectCtrl.text.trim()),
      taskToken: tokenCtrl.text.trim().isEmpty ? null : tokenCtrl.text.trim(),
    );

    if (existing?.id == null) {
      await dao.insert(t);
    } else {
      await dao.update(t);
    }

    await _refreshCounts();
    await refreshPage();
  }
}
