import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../config/api_config.dart';
import '../auth/login_screen.dart';
import '../vehicles/vehicles_list_screen.dart';
import '../map_screen.dart';
import '../admin/admin_chat_screen.dart';
import '../../services/chat_service.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kAmber = Color(0xFFE8A020);
const _kGreen = Color(0xFF16A34A);
const _kRed = Color(0xFFDC2626);
const _kBg = Color(0xFFF5F7FA);

// ── Photos permanentes par immatriculation
const Map<String, String> _kVehiclePhotos = {
  '240TN5082': 'https://i.ibb.co/FZmVWK6/vec1.jpg',
  '259TN5651': 'https://i.ibb.co/F4SbDBMM/vec2.jpg',
  '243TN1422': 'https://i.ibb.co/gbw2JtTH/vec3.jpg',
  '236TN5648': 'https://i.ibb.co/0RJ31jBB/vec4.jpg',
  '234TN2126': 'https://i.ibb.co/prkyKtjv/vec5.jpg',
  '244TN7005': 'https://i.ibb.co/P81vS80/vec6.jpg',
  '251TN1694': 'https://i.ibb.co/5WBKGTGL/vec7.jpg',
  '252TN3310': 'https://i.ibb.co/9kNtVZGB/vec8.png',
  '253TN4421': 'https://i.ibb.co/jvRzYcDB/vec9.png',
  '254TN6632': 'https://i.ibb.co/hxvysSY4/vec10.png',
  '255TN7743': 'https://i.ibb.co/dsfz2VnP/vec11.png',
  '256TN8854': 'https://i.ibb.co/35ccmkFY/vec12.jpg',
};
String _getPhoto(String immat, String fallback) =>
    _kVehiclePhotos[immat] ?? fallback;

