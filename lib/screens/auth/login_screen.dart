import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../models/user.dart';
import '../home_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../employee/staff_dashboard_screen.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kAmber = Color(0xFFE8A020);
const _kBg = Color(0xFFF5F7FA);
const _kBorder = Color(0xFFDDE3ED);

class LoginScreen extends StatefulWidget {
  final bool fromReservation;
  const LoginScreen({super.key, this.fromReservation = false});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthService>();
    final err = await auth.login(_emailCtrl.text.trim(), _passCtrl.text.trim());
    if (!mounted) return;
    setState(() => _loading = false);
    if (err == null) {
      final role = auth.currentUser?.role;
      if (widget.fromReservation) {
        Navigator.pop(context);
        return;
      }
      if (role == UserRole.admin)
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
            (_) => false);
      else if (role == UserRole.employee)
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const StaffDashboardScreen()),
            (_) => false);
      else
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
            (_) => false);
    } else {
      setState(() => _error = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(28, 52, 28, 44),
              decoration: const BoxDecoration(
                color: _kNavy,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: Column(children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 20)
                    ],
                  ),
                  child: const Icon(Icons.directions_car_rounded,
                      color: _kNavy, size: 44),
                ),
                const SizedBox(height: 18),
                RichText(
                    text: const TextSpan(
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5),
                  children: [
                    TextSpan(
                        text: 'Waieb ', style: TextStyle(color: Colors.white)),
                    TextSpan(text: 'Car', style: TextStyle(color: _kAmber)),
                  ],
                )),
                const SizedBox(height: 6),
                const Text('Location de véhicules',
                    style: TextStyle(color: Colors.white60, fontSize: 14)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Se connecter',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: _kNavy)),
                    const SizedBox(height: 4),
                    const Text('Entrez vos identifiants pour continuer',
                        style:
                            TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                    const SizedBox(height: 28),

                    _buildField(
                        controller: _emailCtrl,
                        hint: 'Nom d\'utilisateur ou email',
                        icon: Icons.person_outline),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _passCtrl,
                      hint: 'Mot de passe',
                      icon: Icons.lock_outlined,
                      obscure: _obscure,
                      suffix: IconButton(
                        icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: const Color(0xFF94A3B8),
                            size: 20),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),

                    // ✅ FIXED — navigates to ForgotPasswordScreen
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ForgotPasswordScreen())),
                        child: const Text('Mot de passe oublié ?',
                            style: TextStyle(color: _kNavy, fontSize: 13)),
                      ),
                    ),

                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.error_outline,
                              color: Color(0xFFDC2626), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(_error!,
                                  style: const TextStyle(
                                      color: Color(0xFFDC2626), fontSize: 13))),
                        ]),
                      ),
                      const SizedBox(height: 16),
                    ],

                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kNavy,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2.5))
                            : const Text('Se connecter',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                      ),
                    ),

                    const SizedBox(height: 20),
                    Row(children: [
                      const Expanded(child: Divider(color: _kBorder)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('ou',
                            style: TextStyle(
                                color: Colors.grey.shade400, fontSize: 13)),
                      ),
                      const Expanded(child: Divider(color: _kBorder)),
                    ]),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RegisterScreen())),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: _kNavy, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Créer un compte',
                            style: TextStyle(
                                color: _kNavy,
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),

                    const SizedBox(height: 24),
                    Center(
                      child: Text(
                        'En continuant, vous acceptez nos Conditions d\'utilisation',
                        style: TextStyle(
                            color: Colors.grey.shade400, fontSize: 11),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildField(
      {required TextEditingController controller,
      required String hint,
      required IconData icon,
      bool obscure = false,
      Widget? suffix}) {
    return Container(
      decoration: BoxDecoration(
          color: _kBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kBorder)),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(fontSize: 14, color: Color(0xFF1A2535)),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFF64748B), size: 20),
          suffixIcon: suffix,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }
}
