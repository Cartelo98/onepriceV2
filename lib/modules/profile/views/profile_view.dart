import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/profile_controller.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  static const _brandBlue = Color(0xFF203266);
  static const _accent    = Color(0xFFFE9879);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: _brandBlue,
      body: SafeArea(
        child: Stack(
          children: [
            // --- Décor
            Positioned(
              left: -26, top: 51,
              child: Image.asset('assets/images/design-1.png', width: 91.92, height: 91.92),
            ),
            Positioned(
              right: 43, top: -103,
              child: Image.asset('assets/images/design-2.png', width: 268.27, height: 268.27),
            ),
            Positioned(
              right: -19, top: 31,
              child: Image.asset('assets/images/design-3.png', width: 65, height: 65),
            ),

            // --- Logout
            Positioned(
              right: 10, top: 5,
              child: IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                onPressed: controller.logout,
                tooltip: 'Déconnexion',
              ),
            ),
            // --- Back
            Positioned(
              left: 10, top: 5,
              child: IconButton(onPressed: Get.back,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 26, color: Colors.white),
              tooltip: 'Retour',
            ),
            ),

            // --- Carte principale
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: size.width * 0.9,
                height: size.height * 0.78,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(50),
                  child: Obx(() {
                    return Column(
                      children: [
                        // --- Header compact
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Image.asset('assets/images/logo.png',
                                  height: size.height/14, width: size.height/14),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      controller.displayName.value.isEmpty
                                          ? '—'
                                          : controller.displayName.value,
                                      maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 18, fontWeight: FontWeight.w700, color: _brandBlue),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Rôle : ${controller.role.value.isEmpty ? "—" : controller.role.value}',
                                      maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _accent),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      controller.email.value.isEmpty ? '—' : controller.email.value,
                                      maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF0C0D34)),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: controller.refreshFromServer,
                                tooltip: 'Rafraîchir',
                                icon: controller.isRefreshing.value
                                    ? const SizedBox(
                                    width: 20, height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2))
                                    : const Icon(Icons.refresh_rounded, color: _brandBlue),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),

                        // --- Contenu scrollable
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                            physics: const BouncingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ========= Section Infos personnelles =========
                                const _SectionTitle('Informations personnelles'),
                                const SizedBox(height: 8),
                                Form(
                                  key: controller.profileFormKey,
                                  child: Column(
                                    children: [
                                      _LabeledField(
                                        label: 'Nom et prénom',
                                        child: TextFormField(
                                          controller: controller.nameCtrl,
                                          textInputAction: TextInputAction.next,
                                          validator: (v) => controller.validateNonEmpty(v, fieldName: 'Nom'),
                                          decoration: _inputDeco(hint: 'Ex. Jean Dupont'),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      _LabeledField(
                                        label: 'Email',
                                        child: TextFormField(
                                          controller: controller.emailCtrl,
                                          keyboardType: TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          validator: controller.validateEmail,
                                          decoration: _inputDeco(hint: 'exemple@domaine.com'),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      _LabeledField(
                                        label: 'Téléphone (optionnel)',
                                        child: TextFormField(
                                          controller: controller.phoneCtrl,
                                          keyboardType: TextInputType.phone,
                                          textInputAction: TextInputAction.done,
                                          decoration: _inputDeco(hint: '+216 …'),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: controller.saveProfile,
                                          icon: const Icon(Icons.save_rounded),
                                          label: const Text('Enregistrer'),
                                          style: _primaryBtnStyle,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 18),
                                const Divider(),
                                const SizedBox(height: 12),

                                // ========= Section Mot de passe =========
                                const _SectionTitle('Changer mon mot de passe'),
                                const SizedBox(height: 8),
                                Form(
                                  key: controller.passwordFormKey,
                                  child: Column(
                                    children: [
                                      _LabeledField(
                                        label: 'Mot de passe actuel',
                                        child: Obx(() => TextFormField(
                                          controller: controller.currentPwdCtrl,
                                          obscureText: controller.hideCurrent.value,
                                          validator: controller.validatePassword,
                                          decoration: _inputDeco(
                                            hint: '•••••••',
                                            suffix: IconButton(
                                              onPressed: () => controller.hideCurrent.toggle(),
                                              icon: Icon(
                                                controller.hideCurrent.value
                                                    ? Icons.visibility_off_rounded
                                                    : Icons.visibility_rounded,
                                              ),
                                            ),
                                          ),
                                        )),
                                      ),
                                      const SizedBox(height: 10),
                                      _LabeledField(
                                        label: 'Nouveau mot de passe',
                                        child: Obx(() => TextFormField(
                                          controller: controller.newPwdCtrl,
                                          obscureText: controller.hideNew.value,
                                          validator: controller.validatePassword,
                                          decoration: _inputDeco(
                                            hint: 'Min. 6 caractères',
                                            suffix: IconButton(
                                              onPressed: () => controller.hideNew.toggle(),
                                              icon: Icon(
                                                controller.hideNew.value
                                                    ? Icons.visibility_off_rounded
                                                    : Icons.visibility_rounded,
                                              ),
                                            ),
                                          ),
                                        )),
                                      ),
                                      const SizedBox(height: 10),
                                      _LabeledField(
                                        label: 'Confirmer le mot de passe',
                                        child: Obx(() => TextFormField(
                                          controller: controller.confirmPwdCtrl,
                                          obscureText: controller.hideConfirm.value,
                                          validator: controller.validateConfirm,
                                          decoration: _inputDeco(
                                            hint: 'Répétez le nouveau mot de passe',
                                            suffix: IconButton(
                                              onPressed: () => controller.hideConfirm.toggle(),
                                              icon: Icon(
                                                controller.hideConfirm.value
                                                    ? Icons.visibility_off_rounded
                                                    : Icons.visibility_rounded,
                                              ),
                                            ),
                                          ),
                                        )),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: () {
                                                controller.currentPwdCtrl.clear();
                                                controller.newPwdCtrl.clear();
                                                controller.confirmPwdCtrl.clear();
                                              },
                                              icon: const Icon(Icons.restore_rounded),
                                              label: const Text('Réinitialiser'),
                                              style: _outlineBtnStyle,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: controller.changePassword,
                                              icon: const Icon(Icons.lock_reset_rounded),
                                              label: const Text('Mettre à jour'),
                                              style: _primaryBtnStyle,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 16),
                                // ========= Infos techniques (petit texte) =========
                                _InfoChipRow(
                                  device: controller.deviceNum.value.isEmpty ? '—' : controller.deviceNum.value,
                                  login:  controller.login.value.isEmpty ? '—' : controller.login.value,
                                  role:   controller.role.value.isEmpty ? '—' : controller.role.value,
                                ),
                                const SizedBox(height: 8),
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

  // ======= Styles communs =======
  static InputDecoration _inputDeco({String? hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF8F7FB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _brandBlue.withOpacity(.08)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _brandBlue.withOpacity(.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _brandBlue, width: 1),
      ),
      suffixIcon: suffix,
    );
  }

  static final ButtonStyle _primaryBtnStyle = ElevatedButton.styleFrom(
    backgroundColor: _brandBlue,
    foregroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
    padding: const EdgeInsets.symmetric(vertical: 14),
  );

  static final ButtonStyle _outlineBtnStyle = OutlinedButton.styleFrom(
    foregroundColor: _brandBlue,
    side: const BorderSide(color: _brandBlue),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
    padding: const EdgeInsets.symmetric(vertical: 14),
  );
}

// ======= Petits widgets utilitaires (propres et réutilisables) =======
class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.0,
        color: ProfileView._brandBlue,
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF485072),
            )),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _InfoChipRow extends StatelessWidget {
  final String device;
  final String login;
  final String role;
  const _InfoChipRow({required this.device, required this.login, required this.role});

  @override
  Widget build(BuildContext context) {
    Widget chip(String iconLabel, IconData ic, String value) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F7FB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x1A203266)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ic, size: 16, color: ProfileView._brandBlue),
            const SizedBox(width: 6),
            Text(
              '$iconLabel: $value',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF0C0D34)),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 8, runSpacing: 8,
      children: [
        chip('Device', Icons.phone_android_rounded, device),
        chip('Login',  Icons.alternate_email_rounded, login),
        chip('Rôle',   Icons.verified_user_rounded, role),
      ],
    );
  }
}
