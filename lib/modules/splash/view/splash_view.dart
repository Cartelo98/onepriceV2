import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:oneprice/routes/app_routes.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});
  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  late final Animation<double> _jump;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _jump = Tween<double>(begin: 0, end: -18).animate(CurvedAnimation(parent: _ctl, curve: Curves.easeInOut));
    Future.delayed(const Duration(seconds: 2), () => Get.offAllNamed(Routes.login));
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: Center(
        child: AnimatedBuilder(
          animation: _jump,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, _jump.value),
            child: child,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/logo.png', height: size.width * 0.35),
              const SizedBox(height: 12),
              const Text('ONE PRICE', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