class StaffDashboardScreen extends StatefulWidget {
  const StaffDashboardScreen({super.key});
  @override
  State<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<dynamic> _reservations = [];
  List<dynamic> _vehicles = [];
  List<dynamic> _contracts = [];
  List<dynamic> _payments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 6, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final h = AuthService.authHeaders;
      final results = await Future.wait([
        http.get(Uri.parse(ApiConfig.reservations), headers: h),
        http.get(Uri.parse(ApiConfig.vehicles), headers: h),
        http.get(Uri.parse(ApiConfig.contracts), headers: h),
        http.get(Uri.parse(ApiConfig.payments), headers: h),
      ]);
      if (mounted)
        setState(() {
          if (results[0].statusCode == 200)
            _reservations = jsonDecode(utf8.decode(results[0].bodyBytes));
          if (results[1].statusCode == 200)
            _vehicles = jsonDecode(utf8.decode(results[1].bodyBytes));
          if (results[2].statusCode == 200)
            _contracts = jsonDecode(utf8.decode(results[2].bodyBytes));
          if (results[3].statusCode == 200)
            _payments = jsonDecode(utf8.decode(results[3].bodyBytes));
          _loading = false;
        });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatut(int id, String statut) async {
    try {
      // Try with accent first, then without
      final statutToSend = statut == 'confirmee'
          ? 'confirmée'
          : statut == 'annulee'
              ? 'annulée'
              : statut;
      final res = await http.patch(
        Uri.parse('${ApiConfig.reservations}$id/'),
        headers: AuthService.authHeaders,
        body: jsonEncode({'statut': statutToSend}),
      );
      if (res.statusCode == 200) {
        await _loadAll();
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(statut == 'confirmee'
                ? '✅ Confirmée — email envoyé'
                : '❌ Annulée — email envoyé'),
            backgroundColor: statut == 'confirmee' ? _kGreen : _kRed,
          ));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Erreur: $e'), backgroundColor: _kRed));
    }
  }

  List<dynamic> get _enAttente =>
      _reservations.where((r) => r['statut'] == 'en_attente').toList();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
      backgroundColor: _kBg,
      body: Column(children: [
        // ── HEADER
        Container(
            color: _kNavy,
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 12, 16, 0),
            child: Column(children: [
              Row(children: [
                Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.badge_outlined,
                        color: Colors.white, size: 22)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Text('Espace Employé',
                          style:
                              TextStyle(color: Colors.white60, fontSize: 11)),
                      Text('Bonjour, ${auth.currentUser?.prenom ?? ''} 👋',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                    ])),
                // Stats rapides
                _HeaderStat(
                    Icons.directions_car, '${_vehicles.length}', 'Véhicules'),
                const SizedBox(width: 6),
                _HeaderStat(
                    Icons.pending_actions, '${_enAttente.length}', 'En attente',
                    urgent: _enAttente.isNotEmpty),
                const SizedBox(width: 6),
                IconButton(
                    icon: const Icon(Icons.refresh,
                        color: Colors.white70, size: 20),
                    onPressed: _loadAll),
                IconButton(
                    icon: const Icon(Icons.logout,
                        color: Colors.white70, size: 20),
                    onPressed: () {
                      auth.logout();
                      Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                          (_) => false);
                    }),
              ]),
              const SizedBox(height: 10),
              TabBar(
                  controller: _tab,
                  isScrollable: true,
                  indicatorColor: _kAmber,
                  indicatorWeight: 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
                  labelStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                  tabs: [
                    Tab(
                        text: _enAttente.isNotEmpty
                            ? '🔔 Réservations (${_enAttente.length})'
                            : '📋 Réservations'),
                    const Tab(text: '🚗 Véhicules'),
                    const Tab(text: '💳 Paiements'),
                    const Tab(text: '🗺️ GPS'),
                    const Tab(text: '📄 Contrats'),
                    const Tab(text: '💬 Messages'),
                  ]),
            ])),

        // ── CONTENT
        Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _kNavy))
                : TabBarView(controller: _tab, children: [
                    _buildReservations(),
                    _buildVehicules(),
                    _buildPaiements(),
                    const MapScreen(),
                    _buildContrats(),
                    const AdminChatScreen(),
                  ])),
      ]),
    );
  }

  // ══════════════════════════════════════════
  // TAB 1 : RÉSERVATIONS
  // ══════════════════════════════════════════
  Widget _buildReservations() {
    return DefaultTabController(
        length: 3,
        child: Column(children: [
          // sous-tabs
          Container(
            color: Colors.white,
            child: TabBar(
                labelColor: _kNavy,
                unselectedLabelColor: Colors.grey,
                indicatorColor: _kNavy,
                labelStyle:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                tabs: [
                  Tab(
                      text: _enAttente.isNotEmpty
                          ? 'En attente (${_enAttente.length})'
                          : 'En attente'),
                  const Tab(text: 'Confirmées'),
                  const Tab(text: 'Toutes'),
                ]),
          ),
          Expanded(
              child: TabBarView(children: [
            _ResList(
                items: _enAttente, onUpdate: _updateStatut, showActions: true),
            _ResList(
                items: _reservations.where((r) {
                  final s = r['statut']?.toString() ?? '';
                  return s == 'confirmee' || s == 'confirmée';
                }).toList(),
                onUpdate: _updateStatut,
                showActions: false),
            _ResList(
                items: _reservations,
                onUpdate: _updateStatut,
                showActions: true),
          ])),
        ]));
  }

  // ══════════════════════════════════════════
  // TAB 2 : VÉHICULES (modifier seulement)
  // ══════════════════════════════════════════
  Widget _buildVehicules() {
    final dispos = _vehicles.where((v) => v['statut'] == 'disponible').length;
    final loues = _vehicles
        .where((v) => v['statut'] == 'loué' || v['statut'] == 'loue')
        .length;

    return Column(children: [
      // Stats bar
      Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            _VehStat('Disponibles', '$dispos', _kGreen),
            const SizedBox(width: 8),
            _VehStat('Loués', '$loues', _kNavy),
            const SizedBox(width: 8),
            _VehStat('Total', '${_vehicles.length}', Colors.grey.shade600),
          ])),
      // Note employé
      Container(
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: const Color(0xFFEFF4FB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFBFDBFE))),
          child: Row(children: [
            const Icon(Icons.info_outline, color: _kNavy, size: 16),
            const SizedBox(width: 8),
            const Expanded(
                child: Text(
                    'En tant qu\'employé, vous pouvez modifier les véhicules mais pas en ajouter.',
                    style: TextStyle(color: _kNavy, fontSize: 12))),
          ])),
      // Liste
      Expanded(
          child: RefreshIndicator(
              onRefresh: _loadAll,
              child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _vehicles.length,
                  itemBuilder: (_, i) {
                    final v = _vehicles[i];
                    final immat = v['immatriculation'] ?? '';
                    final photo = _getPhoto(
                        immat, v['image_url'] ?? v['photo_url'] ?? '');
                    final statut = v['statut'] ?? 'disponible';
                    Color sc = statut == 'disponible'
                        ? _kGreen
                        : statut == 'loué' || statut == 'loue'
                            ? _kNavy
                            : _kAmber;
                    return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 6)
                            ]),
                        child: Row(children: [
                          ClipRRect(
                              borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(12)),
                              child: photo.isNotEmpty
                                  ? Image.network(photo,
                                      width: 90,
                                      height: 70,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          _photoPlaceholder())
                                  : _photoPlaceholder()),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(
                                    '${v['marque'] ?? ''} ${v['modele'] ?? ''}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: _kNavy)),
                                Text(immat,
                                    style: const TextStyle(
                                        color: Colors.grey, fontSize: 12)),
                                Text(
                                    '${double.tryParse(v['prix_journalier']?.toString() ?? '0')?.toStringAsFixed(0) ?? 0} DT/j',
                                    style: const TextStyle(
                                        color: _kGreen,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12)),
                              ])),
                          Container(
                              margin: const EdgeInsets.only(right: 12),
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                            color: sc.withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(8)),
                                        child: Text(statut,
                                            style: TextStyle(
                                                color: sc,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold))),
                                    const SizedBox(height: 6),
                                    GestureDetector(
                                        onTap: () => _showEditVehicleSheet(v),
                                        child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                                color: _kNavy,
                                                borderRadius:
                                                    BorderRadius.circular(8)),
                                            child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.edit,
                                                      color: Colors.white,
                                                      size: 13),
                                                  SizedBox(width: 4),
                                                  Text('Modifier',
                                                      style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w700)),
                                                ]))),
                                  ])),
                        ]));
                  }))),
    ]);
  }

  void _showEditVehicleSheet(Map<String, dynamic> v) {
    final statutCtrl = ValueNotifier<String>(v['statut'] ?? 'disponible');
    final kmCtrl =
        TextEditingController(text: v['kilometrage']?.toString() ?? '');
    final notesCtrl = TextEditingController(text: v['notes'] ?? '');
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => Container(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.edit, color: _kNavy, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(
                                'Modifier — ${v['marque']} ${v['modele']}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: _kNavy))),
                        IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close, color: Colors.grey)),
                      ]),
                      const Divider(),
                      const SizedBox(height: 8),
                      const Text('Statut',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      ValueListenableBuilder<String>(
                          valueListenable: statutCtrl,
                          builder: (_, val, __) => Wrap(spacing: 8, children: [
                                ...[
                                  'disponible',
                                  'loué',
                                  'maintenance',
                                  'hors service'
                                ].map((s) => GestureDetector(
                                    onTap: () => statutCtrl.value = s,
                                    child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 8),
                                        decoration: BoxDecoration(
                                            color: val == s
                                                ? _kNavy
                                                : const Color(0xFFEFF4FB),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                                color: val == s
                                                    ? _kNavy
                                                    : const Color(0xFFDDE3ED))),
                                        child: Text(s,
                                            style: TextStyle(
                                                color: val == s
                                                    ? Colors.white
                                                    : _kNavy,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600))))),
                              ])),
                      const SizedBox(height: 16),
                      const Text('Kilométrage',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                          controller: kmCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                              hintText: 'Ex: 45000',
                              prefixIcon: const Icon(Icons.speed,
                                  color: _kNavy, size: 18),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12))),
                      const SizedBox(height: 16),
                      const Text('Notes',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                          controller: notesCtrl,
                          maxLines: 3,
                          decoration: InputDecoration(
                              hintText: 'Notes internes...',
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.all(12))),
                      const SizedBox(height: 20),
                      SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                              onPressed: () async {
                                try {
                                  final res = await http.patch(
                                      Uri.parse(
                                          '${ApiConfig.vehicles}${v['id']}/'),
                                      headers: AuthService.authHeaders,
                                      body: jsonEncode({
                                        'statut': statutCtrl.value,
                                        if (kmCtrl.text.isNotEmpty)
                                          'kilometrage':
                                              int.tryParse(kmCtrl.text) ??
                                                  v['kilometrage'],
                                        if (notesCtrl.text.isNotEmpty)
                                          'notes': notesCtrl.text,
                                      }));
                                  if (res.statusCode == 200) {
                                    Navigator.pop(context);
                                    await _loadAll();
                                    if (mounted)
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(const SnackBar(
                                              content:
                                                  Text('✅ Véhicule mis à jour'),
                                              backgroundColor: _kGreen));
                                  }
                                } catch (e) {
                                  if (mounted)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text('Erreur: $e'),
                                            backgroundColor: _kRed));
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: _kNavy,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10))),
                              child: const Text('Enregistrer les modifications',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14)))),
                      const SizedBox(height: 10),
                    ]))));
  }

  Widget _photoPlaceholder() => Container(
      width: 90,
      height: 70,
      color: const Color(0xFFF0F2F5),
      child: const Center(
          child: Icon(Icons.directions_car, color: Colors.grey, size: 32)));

  // ══════════════════════════════════════════
  // TAB 3 : PAIEMENTS
  // ══════════════════════════════════════════
  Widget _buildPaiements() {
    final total = _payments.fold(
        0.0, (s, p) => s + double.tryParse(p['montant']?.toString() ?? '0')!);
    return Column(children: [
      Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            _PayStat('Total encaissé', '${total.toStringAsFixed(0)} DT',
                _kGreen, Icons.payments),
            const SizedBox(width: 8),
            _PayStat(
                'Paiements', '${_payments.length}', _kNavy, Icons.receipt_long),
          ])),
      Expanded(
          child: _payments.isEmpty
              ? const _EmptyWidget(
                  Icons.payments_outlined, 'Aucun paiement enregistré')
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _payments.length,
                      itemBuilder: (_, i) {
                        final p = _payments[i];
                        final montant =
                            double.tryParse(p['montant']?.toString() ?? '0') ??
                                0;
                        final mode =
                            p['mode_paiement'] ?? p['mode'] ?? 'espèces';
                        final date =
                            p['date_paiement'] ?? p['created_at'] ?? '';
                        String dateStr = '—';
                        try {
                          dateStr = date.toString().substring(0, 10);
                        } catch (_) {}
                        IconData modeIcon = mode.contains('carte')
                            ? Icons.credit_card
                            : mode.contains('virement')
                                ? Icons.account_balance
                                : mode.contains('cheque') ||
                                        mode.contains('chèque')
                                    ? Icons.receipt
                                    : Icons.payments;
                        return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 6)
                                ]),
                            child: Row(children: [
                              Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                      color: _kGreen.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10)),
                                  child:
                                      Icon(modeIcon, color: _kGreen, size: 20)),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text('${montant.toStringAsFixed(2)} DT',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: _kGreen)),
                                    Text(mode,
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 12)),
                                    Text(
                                        'Résa #${p['reservation'] ?? '—'} · $dateStr',
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 11)),
                                  ])),
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                      color: _kGreen.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: const Text('Payé',
                                      style: TextStyle(
                                          color: _kGreen,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold))),
                            ]));
                      }))),
    ]);
  }

  // ══════════════════════════════════════════
  // TAB 5 : CONTRATS
  // ══════════════════════════════════════════
  Widget _buildContrats() {
    return Column(children: [
      Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            _PayStat(
                'Total', '${_contracts.length}', _kNavy, Icons.description),
            const SizedBox(width: 8),
            _PayStat(
                'Actifs',
                '${_contracts.where((c) => c['statut'] == 'actif' || c['statut'] == 'active').length}',
                _kGreen,
                Icons.check_circle_outline),
          ])),
      Expanded(
          child: _contracts.isEmpty
              ? const _EmptyWidget(Icons.description_outlined, 'Aucun contrat')
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _contracts.length,
                      itemBuilder: (_, i) {
                        final c = _contracts[i];
                        final statut = c['statut'] ?? 'actif';
                        Color sc = statut == 'actif' || statut == 'active'
                            ? _kGreen
                            : statut == 'termine' || statut == 'terminé'
                                ? Colors.grey
                                : _kRed;
                        return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: sc.withValues(alpha: 0.2)),
                                boxShadow: [
                                  BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.04),
                                      blurRadius: 6)
                                ]),
                            child: Row(children: [
                              Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                      color: _kNavy.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(10)),
                                  child: const Icon(Icons.description,
                                      color: _kNavy, size: 22)),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(c['numero'] ?? 'Contrat #${c['id']}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: _kNavy)),
                                    Text('Résa #${c['reservation'] ?? '—'}',
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 12)),
                                    if ((c['date_debut'] ?? '').isNotEmpty)
                                      Text(
                                          '${c['date_debut']} → ${c['date_fin'] ?? '—'}',
                                          style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 11)),
                                  ])),
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                      color: sc.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: Text(statut,
                                      style: TextStyle(
                                          color: sc,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold))),
                            ]));
                      }))),
    ]);
  }
}

