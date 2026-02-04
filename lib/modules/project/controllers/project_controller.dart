import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/project_dao.dart';
import '../data/project_model.dart';

class ProjectsController extends GetxController {
  final dao = ProjectDao();

  // UI
  final RxBool loadingInit = false.obs;
  final RxBool loadingPage = false.obs;
  final RxString query = ''.obs;
  final RxInt totalCount = 0.obs;

  // Pagination
  final items = <Project>[].obs;
  final scrollCtrl = ScrollController();
  final int pageSize = 50;
  int _offset = 0;
  bool _hasMore = true;

  // Form fields (alignés avec le modèle legacy)
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final codeCtrl = TextEditingController();
  final partnerCtrl = TextEditingController();  // int
  final companyCtrl = TextEditingController();  // int
  final objectCtrl = TextEditingController();
  final descrCtrl = TextEditingController();
  final tokenCtrl = TextEditingController();    // project_token
  final serverTokenCtrl = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    ever(query, (_) => refreshList());
    scrollCtrl.addListener(() {
      if (scrollCtrl.position.pixels >=
          scrollCtrl.position.maxScrollExtent - 200 &&
          _hasMore && !loadingPage.value) {
        loadMore();
      }
    });
    init();
  }

  Future<void> init() async {
    loadingInit.value = true;
    await dao.ensureSchema();
    await _refreshCount();
    await refreshList();
    loadingInit.value = false;
  }

  Future<void> _refreshCount() async {
    totalCount.value = await dao.countAll();
  }

  Future<void> refreshList() async {
    items.clear();
    _offset = 0;
    _hasMore = true;
    await loadMore();
  }

  Future<void> loadMore() async {
    if (!_hasMore || loadingPage.value) return;
    loadingPage.value = true;
    try {
      final q = query.value.trim();
      final where = q.isEmpty
          ? '1=1'
          : '(${ProjectTable.projectName} LIKE ? OR ${ProjectTable.projectCode} LIKE ? OR ${ProjectTable.projectToken} LIKE ?)';
      final args = q.isEmpty ? <Object?>[] : ['%$q%', '%$q%', '%$q%'];

      final page = await dao.getAllWhere(
        where,
        args,
        orderBy: '${ProjectTable.projectName} COLLATE NOCASE ASC',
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

  void newForm({Project? p}) {
    nameCtrl.text = p?.projectName ?? '';
    codeCtrl.text = p?.projectCode ?? '';
    partnerCtrl.text = p?.projectPartner?.toString() ?? '';
    companyCtrl.text = p?.company?.toString() ?? '';
    objectCtrl.text = p?.projectObject ?? '';
    descrCtrl.text = p?.projectDescription ?? '';
    tokenCtrl.text = p?.projectToken ?? '';
    serverTokenCtrl.text = p?.serverToken ?? '';
  }

  Future<void> save({Project? existing}) async {
    if (!(formKey.currentState?.validate() ?? false)) return;

    final proj = Project(
      id: existing?.id,
      projectName: nameCtrl.text.trim().isEmpty ? null : nameCtrl.text.trim(),
      projectCode: codeCtrl.text.trim().isEmpty ? null : codeCtrl.text.trim(),
      projectPartner: int.tryParse(partnerCtrl.text.trim()),
      company: int.tryParse(companyCtrl.text.trim()),
      projectObject: objectCtrl.text.trim().isEmpty ? null : objectCtrl.text.trim(),
      projectDescription: descrCtrl.text.trim().isEmpty ? null : descrCtrl.text.trim(),
      projectToken: tokenCtrl.text.trim().isEmpty ? null : tokenCtrl.text.trim(),
      serverToken: serverTokenCtrl.text.trim().isEmpty ? null : serverTokenCtrl.text.trim(),
    );

    if (existing == null) {
      await dao.insert(proj);
    } else {
      await dao.update(proj);
    }
    await _refreshCount();
    await refreshList();
  }

  Future<void> remove(Project p) async {
    if (p.id == null) return;
    await dao.deleteById(p.id!);
    await _refreshCount();
    items.removeWhere((e) => e.id == p.id);
  }
}
