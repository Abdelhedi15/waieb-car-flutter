import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../services/auth_service.dart';
import '../../config/api_config.dart';

const kPrimary = Color(0xFF1B3A6B);
const kSecondary = Color(0xFF456882);
const kLight = Color(0xFFE3E3ED);
const kBg = Color(0xFFF5F7FA);
const kGreen = Color(0xFF16A34A);
const kRed = Color(0xFFDC2626);

class UsersManagementScreen extends StatefulWidget {
  const UsersManagementScreen({super.key});
  @override
  State<UsersManagementScreen> createState() => _UsersManagementScreenState();
}

class _UsersManagementScreenState extends State<UsersManagementScreen> {
  final _searchCtrl = TextEditingController();
  String _filterRole = 'tous';
  List<dynamic> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await http.get(Uri.parse(ApiConfig.users),
          headers: AuthService.authHeaders);
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _users = jsonDecode(utf8.decode(res.bodyBytes));
          _loading = false;
        });
      } else {
        if (mounted) setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<dynamic> get _filtered => _users.where((u) {
        final q = _searchCtrl.text.toLowerCase();
        final ms = '${u['prenom'] ?? ''} ${u['nom'] ?? ''} ${u['email'] ?? ''}'
            .toLowerCase()
            .contains(q);
        final mf = _filterRole == 'tous' || u['role'] == _filterRole;
        return ms && mf;
      }).toList();

  int get _admins => _users.where((u) => u['role'] == 'admin').length;
  int get _employes => _users.where((u) => u['role'] == 'employee').length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Column(children: [
        // ── HEADER
        Container(
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    colors: [kPrimary, kSecondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight)),
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 12, 16, 16),
            child: Column(children: [
              Row(children: [
                Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.people_alt_outlined,
                        color: Colors.white, size: 22)),
                const SizedBox(width: 12),
                const Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Gestion des Utilisateurs',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      Text('Administrateurs et employés',
                          style:
                              TextStyle(color: Colors.white60, fontSize: 11)),
                    ])),
                IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white70),
                    onPressed: _load),
                ElevatedButton.icon(
                    onPressed: () => _showAddEmployeeSheet(),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: kPrimary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 0),
                    icon: const Icon(Icons.person_add_outlined, size: 16),
                    label: const Text('Ajouter',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold))),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                _statCard('Total', '${_users.length}', Icons.people_outline,
                    Colors.white),
                const SizedBox(width: 8),
                _statCard('Admins', '$_admins',
                    Icons.admin_panel_settings_outlined, Colors.amber.shade200),
                const SizedBox(width: 8),
                _statCard('Employés', '$_employes', Icons.badge_outlined,
                    Colors.lightBlue.shade200),
              ]),
            ])),

        // ── SEARCH + FILTRES
        Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              Container(
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                            color: kPrimary.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 2))
                      ]),
                  child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                          hintText: 'Rechercher par nom, email...',
                          hintStyle:
                              TextStyle(color: Colors.grey, fontSize: 13),
                          prefixIcon:
                              Icon(Icons.search, color: kSecondary, size: 20),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 14)))),
              const SizedBox(height: 12),
              SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _filterChip('tous', 'Tous'),
                    const SizedBox(width: 8),
                    _filterChip('admin', 'Admins'),
                    const SizedBox(width: 8),
                    _filterChip('employee', 'Employés'),
                  ])),
            ])),

        // ── LISTE
        Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: kPrimary))
                : _filtered.isEmpty
                    ? Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.people_outline,
                            size: 60, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        const Text('Aucun utilisateur trouvé',
                            style: TextStyle(color: Colors.grey))
                      ]))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            itemCount: _filtered.length,
                            itemBuilder: (_, i) =>
                                _buildUserCard(_filtered[i])))),
      ]),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> u) {
    final isAdmin = u['role'] == 'admin';
    final isEmployee = u['role'] == 'employee';
    Color roleColor = isAdmin ? Colors.purple.shade600 : kSecondary;
    Color roleBg = isAdmin ? Colors.purple.shade50 : const Color(0xFFEDF4F8);
    String roleLabel = isAdmin ? 'Administrateur' : 'Employé';
    IconData roleIcon = isAdmin ? Icons.admin_panel_settings : Icons.badge;

    final prenom = u['prenom'] ?? '';
    final nom = u['nom'] ?? '';
    final full = '$prenom $nom'.trim();
    final initial = full.isNotEmpty ? full[0].toUpperCase() : '?';

    return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: kPrimary.withValues(alpha: 0.07),
                  blurRadius: 12,
                  offset: const Offset(0, 3))
            ],
            border: Border.all(color: kLight.withValues(alpha: 0.8))),
        child: Column(children: [
          // Header carte
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                  color: roleBg,
                  borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16))),
              child: Row(children: [
                Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [kPrimary, kSecondary]),
                        borderRadius: BorderRadius.circular(14)),
                    child: Center(
                        child: Text(initial,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18)))),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(full.isNotEmpty ? full : 'Utilisateur #${u['id']}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: kPrimary)),
                      const SizedBox(height: 3),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: roleColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(roleIcon, size: 12, color: roleColor),
                            const SizedBox(width: 4),
                            Text(roleLabel,
                                style: TextStyle(
                                    color: roleColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ])),
                    ])),
              ])),

          // Corps carte
          Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                if ((u['email'] ?? '').isNotEmpty)
                  _infoRow(Icons.email_outlined, u['email']),
                if ((u['telephone'] ?? '').isNotEmpty)
                  _infoRow(Icons.phone_outlined, u['telephone']),
                _infoRow(Icons.tag, 'ID: ${u['id']}'),
              ])),

          // Actions
          if (!isAdmin)
            Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                    color: kBg,
                    borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16)),
                    border: Border(
                        top: BorderSide(color: kLight.withValues(alpha: 0.8)))),
                child: Row(children: [
                  _actionBtn('Supprimer', kRed, Icons.delete_outlined,
                      () => _confirmerSuppression(u)),
                ])),
        ]));
  }

  Widget _infoRow(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(children: [
        Icon(icon, size: 13, color: kSecondary),
        const SizedBox(width: 6),
        Expanded(
            child: Text(text,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis)),
      ]));

  Widget _actionBtn(String l, Color c, IconData i, VoidCallback f) =>
      GestureDetector(
          onTap: f,
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: c.withValues(alpha: 0.2))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(i, color: c, size: 14),
                const SizedBox(width: 5),
                Text(l,
                    style: TextStyle(
                        color: c, fontSize: 11, fontWeight: FontWeight.w600)),
              ])));

  Widget _statCard(String l, String v, IconData i, Color c) => Expanded(
      child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            Icon(i, color: c, size: 18),
            const SizedBox(height: 3),
            Text(v,
                style: TextStyle(
                    color: c, fontSize: 18, fontWeight: FontWeight.bold)),
            Text(l,
                style: const TextStyle(color: Colors.white60, fontSize: 9),
                textAlign: TextAlign.center),
          ])));

  Widget _filterChip(String val, String label) {
    final sel = _filterRole == val;
    return GestureDetector(
        onTap: () => setState(() => _filterRole = val),
        child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: sel ? kPrimary : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: sel ? kPrimary : kLight),
                boxShadow: sel
                    ? [
                        BoxShadow(
                            color: kPrimary.withValues(alpha: 0.2),
                            blurRadius: 6)
                      ]
                    : []),
            child: Text(label,
                style: TextStyle(
                    color: sel ? Colors.white : Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w600))));
  }

  // ══════════════════════════════════════════
  // AJOUTER EMPLOYÉ — Bottom Sheet
  // ══════════════════════════════════════════
  void _showAddEmployeeSheet() {
    final prenomCtrl = TextEditingController();
    final nomCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    bool loading = false;
    String? error;

    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => StatefulBuilder(
            builder: (ctx, setS) => Container(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.of(ctx).viewInsets.bottom),
                decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20))),
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Handle
                          Center(
                              child: Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                      color: Colors.grey.shade300,
                                      borderRadius: BorderRadius.circular(2)))),
                          const SizedBox(height: 16),
                          // Title
                          Row(children: [
                            Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                    color: kPrimary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(10)),
                                child: const Icon(Icons.person_add,
                                    color: kPrimary, size: 20)),
                            const SizedBox(width: 12),
                            const Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text('Ajouter un employé',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 17,
                                          color: kPrimary)),
                                  Text(
                                      'Mot de passe généré et envoyé par email automatiquement',
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 11)),
                                ])),
                            IconButton(
                                onPressed: () => Navigator.pop(ctx),
                                icon: const Icon(Icons.close,
                                    color: Colors.grey)),
                          ]),
                          const SizedBox(height: 16),

                          // Info email auto
                          Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                  color: const Color(0xFFEFF4FB),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFBFDBFE))),
                              child: const Row(children: [
                                Icon(Icons.mark_email_read_outlined,
                                    color: kPrimary, size: 18),
                                SizedBox(width: 8),
                                Expanded(
                                    child: Text(
                                        'Un mot de passe sécurisé sera généré automatiquement côté serveur et envoyé par email Mailjet. Vous ne verrez jamais ce mot de passe.',
                                        style: TextStyle(
                                            color: kPrimary, fontSize: 12))),
                              ])),
                          const SizedBox(height: 16),

                          // Erreur
                          if (error != null)
                            Container(
                                padding: const EdgeInsets.all(10),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                        Border.all(color: Colors.red.shade200)),
                                child: Row(children: [
                                  const Icon(Icons.error_outline,
                                      color: kRed, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(error!,
                                          style: const TextStyle(
                                              color: kRed, fontSize: 12))),
                                ])),

                          // Champs
                          Row(children: [
                            Expanded(
                                child: _dialogField(prenomCtrl, 'Prénom *',
                                    Icons.person_outline)),
                            const SizedBox(width: 10),
                            Expanded(
                                child: _dialogField(
                                    nomCtrl, 'Nom *', Icons.person_outline)),
                          ]),
                          const SizedBox(height: 12),
                          _dialogField(
                              emailCtrl, 'Email *', Icons.email_outlined,
                              type: TextInputType.emailAddress),
                          const SizedBox(height: 12),
                          _dialogField(
                              telCtrl, 'Téléphone', Icons.phone_outlined,
                              type: TextInputType.phone),
                          const SizedBox(height: 24),

                          // Bouton créer
                          SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                  icon: loading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2))
                                      : const Icon(Icons.send,
                                          color: Colors.white, size: 18),
                                  label: Text(
                                      loading
                                          ? 'Création...'
                                          : 'Créer et envoyer email',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14)),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: kPrimary,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10))),
                                  onPressed: loading
                                      ? null
                                      : () async {
                                          if (prenomCtrl.text.trim().isEmpty ||
                                              nomCtrl.text.trim().isEmpty) {
                                            setS(() => error =
                                                'Prénom et nom sont requis');
                                            return;
                                          }
                                          if (emailCtrl.text.trim().isEmpty ||
                                              !emailCtrl.text.contains('@')) {
                                            setS(
                                                () => error = 'Email invalide');
                                            return;
                                          }
                                          setS(() {
                                            loading = true;
                                            error = null;
                                          });
                                          try {
                                            final res = await http.post(
                                                Uri.parse(ApiConfig.users),
                                                headers:
                                                    AuthService.authHeaders,
                                                body: jsonEncode({
                                                  'username':
                                                      emailCtrl.text.trim(),
                                                  'email':
                                                      emailCtrl.text.trim(),
                                                  'prenom':
                                                      prenomCtrl.text.trim(),
                                                  'nom': nomCtrl.text.trim(),
                                                  'telephone':
                                                      telCtrl.text.trim(),
                                                  'role': 'employee',
                                                }));
                                            if (res.statusCode == 201) {
                                              Navigator.pop(ctx);
                                              await _load();
                                              if (mounted)
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(SnackBar(
                                                        content: Row(children: [
                                                          const Icon(
                                                              Icons
                                                                  .check_circle,
                                                              color:
                                                                  Colors.white,
                                                              size: 18),
                                                          const SizedBox(
                                                              width: 8),
                                                          Expanded(
                                                              child: Text(
                                                                  '✅ Employé créé — email envoyé à ${emailCtrl.text.trim()}',
                                                                  style: const TextStyle(
                                                                      color: Colors
                                                                          .white))),
                                                        ]),
                                                        backgroundColor: kGreen,
                                                        duration:
                                                            const Duration(
                                                                seconds: 4)));
                                            } else {
                                              final body = jsonDecode(res.body);
                                              setS(() {
                                                loading = false;
                                                error = body['detail'] ??
                                                    'Erreur (${res.statusCode})';
                                              });
                                            }
                                          } catch (e) {
                                            setS(() {
                                              loading = false;
                                              error = 'Erreur réseau: $e';
                                            });
                                          }
                                        })),
                          const SizedBox(height: 10),
                        ])))));
  }

  // ══════════════════════════════════════════
  // SUPPRIMER EMPLOYÉ
  // ══════════════════════════════════════════
  void _confirmerSuppression(Map<String, dynamic> u) {
    final nom = '${u['prenom'] ?? ''} ${u['nom'] ?? ''}'.trim();
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: const Row(children: [
                  Icon(Icons.delete_outline, color: kRed),
                  SizedBox(width: 8),
                  Text('Supprimer', style: TextStyle(color: kRed)),
                ]),
                content: Text('Êtes-vous sûr de vouloir supprimer $nom ?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Annuler')),
                  ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: kRed),
                      onPressed: () async {
                        Navigator.pop(context);
                        try {
                          final res = await http.delete(
                              Uri.parse('${ApiConfig.users}${u['id']}/'),
                              headers: AuthService.authHeaders);
                          if ((res.statusCode == 204 ||
                                  res.statusCode == 200) &&
                              mounted) {
                            await _load();
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('✅ Employé supprimé'),
                                    backgroundColor: kGreen));
                          }
                        } catch (e) {
                          if (mounted)
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text('Erreur: $e'),
                                backgroundColor: kRed));
                        }
                      },
                      child: const Text('Supprimer',
                          style: TextStyle(color: Colors.white))),
                ]));
  }

  Widget _dialogField(TextEditingController c, String hint, IconData icon,
          {TextInputType? type}) =>
      Container(
          decoration: BoxDecoration(
              color: const Color(0xFFF7F8FA),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade300)),
          child: TextField(
              controller: c,
              keyboardType: type,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                  prefixIcon: Icon(icon, size: 18, color: kSecondary),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12))));
}