// ══════════════════════════════════════════
// LISTE RÉSERVATIONS
// ══════════════════════════════════════════
class _ResList extends StatelessWidget {
  final List<dynamic> items;
  final Future<void> Function(int, String) onUpdate;
  final bool showActions;
  const _ResList(
      {required this.items, required this.onUpdate, required this.showActions});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty)
      return const _EmptyWidget(
          Icons.calendar_today_outlined, 'Aucune réservation');
    return RefreshIndicator(
        onRefresh: () async {},
        child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            itemBuilder: (_, i) => _ResCard(
                data: items[i], onUpdate: onUpdate, showActions: showActions)));
  }
}

class _ResCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final Future<void> Function(int, String) onUpdate;
  final bool showActions;
  const _ResCard(
      {required this.data, required this.onUpdate, required this.showActions});
  @override
  State<_ResCard> createState() => _ResCardState();
}

class _ResCardState extends State<_ResCard> {
  bool _busy = false;
  Map<String, dynamic> get d => widget.data;

  String get _statut => (d['statut'] ?? 'en_attente').toString();
  bool get _isAttente => _statut == 'en_attente';
  Color get _sc => _statut == 'confirmee' || _statut == 'confirmée'
      ? _kGreen
      : _statut == 'annulee' || _statut == 'annulée'
          ? _kRed
          : _isAttente
              ? _kAmber
              : Colors.grey;
  String get _sl => _statut == 'confirmee' || _statut == 'confirmée'
      ? 'Confirmée'
      : _statut == 'annulee' || _statut == 'annulée'
          ? 'Annulée'
          : _isAttente
              ? 'En attente'
              : 'Terminée';

