import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

const _kNavy = Color(0xFF1B3A6B);
const _kBg = Color(0xFFF5F7FA);
const _kBorder = Color(0xFFDDE3ED);

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_emailCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Veuillez saisir votre email');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await http.post(
        Uri.parse(
            'https://web-production-e6e97.up.railway.app/api/auth/forgot-password/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': _emailCtrl.text.trim()}),
      );
      if (res.statusCode == 200 || res.statusCode == 204) {
        setState(() {
          _sent = true;
          _loading = false;
        });
      } else {
        final body = jsonDecode(res.body);
        setState(() {
          _error = body['detail'] ?? 'Erreur. Reessayez.';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Erreur de connexion. Reessayez.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: _kNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Mot de passe oublie'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: _sent ? _buildSuccess() : _buildForm(),
      ),
    );
  }

  Widget _buildSuccess() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
              color: Colors.green.shade50, shape: BoxShape.circle),
          child: const Icon(Icons.mark_email_read_outlined,
              color: Colors.green, size: 40),
        ),
        const SizedBox(height: 24),
        const Text('Email envoye !',
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: _kNavy)),
        const SizedBox(height: 12),
        Text(
          'Un nouveau mot de passe temporaire a ete envoye a ${_emailCtrl.text.trim()}. Verifiez votre boite mail.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kNavy,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Retour a la connexion',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
              color: _kNavy.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.lock_reset, color: _kNavy, size: 32),
        ),
        const SizedBox(height: 24),
        const Text('Reinitialiser le mot de passe',
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: _kNavy)),
        const SizedBox(height: 8),
        const Text(
            'Entrez votre email et nous vous enverrons un mot de passe temporaire.',
            style: TextStyle(color: Color(0xFF64748B), fontSize: 14)),
        const SizedBox(height: 32),
        Container(
          decoration: BoxDecoration(
              color: _kBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kBorder)),
          child: TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(fontSize: 14, color: Color(0xFF1A2535)),
            decoration: const InputDecoration(
              hintText: 'Votre adresse email',
              hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
              prefixIcon: Icon(Icons.email_outlined,
                  color: Color(0xFF64748B), size: 20),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _loading ? null : _submit,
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
                : const Text('Envoyer le mot de passe',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Retour a la connexion',
                style: TextStyle(color: _kNavy, fontSize: 13)),
          ),
        ),
      ],
    );
  }
}
