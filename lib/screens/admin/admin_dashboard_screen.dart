import 'dart:convert';
import '../../config/api_config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../services/reservation_service.dart';
import '../../services/vehicle_service.dart';
import '../../services/export_service.dart';
import '../../models/reservation.dart';
import '../auth/login_screen.dart';
import '../map_screen.dart';
import 'admin_chat_screen.dart';
import '../../services/chat_service.dart';
import 'users_management_screen.dart';

const _kPrimary = Color(0xFF1B3A6B);
const _kBg = Color(0xFFF5F7FA);
const _kBase = 'https://web-production-e6e97.up.railway.app/api';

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

String _getPhoto(dynamic v) =>
    _kVehiclePhotos[v.immatriculation] ??
    (v.imageUrl as String).replaceFirst(
        'http://127.0.0.1:8000', 'https://web-production-e6e97.up.railway.app');

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<dynamic> _contracts = [];
  List<dynamic> _payments = [];
  bool _loadingData = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 10, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReservationService>().loadReservations();
      _loadContractsPaiements();
      VehicleService.getVehiclesAsync().then((_) {
        if (mounted) setState(() {});
      });
    });
  }

  Future<void> _loadContractsPaiements() async {
    if (mounted) setState(() => _loadingData = true);
    try {
      final h = AuthService.authHeaders;
      final results = await Future.wait([
        http.get(Uri.parse(ApiConfig.contracts), headers: h),
        http.get(Uri.parse(ApiConfig.payments), headers: h),
      ]);
      if (mounted)
        setState(() {
          if (results[0].statusCode == 200)
            _contracts = jsonDecode(utf8.decode(results[0].bodyBytes));
          if (results[1].statusCode == 200)
            _payments = jsonDecode(utf8.decode(results[1].bodyBytes));
          _loadingData = false;
        });
    } catch (_) {
      if (mounted) setState(() => _loadingData = false);
    }
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  String _initial(String name) {
    final t = name.trim();
    return t.isNotEmpty ? t[0].toUpperCase() : '?';
  }

  Future<void> _updateStatutDjango(int id, String statut) async {
    try {
      final token = context.read<AuthService>().token;
      final res = await http.patch(
        Uri.parse('$_kBase/reservations/$id/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json'
        },
        body: jsonEncode({'statut': statut}),
      );
      if (res.statusCode == 200) {
        await context.read<ReservationService>().loadReservations();
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(statut == 'confirmee'
                ? '✅ Confirmée — email envoyé au client'
                : '❌ Annulée — email envoyé au client'),
            backgroundColor: statut == 'confirmee' ? Colors.green : Colors.red,
            duration: const Duration(seconds: 3),
          ));
      } else {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Erreur serveur: ${res.statusCode}'),
              backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Erreur réseau: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final svc = context.watch<ReservationService>();
    final chat = context.watch<ChatService>();
    final all = svc.all;
    final enAttente =
        all.where((r) => r.statut == ReservationStatut.enAttente).toList();
    final confirmees =
        all.where((r) => r.statut == ReservationStatut.confirmee).toList();
    final annulees =
        all.where((r) => r.statut == ReservationStatut.annulee).toList();
    final rdvEspeces = all
        .where((r) =>
            r.modePaiement == ModePaiement.especesRdv && r.rdvEspeces != null)
        .toList();
    final vehicles = VehicleService.getVehicles();
    final dispos = vehicles.where((v) => v.statut == 'disponible').length;
    final loues =
        vehicles.where((v) => v.statut == 'loué' || v.statut == 'loue').length;
    final caTotal = all.fold(0.0, (s, r) => s + r.prixTotal);
    final tauxOccup = vehicles.isEmpty ? 0.0 : (loues / vehicles.length) * 100;

    return Scaffold(
      backgroundColor: _kBg,
      body: Column(children: [
        // ── HEADER
        Container(
            color: _kPrimary,
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 10, 16, 0),
            child: Column(children: [
              Row(children: [
                Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.admin_panel_settings,
                        color: Colors.white, size: 22)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Text('Admin',
                          style:
                              TextStyle(color: Colors.white60, fontSize: 11)),
                      Text(auth.currentUser?.fullName ?? 'Administrateur',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                    ])),
                IconButton(
                    icon: const Icon(Icons.map_outlined, color: Colors.white),
                    tooltip: 'Carte GPS',
                    onPressed: () => _tab.animateTo(5)),
                IconButton(
                    icon: const Icon(Icons.logout, color: Colors.white70),
                    onPressed: () {
                      auth.logout();
                      Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                          (_) => false);
                    }),
              ]),
              const SizedBox(height: 8),
              TabBar(
                  controller: _tab,
                  isScrollable: true,
                  indicatorColor: Colors.white,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white60,
                  indicatorWeight: 3,
                  tabs: [
                    const Tab(text: 'Dashboard'),
                    Tab(
                        text: enAttente.isNotEmpty
                            ? 'Reservations (${enAttente.length})'
                            : 'Reservations'),
                    const Tab(text: 'Vehicules'),
                    const Tab(text: 'Clients'),
                    const Tab(text: 'Rapports'),
                    const Tab(text: '🗺️ GPS'),
                    Tab(
                        text: chat.totalUnread > 0
                            ? '💬 Messages (${chat.totalUnread})'
                            : '💬 Messages'),
                    const Tab(text: '👥 Utilisateurs'),
                    const Tab(text: '💳 Paiements'),
                    const Tab(text: '📄 Contrats'),
                  ]),
            ])),

        // ── BODY
        Expanded(
          child: svc.isLoading
              ? const Center(child: CircularProgressIndicator(color: _kPrimary))
              : TabBarView(controller: _tab, children: [
                  _buildDashboard(all, enAttente, confirmees, annulees,
                      rdvEspeces, vehicles, dispos, loues, caTotal, tauxOccup),
                  _buildReservations(all, enAttente, svc),
                  _buildVehicules(vehicles, dispos, loues),
                  _buildClients(all),
                  _buildRapports(all, caTotal, tauxOccup),
                  const MapScreen(),
                  const AdminChatScreen(),
                  const UsersManagementScreen(),
                  _buildAdminPaiements(), // ✅ TAB 9
                  _buildAdminContrats(), // ✅ TAB 10
                ]),
        ),
      ]),
    );
  }

  // ══════════════════════════════════════════
  // DASHBOARD
  // ══════════════════════════════════════════
  Widget _buildDashboard(
      List<Reservation> all,
      List<Reservation> enAttente,
      List<Reservation> confirmees,
      List<Reservation> annulees,
      List<Reservation> rdvEspeces,
      List vehicles,
      int dispos,
      int loues,
      double caTotal,
      double tauxOccup) {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: [
                _kpiCard('Reservations', '${all.length}', '+12%',
                    Icons.calendar_today, Colors.blue, true),
                _kpiCard('Chiffre affaires', '${caTotal.toStringAsFixed(0)} DT',
                    '+8%', Icons.monetization_on, Colors.green, true),
                _kpiCard('Taux occupation', '${tauxOccup.toStringAsFixed(0)}%',
                    '+5%', Icons.directions_car, Colors.orange, tauxOccup > 50),
                _kpiCard('En attente', '${enAttente.length}', '',
                    Icons.hourglass_empty, Colors.red, false),
              ]),
          const SizedBox(height: 14),
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8)
                  ]),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Repartition des reservations',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 14),
                    _barChart([
                      _BarData('Confirmees', confirmees.length, Colors.green,
                          all.length),
                      _BarData('En attente', enAttente.length, Colors.orange,
                          all.length),
                      _BarData(
                          'Annulees', annulees.length, Colors.red, all.length),
                      _BarData(
                          'RDV', rdvEspeces.length, Colors.blue, all.length),
                    ]),
                  ])),
          const SizedBox(height: 14),
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8)
                  ]),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Flotte vehicules',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                          child: _fleetCard('Disponibles', dispos, Colors.green,
                              Icons.check_circle_outline)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _fleetCard('Loues', loues, Colors.blue,
                              Icons.directions_car)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _fleetCard(
                              'Maintenance',
                              (vehicles.length - dispos - loues).toInt(),
                              Colors.orange,
                              Icons.build_outlined)),
                    ]),
                  ])),
          const SizedBox(height: 14),
          GestureDetector(
              onTap: () => _tab.animateTo(5),
              child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8)
                      ]),
                  child: Row(children: [
                    Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: _kPrimary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10)),
                        child:
                            const Icon(Icons.map, color: _kPrimary, size: 24)),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text('Carte GPS — Suivi Clients',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: _kPrimary)),
                          const Text(
                              'Voir les positions GPS des clients en temps réel',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 12)),
                        ])),
                    const Icon(Icons.arrow_forward_ios,
                        color: Colors.grey, size: 14),
                  ]))),
          const SizedBox(height: 14),
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8)
                  ]),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Activite recente',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    ..._getActiviteRecente(all).map((a) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(children: [
                          Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                  color: (a['color'] as Color)
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Icon(a['icon'] as IconData,
                                  color: a['color'] as Color, size: 18)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(a['text'] as String,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500)),
                                Text(a['time'] as String,
                                    style: const TextStyle(
                                        color: Colors.grey, fontSize: 11)),
                              ])),
                        ]))),
                  ])),
          const SizedBox(height: 20),
        ]));
  }

  // ══════════════════════════════════════════
  // RESERVATIONS
  // ══════════════════════════════════════════
  Widget _buildReservations(List<Reservation> all, List<Reservation> enAttente,
      ReservationService svc) {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          if (enAttente.isNotEmpty) ...[
            Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200)),
                child: Row(children: [
                  Icon(Icons.notifications_active,
                      color: Colors.orange.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(
                          '${enAttente.length} réservation(s) en attente',
                          style: TextStyle(
                              color: Colors.orange.shade800,
                              fontWeight: FontWeight.w600,
                              fontSize: 12))),
                ])),
            const SizedBox(height: 12),
          ],
          ...all
              .map((r) => _ReservationCard(
                  reservation: r,
                  onConfirmer: () => _updateStatutDjango(r.id, 'confirmee'),
                  onRefuser: () => _updateStatutDjango(r.id, 'annulee')))
              .toList(),
          if (all.isEmpty)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text('Aucune reservation',
                        style: TextStyle(color: Colors.grey)))),
        ]));
  }

  // ══════════════════════════════════════════
  // VEHICULES
  // ══════════════════════════════════════════
  Widget _buildVehicules(List vehicles, int dispos, int loues) {
    return _VehiculesTab(
        vehicles: vehicles,
        dispos: dispos,
        loues: loues,
        getPhoto: _getPhoto,
        statutWidget: _statutVehicule);
  }

  // ══════════════════════════════════════════
  // CLIENTS
  // ══════════════════════════════════════════
  Widget _buildClients(List<Reservation> all) {
    final clients = <String, List<Reservation>>{};
    for (final r in all) {
      final key = (r.clientNom?.trim().isNotEmpty == true)
          ? r.clientNom!.trim()
          : 'Client #${r.userId}';
      clients.putIfAbsent(key, () => []).add(r);
    }
    return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          ...clients.entries
              .map((e) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 6)
                      ]),
                  child: Row(children: [
                    CircleAvatar(
                        backgroundColor: _kPrimary,
                        radius: 22,
                        child: Text(_initial(e.key),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(e.key,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: _kPrimary)),
                          Text('${e.value.length} reservation(s)',
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12)),
                          Text(
                              'Total: ${e.value.fold(0.0, (s, r) => s + r.prixTotal).toStringAsFixed(0)} DT',
                              style: const TextStyle(
                                  color: Colors.green,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ])),
                    const Icon(Icons.chevron_right, color: Colors.grey),
                  ])))
              .toList(),
          if (clients.isEmpty)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text('Aucun client',
                        style: TextStyle(color: Colors.grey)))),
        ]));
  }

  // ══════════════════════════════════════════
  // RAPPORTS
  // ══════════════════════════════════════════
  Widget _buildRapports(
      List<Reservation> all, double caTotal, double tauxOccup) {
    final total = all.length;
    final carte =
        all.where((r) => r.modePaiement == ModePaiement.carteEnLigne).length;
    final especes =
        all.where((r) => r.modePaiement == ModePaiement.especesRdv).length;
    return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            Expanded(
                child: _rapportKpi(
                    'Total', '${caTotal.toStringAsFixed(0)} DT', Colors.green)),
            const SizedBox(width: 10),
            Expanded(
                child: _rapportKpi(
                    'Moy/reservation',
                    total > 0
                        ? '${(caTotal / total).toStringAsFixed(0)} DT'
                        : '0 DT',
                    Colors.blue)),
            const SizedBox(width: 10),
            Expanded(
                child: _rapportKpi(
                    'Acomptes',
                    '${(all.fold(0.0, (s, r) => s + r.prixTotal * 0.1)).toStringAsFixed(0)} DT',
                    Colors.orange)),
          ]),
          const SizedBox(height: 14),
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8)
                  ]),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Modes de paiement',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 14),
                    _modeBar('Carte bancaire', carte, total, Colors.blue,
                        Icons.credit_card),
                    const SizedBox(height: 10),
                    _modeBar('Especes RDV', especes, total, Colors.green,
                        Icons.payments_outlined),
                  ])),
          const SizedBox(height: 14),
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8)
                  ]),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Exporter les donnees',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                          child: _exportBtn(
                              Icons.picture_as_pdf,
                              'PDF',
                              Colors.red,
                              () => ExportService.exportPDF(context))),
                    ]),
                  ])),
          const SizedBox(height: 20),
        ]));
  }

  // ══════════════════════════════════════════
  // PAIEMENTS ✅
  // ══════════════════════════════════════════
  Widget _buildAdminPaiements() {
    if (_loadingData)
      return const Center(child: CircularProgressIndicator(color: _kPrimary));
    final total = _payments.fold(0.0,
        (s, p) => s + (double.tryParse(p['montant']?.toString() ?? '0') ?? 0));
    return Column(children: [
      Container(
          color: Colors.white,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            _adminStatCard('Total encaissé', '${total.toStringAsFixed(0)} DT',
                Colors.green, Icons.payments),
            const SizedBox(width: 8),
            _adminStatCard('Transactions', '${_payments.length}', _kPrimary,
                Icons.receipt_long),
            const SizedBox(width: 8),
            IconButton(
                icon: const Icon(Icons.refresh, color: _kPrimary),
                onPressed: _loadContractsPaiements),
          ])),
      Expanded(
          child: _payments.isEmpty
              ? const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.payments_outlined, size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Aucun paiement',
                      style: TextStyle(color: Colors.grey, fontSize: 15))
                ]))
              : RefreshIndicator(
                  onRefresh: _loadContractsPaiements,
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
                        String dateStr = '—';
                        try {
                          dateStr =
                              (p['date_paiement'] ?? p['created_at'] ?? '')
                                  .toString()
                                  .substring(0, 10);
                        } catch (_) {}
                        IconData modeIcon = mode.contains('carte')
                            ? Icons.credit_card
                            : mode.contains('virement')
                                ? Icons.account_balance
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
                                      color:
                                          Colors.green.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10)),
                                  child: Icon(modeIcon,
                                      color: Colors.green, size: 20)),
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
                                            color: Colors.green)),
                                    Text(mode,
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 12)),
                                    Text(
                                        'Résa #${p['reservation'] ?? '—'} · $dateStr',
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 11)),
                                    if ((p['client_nom'] ?? '').isNotEmpty)
                                      Text(p['client_nom'].toString(),
                                          style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 11)),
                                  ])),
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                      color:
                                          Colors.green.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: const Text('Payé',
                                      style: TextStyle(
                                          color: Colors.green,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold))),
                            ]));
                      }))),
    ]);
  }

  // ══════════════════════════════════════════
  // CONTRATS ✅ (connecté au backend)
  // ══════════════════════════════════════════
  Widget _buildAdminContrats() {
    if (_loadingData)
      return const Center(child: CircularProgressIndicator(color: _kPrimary));
    final actifs = _contracts
        .where((c) => c['statut'] == 'actif' || c['statut'] == 'active')
        .length;
    return Column(children: [
      Container(
          color: Colors.white,
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            _adminStatCard(
                'Total', '${_contracts.length}', _kPrimary, Icons.description),
            const SizedBox(width: 8),
            _adminStatCard(
                'Actifs', '$actifs', Colors.green, Icons.check_circle_outline),
            const SizedBox(width: 8),
            IconButton(
                icon: const Icon(Icons.refresh, color: _kPrimary),
                onPressed: _loadContractsPaiements),
          ])),
      Expanded(
          child: _contracts.isEmpty
              ? const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.description_outlined,
                      size: 56, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Aucun contrat',
                      style: TextStyle(color: Colors.grey, fontSize: 15))
                ]))
              : RefreshIndicator(
                  onRefresh: _loadContractsPaiements,
                  child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _contracts.length,
                      itemBuilder: (_, i) {
                        final c = _contracts[i];
                        final statut = c['statut'] ?? 'actif';
                        Color sc = statut == 'actif' || statut == 'active'
                            ? Colors.green
                            : statut == 'termine' || statut == 'terminé'
                                ? Colors.grey
                                : Colors.red;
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
                                      color: _kPrimary.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(10)),
                                  child: const Icon(Icons.description,
                                      color: _kPrimary, size: 22)),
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
                                            color: _kPrimary)),
                                    Text('Résa #${c['reservation'] ?? '—'}',
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 12)),
                                    if ((c['client_nom'] ?? '')
                                        .toString()
                                        .isNotEmpty)
                                      Text(c['client_nom'].toString(),
                                          style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12)),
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

  // ══════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════
  Widget _adminStatCard(
          String label, String value, Color color, IconData icon) =>
      Expanded(
          child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 8),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(value,
                          style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                      Text(label,
                          style: TextStyle(
                              color: color.withValues(alpha: 0.7),
                              fontSize: 10)),
                    ])),
              ])));

  Widget _kpiCard(String title, String value, String trend, IconData icon,
      Color color, bool up) {
    return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)
            ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 18)),
            const Spacer(),
            if (trend.isNotEmpty)
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: up ? Colors.green.shade50 : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(6)),
                  child: Row(children: [
                    Icon(up ? Icons.trending_up : Icons.trending_down,
                        size: 12, color: up ? Colors.green : Colors.red),
                    const SizedBox(width: 2),
                    Text(trend,
                        style: TextStyle(
                            color: up ? Colors.green : Colors.red,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ])),
          ]),
          const SizedBox(height: 10),
          Text(value,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ]));
  }

  Widget _barChart(List<_BarData> data) {
    return Column(
        children: data
            .map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  SizedBox(
                      width: 90,
                      child: Text(d.label,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey))),
                  Expanded(
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                              value: d.total > 0 ? d.count / d.total : 0,
                              minHeight: 12,
                              backgroundColor: Colors.grey.shade100,
                              valueColor: AlwaysStoppedAnimation(d.color)))),
                  const SizedBox(width: 8),
                  Text('${d.count}',
                      style: TextStyle(
                          color: d.color,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ])))
            .toList());
  }

  Widget _fleetCard(String label, int count, Color color, IconData icon) =>
      Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text('$count',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 20)),
            Text(label,
                style: TextStyle(
                    color: color.withValues(alpha: 0.8), fontSize: 11)),
          ]));

  Widget _rapportKpi(String l, String v, Color c) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Text(v,
            style:
                TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 2),
        Text(l,
            style: const TextStyle(color: Colors.grey, fontSize: 11),
            textAlign: TextAlign.center),
      ]));

  Widget _modeBar(String l, int count, int total, Color c, IconData i) {
    final pct = total > 0 ? count / total : 0.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(i, color: c, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(l, style: const TextStyle(fontSize: 13))),
        Text('$count (${(pct * 100).toStringAsFixed(0)}%)',
            style:
                TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 13)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
              value: pct,
              minHeight: 10,
              backgroundColor: Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation(c))),
    ]);
  }

  Widget _exportBtn(
          IconData icon, String label, Color color, VoidCallback onTap) =>
      GestureDetector(
          onTap: onTap,
          child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withValues(alpha: 0.2))),
              child: Column(children: [
                Icon(icon, color: color, size: 26),
                const SizedBox(height: 6),
                Text(label,
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ])));

  Widget _statutVehicule(String statut) {
    final c = statut == 'disponible'
        ? Colors.green
        : statut == 'loue'
            ? Colors.blue
            : Colors.orange;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: c.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8)),
        child: Text(statut,
            style: TextStyle(
                color: c, fontSize: 11, fontWeight: FontWeight.bold)));
  }

  List<Map<String, dynamic>> _getActiviteRecente(List<Reservation> all) => [
        {
          'icon': Icons.check_circle,
          'color': Colors.green,
          'text': 'Reservation confirmee',
          'time': 'Il y a 5 min'
        },
        {
          'icon': Icons.directions_car,
          'color': Colors.blue,
          'text': 'Nouveau vehicule ajoute',
          'time': 'Il y a 1h'
        },
        {
          'icon': Icons.payment,
          'color': Colors.orange,
          'text': 'Acompte recu - 120 DT',
          'time': 'Il y a 2h'
        },
        {
          'icon': Icons.cancel,
          'color': Colors.red,
          'text': 'Reservation annulee',
          'time': 'Il y a 3h'
        },
      ];
}