  String _fmt(String? s) {
    if (s == null) return '—';
    try {
      final d = DateTime.parse(s);
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    } catch (_) {
      return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    final immat = d['vehicle_immatriculation'] ?? '';
    final photo = _getPhoto(immat, d['vehicle_image'] ?? '');
    return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: _isAttente
                    ? _kAmber.withValues(alpha: 0.5)
                    : const Color(0xFFE5E7EB)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)
            ]),
        child: Column(children: [
          // Header
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  color: _isAttente
                      ? const Color(0xFFFEF9C3)
                      : const Color(0xFFF8FAFC),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(14)),
                  border: const Border(
                      bottom: BorderSide(color: Color(0xFFE5E7EB)))),
              child: Row(children: [
                Text('Rés. #${d['id']}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _kNavy,
                        fontSize: 13)),
                const SizedBox(width: 10),
                Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: _sc.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8)),
                    child: Text(_sl,
                        style: TextStyle(
                            color: _sc,
                            fontSize: 11,
                            fontWeight: FontWeight.w700))),
                const Spacer(),
                Text('${_fmt(d['date_debut'])} → ${_fmt(d['date_fin'])}',
                    style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ])),
          // Body
          Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: photo.isNotEmpty
                        ? Image.network(photo,
                            width: 72,
                            height: 54,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _ph())
                        : _ph()),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(
                          '${d['vehicle_marque'] ?? d['marque'] ?? ''} ${d['vehicle_modele'] ?? d['modele'] ?? ''}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.person_outline,
                            size: 13, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                            child: Text(
                                d['client_nom'] ?? 'Client #${d['client']}',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12),
                                overflow: TextOverflow.ellipsis)),
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        _Chip('${d['montant_total'] ?? 0} DT', Colors.blue),
                        const SizedBox(width: 6),
                        _Chip('Acompte: ${d['acompte'] ?? 0} DT', _kAmber),
                      ]),
                    ])),
              ])),
          // Actions
          if (widget.showActions && _isAttente)
            Container(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: _busy
                    ? const Center(
                        child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _kNavy)))
                    : Row(children: [
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: () async {
                                  setState(() => _busy = true);
                                  await widget.onUpdate(
                                      d['id'] as int, 'annulee');
                                  if (mounted) setState(() => _busy = false);
                                },
                                icon: const Icon(Icons.close,
                                    size: 15, color: _kRed),
                                label: const Text('Refuser',
                                    style: TextStyle(color: _kRed)),
                                style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: _kRed),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(8))))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: ElevatedButton.icon(
                                onPressed: () async {
                                  setState(() => _busy = true);
                                  await widget.onUpdate(
                                      d['id'] as int, 'confirmee');
                                  if (mounted) setState(() => _busy = false);
                                },
                                icon: const Icon(Icons.check,
                                    size: 15, color: Colors.white),
                                label: const Text('Confirmer ✓',
                                    style: TextStyle(color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: _kGreen,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(8))))),
                      ])),
        ]));
  }

  Widget _ph() => Container(
      width: 72,
      height: 54,
      color: const Color(0xFFF0F2F5),
      child: const Icon(Icons.directions_car, color: Colors.grey, size: 28));
}

