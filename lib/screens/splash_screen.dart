import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../models/user.dart';
import 'home_screen.dart';
import 'auth/login_screen.dart';
import 'admin/admin_dashboard_screen.dart';
import 'employee/staff_dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoCtrl;
  late AnimationController _textCtrl;
  late AnimationController _loadCtrl;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<Offset> _textSlide;
  late Animation<double> _textOpacity;
  late Animation<double> _loadOpacity;

  @override
  void initState() {
    super.initState();
    _logoCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _textCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _loadCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));

    _logoScale = Tween<double>(begin: 0.3, end: 1.0).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.5)));
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic));
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(_textCtrl);
    _loadOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(_loadCtrl);

    _logoCtrl.forward();
    Future.delayed(const Duration(milliseconds: 600), () => _textCtrl.forward());
    Future.delayed(const Duration(milliseconds: 1100), () => _loadCtrl.forward());
    Future.delayed(const Duration(milliseconds: 2500), _navigate);
  }

  void _navigate() {
    if (!mounted) return;
    final auth = context.read<AuthService>();
    Widget dest;
    if (!auth.isLoggedIn) {
      dest = const LoginScreen();
    } else {
      switch (auth.currentUser?.role) {
        case UserRole.admin: dest = const AdminDashboardScreen(); break;
        case UserRole.employee: dest = const StaffDashboardScreen(); break;
        default: dest = const HomeScreen();
      }
    }
    Navigator.pushReplacement(context,
      PageRouteBuilder(pageBuilder: (_, a, __) => dest,
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 600)));
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _loadCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1B3C53), Color(0xFF0D2233), Color(0xFF1B3C53)],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            stops: [0.0, 0.5, 1.0])),
        child: Stack(children: [
          // Cercles décoratifs
          Positioned(top: -80, right: -60,
            child: Container(width: 220, height: 220,
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.04)))),
          Positioned(bottom: -100, left: -80,
            child: Container(width: 300, height: 300,
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.03)))),
          Positioned(top: 200, left: -40,
            child: Container(width: 120, height: 120,
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.03)))),
          // Contenu principal
          Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            // LOGO
            ScaleTransition(scale: _logoScale,
              child: FadeTransition(opacity: _logoOpacity,
                child: Container(
                  width: 110, height: 110,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1.5),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 30, spreadRadius: 5)]),
                  child: const Icon(Icons.directions_car_rounded, color: Colors.white, size: 60)))),
            const SizedBox(height: 28),
            // TEXTE
            SlideTransition(position: _textSlide,
              child: FadeTransition(opacity: _textOpacity,
                child: Column(children: [
                  const Text('WAIEB CAR',
                    style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: 6)),
                  const SizedBox(height: 8),
                  Text('Location de vehicules premium',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 14, letterSpacing: 1.5)),
                ]))),
            const SizedBox(height: 60),
            // LOADER
            FadeTransition(opacity: _loadOpacity,
              child: Column(children: [
                SizedBox(width: 140,
                  child: LinearProgressIndicator(
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 16),
                Text('Chargement...', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12, letterSpacing: 1)),
              ])),
          ])),
          // Version
          Positioned(bottom: 32, left: 0, right: 0,
            child: FadeTransition(opacity: _loadOpacity,
              child: Text('v1.0.0 — Sfax, Tunisie',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 11)))),
        ])));
  }
}