// ══════════════════════════════════════════
// VEHICULES TAB
// ══════════════════════════════════════════
class _VehiculesTab extends StatefulWidget {
  final List vehicles;
  final int dispos;
  final int loues;
  final String Function(dynamic) getPhoto;
  final Widget Function(String) statutWidget;
  const _VehiculesTab(
      {required this.vehicles,
      required this.dispos,
      required this.loues,
      required this.getPhoto,
      required this.statutWidget});
  @override
  State<_VehiculesTab> createState() => _VehiculesTabState();
}

class _VehiculesTabState extends State<_VehiculesTab> {
  String _filter = 'tous';

  List get _filtered {
    if (_filter == 'tous') return widget.vehicles;
    if (_filter == 'disponible')
      return widget.vehicles.where((v) => v.statut == 'disponible').toList();
    if (_filter == 'loue')
      return widget.vehicles
          .where((v) => v.statut == 'loue' || v.statut == 'loué')
          .toList();
    if (_filter == 'maintenance')
      return widget.vehicles.where((v) => v.statut == 'maintenance').toList();
    return widget.vehicles;
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            _S('Dispo', '${widget.dispos}', const Color(0xFF16A34A),
                const Color(0xFFDCFCE7)),
            const SizedBox(width: 6),
            _S('Loués', '${widget.loues}', _kPrimary, const Color(0xFFDBEAFE)),
            const SizedBox(width: 6),
            _S(
                'Maint.',
                '${widget.vehicles.length - widget.dispos - widget.loues}',
                const Color(0xFFD97706),
                const Color(0xFFFEF9C3)),
            const SizedBox(width: 6),
            _S('Total', '${widget.vehicles.length}', Colors.grey.shade600,
                const Color(0xFFF1F5F9)),
          ])),
      Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _Pill('tous', 'Tous', _filter == 'tous'),
                const SizedBox(width: 8),
                _Pill('disponible', '✅ Disponible', _filter == 'disponible'),
                const SizedBox(width: 8),
                _Pill('loue', '🚗 Loué', _filter == 'loue'),
                const SizedBox(width: 8),
                _Pill(
                    'maintenance', '🔧 Maintenance', _filter == 'maintenance'),
              ]))),
      Container(
          color: const Color(0xFFF8FAFC),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          child: Row(children: [
            Text('${_filtered.length} véhicule(s)',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ])),
      Expanded(
          child: _filtered.isEmpty
              ? const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.directions_car_outlined,
                      size: 48, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('Aucun véhicule', style: TextStyle(color: Colors.grey)),
                ]))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) {
                    final v = _filtered[i];
                    return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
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
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(widget.getPhoto(v),
                                  width: 72,
                                  height: 54,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                      width: 72,
                                      height: 54,
                                      color: Colors.grey.shade200,
                                      child: const Icon(Icons.directions_car,
                                          color: Colors.grey)))),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text('${v.marque} ${v.modele}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: _kPrimary)),
                                Text(v.immatriculation,
                                    style: const TextStyle(
                                        color: Colors.grey, fontSize: 11)),
                                Text(
                                    '${v.prixJournalier.toStringAsFixed(0)} DT/j',
                                    style: const TextStyle(
                                        color: Color(0xFF16A34A),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12)),
                              ])),
                          widget.statutWidget(v.statut),
                        ]));
                  })),
    ]);
  }

  Widget _S(String l, String v, Color c, Color bg) => Expanded(
      child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            Text(v,
                style: TextStyle(
                    color: c, fontWeight: FontWeight.bold, fontSize: 16)),
            Text(l,
                style:
                    TextStyle(color: c.withValues(alpha: 0.8), fontSize: 10)),
          ])));

  Widget _Pill(String val, String label, bool active) => GestureDetector(
      onTap: () => setState(() => _filter = val),
      child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
              color: active ? _kPrimary : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: active ? _kPrimary : const Color(0xFFDDE3ED))),
          child: Text(label,
              style: TextStyle(
                  color: active ? Colors.white : Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.w600))));
}