// ══════════════════════════════════════════
// WIDGETS HELPERS
// ══════════════════════════════════════════
class _HeaderStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool urgent;
  const _HeaderStat(this.icon, this.value, this.label, {this.urgent = false});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: urgent
              ? _kRed.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: urgent ? Border.all(color: _kRed, width: 1) : null),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon,
            color: urgent ? Colors.orange.shade200 : Colors.white70, size: 14),
        Text(value,
            style: TextStyle(
                color: urgent ? Colors.orange.shade100 : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14)),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 9)),
      ]));
}

class _VehStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _VehStat(this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => Expanded(
      child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            Text(value,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 18)),
            Text(label,
                style: TextStyle(
                    color: color.withValues(alpha: 0.8), fontSize: 11)),
          ])));
}

class _PayStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _PayStat(this.label, this.value, this.color, this.icon);
  @override
  Widget build(BuildContext context) => Expanded(
      child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(value,
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                  Text(label,
                      style: TextStyle(
                          color: color.withValues(alpha: 0.7), fontSize: 11)),
                ])),
          ])));
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip(this.label, this.color);
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6)),
      child: Text(label,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 11)));
}

class _EmptyWidget extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyWidget(this.icon, this.message);
  @override
  Widget build(BuildContext context) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 56, color: Colors.grey.shade300),
        const SizedBox(height: 12),
        Text(message, style: const TextStyle(color: Colors.grey, fontSize: 15)),
      ]));
}
