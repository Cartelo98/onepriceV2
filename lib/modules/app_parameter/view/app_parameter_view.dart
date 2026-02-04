import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../routes/app_routes.dart';
import '../controllers/app_parameter_controller.dart';

class AppParameterView extends GetView<AppParameterController> {
  const AppParameterView({super.key});

  @override
  Widget build(BuildContext context) {
    final size   = MediaQuery.of(context).size;
    final insets = MediaQuery.of(context).viewInsets;

    return Scaffold(
      backgroundColor: const Color(0xFF203266),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(
          children: [
            // Décor (comme Login)
            Positioned(left: -26, top: 51, child: Image.asset('assets/images/design-1.png', width: 91.92, height: 91.92)),
            Positioned(right: 43, top: -103, child: Image.asset('assets/images/design-2.png', width: 268.27, height: 268.27)),
            Positioned(right: -19, top: 31, child: Image.asset('assets/images/design-3.png', width: 65, height: 65)),

            // Scroll principal (garantit visibilité sur petits écrans/clavier ouvert)
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 16, 16, insets.bottom + 24),
                child: Column(
                  children: [
                    // Barre supérieure : Back + Logo
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Get.back(),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                          tooltip: 'Retour',
                        ),
                        const Spacer(),
                        Image.asset('assets/images/logo.png', height: 44),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Titre
                    const Text.rich(
                      TextSpan(children: [
                        TextSpan(text: 'APP ', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
                        TextSpan(text: 'PARAMÈTRES', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFFE9879))),
                      ]),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20, letterSpacing: 2),
                    ),
                    const SizedBox(height: 16),

                    // Carte blanche contenant le formulaire
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        // largeur calée comme Login
                        maxWidth: size.width * 0.94,
                        // hauteur minimale suffisante mais laisse respirer l'en-tête
                        minHeight: size.height * 0.62,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(50),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4C2E84).withOpacity(0.15),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            )
                          ],
                        ),
                        child: Form(
                          key: controller.formKey,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _label('Domaine serveur'),
                                _textField(
                                  controller.baseCtrl,
                                  hint: 'http://work.one-price.net',
                                  icon: Icons.public,
                                  validator: (v) {
                                    final val = (v ?? '').trim();
                                    if (val.isEmpty) return 'Domaine requis';
                                    if (!val.startsWith('http://') && !val.startsWith('https://')) {
                                      return 'Commence par http:// ou https://';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),

                                _label('Port'),
                                _textField(
                                  controller.portCtrl,
                                  hint: '8077 (0 si aucun)',
                                  icon: Icons.dns,
                                  keyboardType: TextInputType.number,
                                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Port requis' : null,
                                ),
                                const SizedBox(height: 12),

                                _label('ID Société (id_company)'),
                                _textField(
                                  controller.companyCtrl,
                                  hint: '1',
                                  icon: Icons.apartment,
                                  keyboardType: TextInputType.number,
                                  validator: (v) => (v == null || v.trim().isEmpty) ? 'ID société requis' : null,
                                ),
                                const SizedBox(height: 12),

                                _label('Clé Authorization (legacy)'),
                                _textField(
                                  controller.tokenCtrl,
                                  hint: 'p@1ap6bd…',
                                  icon: Icons.vpn_key,
                                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Token requis' : null,
                                ),
                                const SizedBox(height: 14),

                                _label('Périodicité'),
                                _periodicPicker(),
                                const SizedBox(height: 14),

                                _label('Activer localisation GPS ?'),
                                Obx(() => Switch(
                                  value: controller.enableGps.value,
                                  onChanged: (v) => controller.enableGps.value = v,
                                )),
                                const SizedBox(height: 18),

                                // Bouton Enregistrer (style Login)
                                SizedBox(
                                  height: 50,
                                  child: InkWell(
                                    onTap: () async {
                                      FocusScope.of(context).unfocus();
                                      final ok = controller.formKey.currentState?.validate() ?? false;
                                      if (!ok) return;
                                      await controller.saveNewParameter();
                                      Get.snackbar('OK', 'Paramètres enregistrés. Redémarrage…');
                                      Future.delayed(const Duration(milliseconds: 400), () {
                                        Get.offAllNamed(Routes.splash);
                                      });
                                    },
                                    child: Container(
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(50),
                                        color: const Color(0xFF203266),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF4C2E84).withOpacity(0.2),
                                            offset: const Offset(0, 15),
                                            blurRadius: 60,
                                          ),
                                        ],
                                      ),
                                      child: const Text(
                                        'Enregistrer',
                                        style: TextStyle(
                                            fontSize: 16, color: Colors.white, fontWeight: FontWeight.w600, height: 1.5),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    const Text.rich(
                      TextSpan(
                        style: TextStyle(fontSize: 12.0, color: Colors.white),
                        children: [
                          TextSpan(text: 'Version 2.0 ', style: TextStyle(fontWeight: FontWeight.w500)),
                          TextSpan(text: '© 2025 Cartelo OnePrice', style: TextStyle(color: Color(0xFFFE9879), fontWeight: FontWeight.w500)),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Widgets helpers ----------

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(left: 6, bottom: 6),
    child: Text(t, style: const TextStyle(color: Color(0xFF203266), fontWeight: FontWeight.w600)),
  );

  Widget _textField(
      TextEditingController ctrl, {
        required String hint,
        IconData? icon,
        TextInputType? keyboardType,
        String? Function(String?)? validator,
      }) {
    return TextFormField(
      controller: ctrl,
      validator: validator,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 16.0, color: const Color(0xFF151624).withOpacity(0.5)),
        filled: true,
        fillColor: const Color.fromRGBO(248, 247, 251, 1),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        prefixIcon: icon == null ? null : Icon(icon, size: 18),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(40),
          borderSide: const BorderSide(color: Colors.transparent),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(40),
          borderSide: const BorderSide(color: Color(0xff203266)),
        ),
      ),
    );
  }

  Widget _periodicPicker() {
    const items = ['journalier', 'hebdo', 'mensuel', 'trimestre', 'annuel', 'autre'];
    return Obx(() {
      final isOther = controller.periodicMode.value == 'autre';
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color.fromRGBO(248, 247, 251, 1),
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: Colors.transparent),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: controller.periodicMode.value,
                  isExpanded: true,
                  items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => controller.periodicMode.value = v ?? 'journalier',
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Champ "nb jours" visible seulement si "autre"
          if (isOther)
            SizedBox(
              width: 110,
              child: TextFormField(
                controller: controller.otherDaysCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'nb jours',
                  filled: true,
                  fillColor: const Color.fromRGBO(248, 247, 251, 1),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(40),
                    borderSide: const BorderSide(color: Colors.transparent),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(40),
                    borderSide: const BorderSide(color: Color(0xff203266)),
                  ),
                ),
                validator: (v) {
                  if (!isOther) return null;
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null || n <= 0) return 'Valeur invalide';
                  return null;
                },
              ),
            ),
        ],
      );
    });
  }
}
