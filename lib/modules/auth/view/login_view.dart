import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../routes/app_routes.dart';
import '../controllers/login_controller.dart';

class LoginView extends GetView<LoginController> {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFF203266),
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: SizedBox(
          height: size.height,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Positioned(
                left: -26,
                top: 51.0,
                child: Image.asset('assets/images/design-1.png', width: 91.92, height: 91.92),
              ),
              Positioned(
                right: 43.0,
                top: -103,
                child: Image.asset('assets/images/design-2.png', width: 268.27, height: 268.27),
              ),
              Positioned(
                right: -19,
                top: 31.0,
                child: Image.asset('assets/images/design-3.png', width: 65.0, height: 65.0),
              ),
              Positioned(
                right: 10,
                top: 5.0,
                child: IconButton(
                  onPressed: () {
                    Get.toNamed(Routes.appParameter);
                  },
                  icon: const Icon(Icons.settings, size: 30, color: Colors.white),
                ),
              ),
              Positioned(
                bottom: 20.0,
                child: Column(
                  children: <Widget>[
                    buildCard(size, context),
                    buildFooter(size),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------- UI helpers  (inchangés sauf le bouton settings) -------
  bool _isFormValidNow() {
    final u = controller.userCtrl.text.trim();
    final p = controller.passCtrl.text.trim();
    if (u.isEmpty) return false;
    if (u.contains('@')) {
      final email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
      if (!email.hasMatch(u)) return false;
    }
    if (p.length < 3) return false;
    return true;
  }

  void submit(BuildContext context) {
    controller.username.value = controller.userCtrl.text.trim();
    controller.password.value = controller.passCtrl.text;
    final ok = controller.formKey.currentState?.validate() ?? false;
    if (!ok) return;
    FocusScope.of(context).unfocus();
    controller.login();
  }

  Widget buildCard(Size size, BuildContext context) {
    return Container(
      alignment: Alignment.center,
      width: size.width * 0.9,
      height: size.height * 0.7,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(50.0),
        color: Colors.white,
      ),
      child: Form(
        key: controller.formKey,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            logo(size.height / 8, size.height / 8),
            SizedBox(height: size.height * 0.03),
            richText(24),
            SizedBox(height: size.height * 0.05),
            emailTextField(size, context),
            SizedBox(height: size.height * 0.02),
            passwordTextField(size, context),
            SizedBox(height: size.height * 0.03),
            buildRememberForgetSection(),
            SizedBox(height: size.height * 0.04),
            signInButton(size, context),
          ],
        ),
      ),
    );
  }

  Widget buildFooter(Size size) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        SizedBox(height: size.height * 0.04),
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
    );
  }

  Widget logo(double h, double w) => Image.asset('assets/images/logo.png', height: h, width: w);

  Widget richText(double fontSize) {
    return Text.rich(
      TextSpan(
        style: TextStyle(fontSize: fontSize, color: const Color(0xFF203266), letterSpacing: 2),
        children: const [
          TextSpan(text: 'LOGIN', style: TextStyle(fontWeight: FontWeight.w800)),
          TextSpan(text: 'PAGE', style: TextStyle(color: Color(0xFFFE9879), fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget emailTextField(Size size, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: SizedBox(
        height: size.height / 12,
        child: TextFormField(
          controller: controller.userCtrl,
          onChanged: (val) => controller.username.value = val,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          onTapOutside: (_) => FocusScope.of(context).unfocus(),
          validator: (v) {
            final val = (v ?? '').trim();
            if (val.isEmpty) return 'Identifiant requis';
            if (val.contains('@')) {
              final email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
              if (!email.hasMatch(val)) return 'Email invalide';
            }
            return null;
          },
          style: const TextStyle(fontSize: 18.0, color: Color(0xFF151624)),
          maxLines: 1,
          cursorColor: const Color(0xFF151624),
          decoration: InputDecoration(
            hintText: 'Enter your email',
            hintStyle: TextStyle(fontSize: 16.0, color: const Color(0xFF151624).withOpacity(0.5)),
            filled: true,
            fillColor: controller.userCtrl.text.isEmpty ? const Color.fromRGBO(248, 247, 251, 1) : Colors.transparent,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(40),
              borderSide: BorderSide(color: controller.userCtrl.text.isEmpty ? Colors.transparent : const Color(0xff203266)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(40),
              borderSide: const BorderSide(color: Color(0xff203266)),
            ),
            prefixIcon: Icon(
              Icons.mail_outline_rounded,
              color: controller.userCtrl.text.isEmpty ? const Color(0xFF151624).withOpacity(0.5) : const Color(0xff203266),
              size: 16,
            ),
          ),
        ),
      ),
    );
  }

  Widget passwordTextField(Size size, BuildContext context) {
    return Obx(() {
      final obscure = controller.obscure.value;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: SizedBox(
          height: size.height / 12,
          child: TextFormField(
            controller: controller.passCtrl,
            onChanged: (val) => controller.password.value = val,
            obscureText: obscure,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => submit(context),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            validator: (v) {
              final val = (v ?? '').trim();
              if (val.isEmpty) return 'Mot de passe requis';
              if (val.length < 3) return 'Au moins 3 caractères';
              return null;
            },
            style: const TextStyle(fontSize: 16.0, color: Color(0xFF151624)),
            cursorColor: const Color(0xFF151624),
            keyboardType: TextInputType.visiblePassword,
            decoration: InputDecoration(
              hintText: 'Enter your password',
              hintStyle: TextStyle(fontSize: 16.0, color: const Color(0xFF151624).withOpacity(0.5)),
              filled: true,
              fillColor: controller.passCtrl.text.isEmpty ? const Color.fromRGBO(248, 247, 251, 1) : Colors.transparent,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(40),
                borderSide: BorderSide(color: controller.passCtrl.text.isEmpty ? Colors.transparent : const Color(0xff203266)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(40),
                borderSide: const BorderSide(color: Color(0xff203266)),
              ),
              prefixIcon: Icon(
                Icons.lock_outline_rounded,
                color: controller.passCtrl.text.isEmpty ? const Color(0xFF151624).withOpacity(0.5) : const Color(0xff203266),
                size: 16,
              ),
              suffix: InkWell(
                onTap: () => controller.obscure.value = !controller.obscure.value,
                child: Icon(
                  controller.obscure.value ? Icons.visibility : Icons.visibility_off,
                  color: controller.passCtrl.text.isEmpty ? Colors.white : const Color(0xff203266),
                  size: 18,
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget signInButton(Size size, BuildContext context) {
    return Obx(() {
      final isBusy = controller.isLoading.value;
      final formOk = _isFormValidNow();
      return Container(
        width: double.infinity,
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: InkWell(
          onTap: () {
            if (!isBusy && formOk) submit(context);
          },
          child: Container(
            alignment: Alignment.center,
            height: size.height / 13,
            width: size.width * 0.7,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(50.0),
              color: const Color(0xFF203266),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4C2E84).withOpacity(0.2),
                  offset: const Offset(0, 15.0),
                  blurRadius: 60.0,
                ),
              ],
            ),
            child: isBusy
                ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
            )
                : const Text(
              'Se connecter',
              style: TextStyle(fontSize: 16.0, color: Colors.white, fontWeight: FontWeight.w600, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    });
  }

  Widget buildRememberForgetSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        children: [
          Obx(() => Row(
            children: [
              Checkbox(
                value: controller.rememberMe.value,
                activeColor: const Color(0xFF203266),
                onChanged: (v) => controller.rememberMe.value = v ?? false,
              ),
              const Text('Se souvenir de moi'),
            ],
          )),
          const Spacer(),
          InkWell(
            onTap: () {
              controller.openForgotPassword();
            },
            child: const Text(
              'Forgot Password ?',
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
                color: Color(0xFF203266),
                decoration: TextDecoration.underline,
              ),
            ),
          ),

        ],
      ),
    );
  }
}