// ══════════════════════════════════════════
// RESERVATION CARD
// ══════════════════════════════════════════
class _ReservationCard extends StatefulWidget {
  final Reservation reservation;
  final Future<void> Function() onConfirmer;
  final Future<void> Function() onRefuser;
  const _ReservationCard(
      {required this.reservation,
      required this.onConfirmer,
      required this.onRefuser});
  @override
  State<_ReservationCard> createState() => _ReservationCardState();
}

class _ReservationCardState extends State<_ReservationCard> {
  bool _busy = false;
  Reservation get r => widget.reservation;

  Widget _statutBadge(ReservationStatut s) {
    Color c;
    String t;
    switch (s) {
      case ReservationStatut.confirmee:
        c = Colors.green;
        t = 'Confirmee';
        break;
      case ReservationStatut.enAttente:
        c = Colors.orange;
        t = 'En attente';
        break;
      case ReservationStatut.annulee:
        c = Colors.red;
        t = 'Annulee';
        break;
      default:
        c = Colors.grey;
        t = 'Terminee';
    }
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: c.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8)),
        child: Text(t,
            style: TextStyle(
                color: c, fontSize: 11, fontWeight: FontWeight.bold)));
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: r.statut == ReservationStatut.enAttente
                ? Border.all(color: Colors.orange.shade300, width: 1.5)
                : null,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)
            ]),
        child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(
                        '${r.vehicleMarque.isNotEmpty ? r.vehicleMarque : "Vehicule"} ${r.vehicleModele}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _kPrimary))),
                _statutBadge(r.statut),
              ]),
              const SizedBox(height: 6),
              Text(
                  'Client: ${r.clientNom?.isNotEmpty == true ? r.clientNom! : "Client #${r.userId}"}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Text('Du ${_fmtDate(r.dateDebut)} au ${_fmtDate(r.dateFin)}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Text('Total: ${r.prixTotal.toStringAsFixed(0)} DT',
                  style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 13)),
              if (r.statut == ReservationStatut.enAttente) ...[
                const SizedBox(height: 10),
                _busy
                    ? const Center(
                        child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2)))
                    : Row(children: [
                        Expanded(
                            child: OutlinedButton(
                                onPressed: () async {
                                  setState(() => _busy = true);
                                  await widget.onRefuser();
                                  if (mounted) setState(() => _busy = false);
                                },
                                style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                    side: const BorderSide(color: Colors.red)),
                                child: const Text('Refuser'))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: ElevatedButton(
                                onPressed: () async {
                                  setState(() => _busy = true);
                                  await widget.onConfirmer();
                                  if (mounted) setState(() => _busy = false);
                                },
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green),
                                child: const Text('Confirmer ✓',
                                    style: TextStyle(color: Colors.white)))),
                      ]),
              ],
              if (r.statut == ReservationStatut.confirmee)
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      const Icon(Icons.check_circle,
                          size: 14, color: Colors.green),
                      const SizedBox(width: 4),
                      const Text('Email de confirmation envoyé au client',
                          style: TextStyle(color: Colors.green, fontSize: 11)),
                    ])),
              if (r.statut == ReservationStatut.annulee)
                Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      const Icon(Icons.cancel, size: 14, color: Colors.red),
                      const SizedBox(width: 4),
                      const Text("Email d'annulation envoyé au client",
                          style: TextStyle(color: Colors.red, fontSize: 11)),
                    ])),
            ])));
  }
}

class _BarData {
  final String label;
  final int count;
  final Color color;
  final int total;
  const _BarData(this.label, this.count, this.color, this.total);
}
