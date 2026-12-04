import 'package:flutter/material.dart';
import '../core/session.dart';
import '../core/theme.dart';
import '../widgets/logo.dart';
import 'home_router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final minWait = Future.delayed(const Duration(milliseconds: 1800));
    await session.load();
    await minWait;
    if (!mounted) return;
    goHome(context);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: gMain),
        child: Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
            child: ScaleTransition(
              scale: Tween(begin: .7, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.elasticOut)),
              child: const Column(mainAxisSize: MainAxisSize.min, children: [
                LogoFull(size: 110, onDark: true, vertical: true),
                SizedBox(height: 40),
                SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
