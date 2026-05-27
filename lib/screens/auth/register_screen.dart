import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nomCtrl = TextEditingController();
  final _prenomCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  bool _acceptTerms = false;
  String? _error;
  int _step = 0; // 0 = infos perso, 1 = securite

  bool get _step0Valid =>
      _nomCtrl.text.trim().isNotEmpty &&
      _prenomCtrl.text.trim().isNotEmpty &&
      _emailCtrl.text.trim().isNotEmpty &&
      _telCtrl.text.trim().isNotEmpty;

  bool get _step1Valid =>
      _passCtrl.text.length >= 6 &&
      _passCtrl.text == _confirmPassCtrl.text &&
      _acceptTerms;

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _emailCtrl.dispose();
    _telCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_step1Valid) {
      setState(() => _error = 'Veuillez remplir tous les champs et accepter les conditions.');
      return;
    }
    if (_passCtrl.text != _confirmPassCtrl.text) {
      setState(() => _error = 'Les mots de passe ne correspondent pas.');
      return;
    }
    setState(() { _loading = true; _error = null; });

    final auth = context.read<AuthService>();
    final err = await auth.register(
      nom: _nomCtrl.text.trim(),
      prenom: _prenomCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      telephone: _telCtrl.text.trim(),
      password: _passCtrl.text,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (err != null) {
      setState(() => _error = err);
      return;
    }

    // Succes
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: const Text('Compte cree avec succes ! Bienvenue !'), backgroundColor: Colors.green));
    Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => const HomeScreen()), (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // HEADER
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 24, 24, 32),
              decoration: const BoxDecoration(
                color: Color(0xFF1f4e79),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: Column(
                children: [
                  Row(children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                        child: Icon(Icons.arrow_back, color: Colors.white, size: 20),
                      ),
                    ),
                  ]),
                  SizedBox(height: 16),
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 6))],
                    ),
                    child: Icon(Icons.person_add_outlined, size: 36, color: Color(0xFF1f4e79)),
                  ),
                  SizedBox(height: 12),
                  const Text('Creer un compte', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  const Text('Rejoignez Waieb Car', style: TextStyle(color: Colors.white60, fontSize: 13)),
                  SizedBox(height: 20),

                  // STEPPER
                  Row(children: [
                    _StepDot(step: 0, current: _step, label: 'Infos'),
                    Expanded(child: Container(height: 2, color: _step >= 1 ? Colors.white : Colors.white30)),
                    _StepDot(step: 1, current: _step, label: 'Securite'),
                  ]),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ETAPE 0 - INFOS PERSONNELLES
                  if (_step == 0) ...[
                    const Text('Informations personnelles',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    const Text('Renseignez vos coordonnees', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    SizedBox(height: 24),

                    Row(children: [
                      Expanded(child: _buildField(controller: _nomCtrl, hint: 'Nom', icon: Icons.person_outline)),
                      SizedBox(width: 12),
                      Expanded(child: _buildField(controller: _prenomCtrl, hint: 'Prenom', icon: Icons.person_outline)),
                    ]),
                    SizedBox(height: 14),
                    _buildField(controller: _emailCtrl, hint: 'Adresse e-mail', icon: Icons.email_outlined, type: TextInputType.emailAddress),
                    SizedBox(height: 14),
                    _buildField(controller: _telCtrl, hint: 'Telephone (+216...)', icon: Icons.phone_outlined, type: TextInputType.phone),
                    SizedBox(height: 28),

                    SizedBox(
                      width: double.infinity, height: 52,
                      child: ElevatedButton(
                        onPressed: _step0Valid ? () => setState(() => _step = 1) : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _step0Valid ? const Color(0xFF1f4e79) : Colors.grey.shade300,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 2,
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text('Continuer', style: TextStyle(
                              color: _step0Valid ? Colors.white : Colors.grey,
                              fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, color: _step0Valid ? Colors.white : Colors.grey, size: 18),
                        ]),
                      ),
                    ),
                  ],

                  // ETAPE 1 - SECURITE
                  if (_step == 1) ...[
                    const Text('Securite du compte',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    const Text('Choisissez un mot de passe securise', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    SizedBox(height: 24),

                    // Recap infos
                    Container(
                      padding: EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1f4e79).withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF1f4e79).withValues(alpha: 0.15)),
                      ),
                      child: Row(children: [
                        Container(width: 44, height: 44,
                          decoration: BoxDecoration(color: const Color(0xFF1f4e79), borderRadius: BorderRadius.circular(22)),
                          child: Center(child: Text(
                            '${_prenomCtrl.text.isNotEmpty ? _prenomCtrl.text[0].toUpperCase() : ''}${_nomCtrl.text.isNotEmpty ? _nomCtrl.text[0].toUpperCase() : ''}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))),
                        SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${_prenomCtrl.text} ${_nomCtrl.text}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(_emailCtrl.text, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          Text(_telCtrl.text, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ])),
                        GestureDetector(
                          onTap: () => setState(() => _step = 0),
                          child: Container(padding: EdgeInsets.all(6),
                            decoration: BoxDecoration(color: const Color(0xFF1f4e79).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                            child: Icon(Icons.edit_outlined, color: Color(0xFF1f4e79), size: 16))),
                      ]),
                    ),
                    SizedBox(height: 20),

                    _buildField(
                      controller: _passCtrl, hint: 'Mot de passe (min. 6 caracteres)',
                      icon: Icons.lock_outlined, obscure: _obscure,
                      suffix: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.grey),
                        onPressed: () => setState(() => _obscure = !_obscure)),
                    ),
                    SizedBox(height: 8),

                    // Indicateur force mot de passe
                    if (_passCtrl.text.isNotEmpty) _buildPasswordStrength(_passCtrl.text),
                    SizedBox(height: 14),

                    _buildField(
                      controller: _confirmPassCtrl, hint: 'Confirmer le mot de passe',
                      icon: Icons.lock_outlined, obscure: _obscureConfirm,
                      suffix: IconButton(
                        icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.grey),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm)),
                    ),

                    // Match indicator
                    if (_confirmPassCtrl.text.isNotEmpty) ...[
                      SizedBox(height: 6),
                      Row(children: [
                        Icon(
                          _passCtrl.text == _confirmPassCtrl.text ? Icons.check_circle : Icons.cancel,
                          size: 16,
                          color: _passCtrl.text == _confirmPassCtrl.text ? Colors.green : Colors.red,
                        ),
                        SizedBox(width: 6),
                        Text(
                          _passCtrl.text == _confirmPassCtrl.text ? 'Mots de passe identiques' : 'Mots de passe differents',
                          style: TextStyle(
                            fontSize: 12,
                            color: _passCtrl.text == _confirmPassCtrl.text ? Colors.green : Colors.red,
                          ),
                        ),
                      ]),
                    ],
                    SizedBox(height: 20),

                    // CONDITIONS
                    GestureDetector(
                      onTap: () => setState(() => _acceptTerms = !_acceptTerms),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 22, height: 22,
                          decoration: BoxDecoration(
                            color: _acceptTerms ? const Color(0xFF1f4e79) : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: _acceptTerms ? const Color(0xFF1f4e79) : Colors.grey.shade400, width: 2),
                          ),
                          child: _acceptTerms ? Icon(Icons.check, color: Colors.white, size: 14) : null,
                        ),
                        SizedBox(width: 10),
                        Expanded(child: RichText(text: TextSpan(
                          style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
                          children: [
                            const TextSpan(text: 'J\'accepte les '),
                            TextSpan(text: 'Conditions d\'utilisation', style: TextStyle(color: const Color(0xFF1f4e79), fontWeight: FontWeight.w600, decoration: TextDecoration.underline)),
                            const TextSpan(text: ' et la '),
                            TextSpan(text: 'Politique de confidentialite', style: TextStyle(color: const Color(0xFF1f4e79), fontWeight: FontWeight.w600, decoration: TextDecoration.underline)),
                            const TextSpan(text: ' de Waieb Car'),
                          ],
                        ))),
                      ]),
                    ),

                    // ERREUR
                    if (_error != null) ...[
                      SizedBox(height: 14),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50, borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade200)),
                        child: Row(children: [
                          Icon(Icons.error_outline, color: Colors.red.shade400, size: 18),
                          SizedBox(width: 8),
                          Expanded(child: Text(_error!, style: TextStyle(color: Colors.red.shade700, fontSize: 13))),
                        ]),
                      ),
                    ],
                    SizedBox(height: 24),

                    // BOUTONS
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => setState(() => _step = 0),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF1f4e79)),
                            padding: EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: Icon(Icons.arrow_back, color: Color(0xFF1f4e79), size: 18),
                          label: const Text('Retour', style: TextStyle(color: Color(0xFF1f4e79), fontWeight: FontWeight.bold)),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _loading || !_step1Valid ? null : _register,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _step1Valid ? const Color(0xFF1f4e79) : Colors.grey.shade300,
                            padding: EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 2,
                          ),
                          child: _loading
                              ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Text('Creer mon compte',
                                  style: TextStyle(
                                    color: _step1Valid ? Colors.white : Colors.grey,
                                    fontSize: 15, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ]),
                  ],

                  SizedBox(height: 20),
                  Center(child: Text(
                    'Vous avez deja un compte ? Connectez-vous',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                  )),
                  SizedBox(height: 4),
                  Center(child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text('Se connecter', style: TextStyle(color: Color(0xFF1f4e79), fontWeight: FontWeight.bold, fontSize: 13)),
                  )),
                  SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordStrength(String pass) {
    int strength = 0;
    if (pass.length >= 6) strength++;
    if (pass.length >= 10) strength++;
    if (pass.contains(RegExp(r'[A-Z]'))) strength++;
    if (pass.contains(RegExp(r'[0-9]'))) strength++;
    if (pass.contains(RegExp(r'[!@#$%^&*]'))) strength++;

    final colors = [Colors.red, Colors.orange, Colors.yellow.shade700, Colors.lightGreen, Colors.green];
    final labels = ['Tres faible', 'Faible', 'Moyen', 'Fort', 'Tres fort'];
    final idx = (strength - 1).clamp(0, 4);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: List.generate(5, (i) => Expanded(child: Container(
        height: 4, margin: EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          color: i < strength ? colors[idx] : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(2))))).toList()),
      SizedBox(height: 4),
      Text(labels[idx], style: TextStyle(color: colors[idx], fontSize: 11, fontWeight: FontWeight.w600)),
    ]);
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType type = TextInputType.text,
    bool obscure = false,
    Widget? suffix,
  }) {
    return StatefulBuilder(builder: (ctx, setS) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8FA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: TextField(
          controller: controller,
          keyboardType: type,
          obscureText: obscure,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400),
            prefixIcon: Icon(icon, color: Colors.grey.shade500, size: 20),
            suffixIcon: suffix,
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      );
    });
  }
}

class _StepDot extends StatelessWidget {
  final int step, current;
  final String label;
  const _StepDot({required this.step, required this.current, required this.label});

  @override
  Widget build(BuildContext context) {
    final done = current > step;
    final active = current == step;
    return Column(children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 32, height: 32,
        decoration: BoxDecoration(
          color: done ? Colors.green : active ? Colors.white : Colors.white30,
          shape: BoxShape.circle,
          border: Border.all(color: done ? Colors.green : active ? Colors.white : Colors.white30, width: 2),
        ),
        child: Center(child: done
            ? Icon(Icons.check, color: Colors.white, size: 16)
            : Text('${step + 1}', style: TextStyle(
                color: active ? Color(0xFF1f4e79) : Colors.white60,
                fontWeight: FontWeight.bold, fontSize: 14))),
      ),
      SizedBox(height: 4),
      Text(label, style: TextStyle(
          color: active ? Colors.white : Colors.white60, fontSize: 11, fontWeight: FontWeight.w600)),
    ]);
  }
}

