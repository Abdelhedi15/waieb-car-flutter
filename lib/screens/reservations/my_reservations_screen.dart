import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../models/vehicle.dart';
import '../../models/reservation.dart';
import '../../services/auth_service.dart';
import '../../services/reservation_service.dart';
import '../../services/vehicle_service.dart';
import '../auth/login_screen.dart';
import '../reservation_screen.dart';
import '../../config/api_config.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kGreen = Color(0xFF16A34A);
const _kRed = Color(0xFFDC2626);
const _kAmber = Color(0xFFE8A020);
const _kBg = Color(0xFFF5F7FA);

// ── Photos permanentes par immatriculation (imgbb)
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

// Get photo by immatriculation → fallback Railway URL
String _getPhotoByMarqueModele(String marque, String modele, String fallback) {
  const Map<String, String> _mm = {
    'Mercedes Classe C': 'https://i.ibb.co/FZmVWK6/vec1.jpg',
    'Toyota RAV4': 'https://i.ibb.co/F4SbDBMM/vec2.jpg',
    'Skoda Fabia': 'https://i.ibb.co/gbw2JtTH/vec3.jpg',
    'Kia Rio': 'https://i.ibb.co/0RJ31jBB/vec4.jpg',
    'Dacia Duster': 'https://i.ibb.co/prkyKtjv/vec5.jpg',
    'Volkswagen Polo': 'https://i.ibb.co/P81vS80/vec6.jpg',
    'Renault Clio': 'https://i.ibb.co/5WBKGTGL/vec7.jpg',
    'SEAT Ibiza': 'https://i.ibb.co/9kNtVZGB/vec8.png',
    'Volkswagen Golf 7': 'https://i.ibb.co/jvRzYcDB/vec9.png',
    'Kia Picanto': 'https://i.ibb.co/hxvysSY4/vec10.png',
    'Hyundai i10': 'https://i.ibb.co/dsfz2VnP/vec11.png',
    'Peugeot 208': 'https://i.ibb.co/35ccmkFY/vec12.jpg',
  };
  return _mm['$marque $modele'] ??
      fallback.replaceFirst('http://127.0.0.1:8000',
          'https://web-production-e6e97.up.railway.app');
}

String _getVehiclePhoto(Vehicle v) =>
    _kVehiclePhotos[v.immatriculation] ??
    v.imageUrl.replaceFirst(
        'http://127.0.0.1:8000', 'https://web-production-e6e97.up.railway.app');

class MyReservationsScreen extends StatefulWidget {
  const MyReservationsScreen({super.key});
  @override
  State<MyReservationsScreen> createState() => _MyReservationsScreenState();
}

class _MyReservationsScreenState extends State<MyReservationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  DateTime _focusedDay = DateTime.now();
  DateTime? _dateDebut;
  DateTime? _dateFin;
  bool _showCalendar = false;
  bool _searching = false;
  List<Vehicle> _vehiclesDisponibles = [];
  bool _hasSearched = false;
  bool _payLoading = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthService>();
      if (auth.isLoggedIn) {
        context.read<ReservationService>().loadReservations();
      }
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _searchVehicles() async {
    if (_dateDebut == null || _dateFin == null) return;
    setState(() {
      _searching = true;
      _hasSearched = true;
    });
    final fmt = (DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final list = await VehicleService.getAvailableVehicles(
        fmt(_dateDebut!), fmt(_dateFin!));
    if (mounted)
      setState(() {
        _vehiclesDisponibles = list;
        _searching = false;
        _showCalendar = false;
      });
  }

  Future<void> _continuerPaiement(Reservation r) async {
    final total = r.prixTotal;
    final acompte = total * 0.10;
    final restant = total - acompte;
    final result = await showDialog<String>(
        context: context,
        builder: (_) =>
            _PaymentDialog(reservation: r, montantRestant: restant));
    if (result == 'paid' && mounted) {
      setState(() => _payLoading = true);
      try {
        await http
            .patch(Uri.parse('${ApiConfig.reservations}${r.id}/'),
                headers: AuthService.authHeaders,
                body: jsonEncode({'statut': 'confirmée'}))
            .timeout(const Duration(seconds: 8));
        await context.read<ReservationService>().loadReservations();
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('✅ Paiement effectué avec succès !'),
              backgroundColor: Color(0xFF16A34A)));
      } catch (_) {
      } finally {
        if (mounted) setState(() => _payLoading = false);
      }
    }
  }

  Color _statusColor(ReservationStatut s) {
    switch (s) {
      case ReservationStatut.confirmee:
        return _kGreen;
      case ReservationStatut.enAttente:
        return _kAmber;
      case ReservationStatut.annulee:
        return _kRed;
      case ReservationStatut.terminee:
        return Colors.grey;
    }
  }

  String _statusLabel(ReservationStatut s) {
    switch (s) {
      case ReservationStatut.confirmee:
        return 'Confirmée';
      case ReservationStatut.enAttente:
        return 'En attente';
      case ReservationStatut.annulee:
        return 'Annulée';
      case ReservationStatut.terminee:
        return 'Terminée';
    }
  }

  int get _jours => (_dateDebut != null && _dateFin != null)
      ? _dateFin!.difference(_dateDebut!).inDays.clamp(1, 999)
      : 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
        backgroundColor: _kBg,
        body: Column(children: [
          Container(
              color: _kNavy,
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.of(context).padding.top + 12, 16, 0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Réservations',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text('Recherchez un véhicule par période',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 12),
                    TabBar(
                        controller: _tab,
                        indicatorColor: Colors.white,
                        labelColor: Colors.white,
                        unselectedLabelColor: Colors.white60,
                        tabs: const [
                          Tab(text: 'Rechercher'),
                          Tab(text: 'Mes réservations')
                        ]),
                  ])),
          Expanded(
              child: TabBarView(controller: _tab, children: [
            _buildSearchTab(),
            _buildMyReservationsTab(auth),
          ])),
        ]));
  }

  Widget _buildSearchTab() {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10)
                  ]),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.search, color: _kNavy, size: 20),
                      SizedBox(width: 8),
                      Text('Choisissez votre période',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                          child: GestureDetector(
                              onTap: () => setState(
                                  () => _showCalendar = !_showCalendar),
                              child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color: _dateDebut != null
                                          ? _kNavy.withValues(alpha: 0.07)
                                          : const Color(0xFFF7F8FA),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: _dateDebut != null
                                              ? _kNavy
                                              : Colors.grey.shade200)),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Départ',
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: _dateDebut != null
                                                    ? _kNavy
                                                    : Colors.grey)),
                                        const SizedBox(height: 4),
                                        Text(
                                            _dateDebut != null
                                                ? DateFormat('dd MMM yyyy')
                                                    .format(_dateDebut!)
                                                : 'Choisir',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: _dateDebut != null
                                                    ? _kNavy
                                                    : Colors.grey)),
                                      ])))),
                      const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(Icons.arrow_forward,
                              color: Colors.grey, size: 18)),
                      Expanded(
                          child: GestureDetector(
                              onTap: () => setState(
                                  () => _showCalendar = !_showCalendar),
                              child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color: _dateFin != null
                                          ? _kNavy.withValues(alpha: 0.07)
                                          : const Color(0xFFF7F8FA),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: _dateFin != null
                                              ? _kNavy
                                              : Colors.grey.shade200)),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Retour',
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: _dateFin != null
                                                    ? _kNavy
                                                    : Colors.grey)),
                                        const SizedBox(height: 4),
                                        Text(
                                            _dateFin != null
                                                ? DateFormat('dd MMM yyyy')
                                                    .format(_dateFin!)
                                                : 'Choisir',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: _dateFin != null
                                                    ? _kNavy
                                                    : Colors.grey)),
                                      ])))),
                    ]),
                    if (_showCalendar) ...[
                      const SizedBox(height: 14),
                      TableCalendar(
                          firstDay: DateTime.now(),
                          lastDay:
                              DateTime.now().add(const Duration(days: 365)),
                          focusedDay: _focusedDay,
                          rangeStartDay: _dateDebut,
                          rangeEndDay: _dateFin,
                          rangeSelectionMode: RangeSelectionMode.toggledOn,
                          calendarFormat: CalendarFormat.month,
                          headerStyle: const HeaderStyle(
                              formatButtonVisible: false,
                              titleCentered: true,
                              titleTextStyle: TextStyle(
                                  fontWeight: FontWeight.bold, color: _kNavy),
                              leftChevronIcon:
                                  Icon(Icons.chevron_left, color: _kNavy),
                              rightChevronIcon:
                                  Icon(Icons.chevron_right, color: _kNavy)),
                          calendarStyle: CalendarStyle(
                              rangeHighlightColor:
                                  _kNavy.withValues(alpha: 0.15),
                              rangeStartDecoration: const BoxDecoration(
                                  color: _kNavy, shape: BoxShape.circle),
                              rangeEndDecoration: const BoxDecoration(
                                  color: _kNavy, shape: BoxShape.circle),
                              todayDecoration: BoxDecoration(
                                  border: Border.all(color: _kNavy),
                                  shape: BoxShape.circle),
                              todayTextStyle: const TextStyle(color: _kNavy)),
                          onRangeSelected: (start, end, focused) {
                            setState(() {
                              _dateDebut = start;
                              _dateFin = end;
                              _focusedDay = focused;
                            });
                          },
                          onPageChanged: (f) => _focusedDay = f),
                    ],
                    if (_dateDebut != null && _dateFin != null) ...[
                      const SizedBox(height: 6),
                      Center(
                          child: Text('$_jours jour(s) sélectionné(s)',
                              style: const TextStyle(
                                  color: _kNavy, fontWeight: FontWeight.w600))),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                            onPressed: (_dateDebut == null ||
                                    _dateFin == null ||
                                    _searching)
                                ? null
                                : _searchVehicles,
                            style: ElevatedButton.styleFrom(
                                backgroundColor: _kNavy,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12))),
                            icon: _searching
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.search, color: Colors.white),
                            label: Text(
                                _searching
                                    ? 'Recherche...'
                                    : 'Voir véhicules disponibles',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)))),
                  ])),
          const SizedBox(height: 20),
          if (_hasSearched) ...[
            Row(children: [
              Text(
                  _vehiclesDisponibles.isEmpty
                      ? 'Aucun véhicule disponible'
                      : '${_vehiclesDisponibles.length} véhicule(s) disponible(s)',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const Spacer(),
              if (_dateDebut != null && _dateFin != null)
                Text(
                    '${DateFormat('dd/MM').format(_dateDebut!)} - ${DateFormat('dd/MM').format(_dateFin!)}',
                    style: const TextStyle(color: _kNavy, fontSize: 12)),
            ]),
            const SizedBox(height: 12),
            if (_vehiclesDisponibles.isEmpty)
              Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14)),
                  child: const Column(children: [
                    Icon(Icons.car_crash, size: 48, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('Aucun véhicule disponible pour ces dates.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey)),
                  ]))
            else
              ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _vehiclesDisponibles.length,
                  itemBuilder: (_, i) => _VehicleResultCard(
                      vehicle: _vehiclesDisponibles[i],
                      dateDebut: _dateDebut!,
                      dateFin: _dateFin!,
                      jours: _jours)),
          ],
        ]));
  }

  Widget _buildMyReservationsTab(AuthService auth) {
    if (!auth.isLoggedIn) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lock_outline, size: 60, color: Colors.grey),
                const SizedBox(height: 16),
                const Text('Connectez-vous pour voir vos réservations',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 15)),
                const SizedBox(height: 24),
                SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: _kNavy,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12))),
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen())),
                        child: const Text('Se connecter',
                            style:
                                TextStyle(color: Colors.white, fontSize: 15)))),
              ])));
    }

    final svc = context.watch<ReservationService>();
    final reservations = svc.all;

    if (svc.isLoading)
      return const Center(child: CircularProgressIndicator(color: _kNavy));

    if (reservations.isEmpty) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.calendar_today, size: 56, color: Colors.grey),
        const SizedBox(height: 12),
        const Text('Aucune réservation pour le moment',
            style: TextStyle(color: Colors.grey, fontSize: 15)),
        const SizedBox(height: 16),
        TextButton(
            onPressed: () => _tab.animateTo(0),
            child: const Text('Rechercher un véhicule',
                style: TextStyle(color: _kNavy))),
      ]));
    }

    return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: reservations.length,
        itemBuilder: (_, i) {
          final r = reservations[i];
          final c = _statusColor(r.statut);
          final acompte = r.prixTotal * 0.10;
          final restant = r.prixTotal - acompte;
          final isPaid = r.acomptePaye;

          // ── Photo: cherche par immatriculation dans la map, sinon Railway URL
          final photoUrl = _getPhotoByMarqueModele(
              r.vehicleMarque, r.vehicleModele, r.vehicleImage);

          return Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: r.statut == ReservationStatut.confirmee
                          ? const Color(0xFF86EFAC)
                          : r.statut == ReservationStatut.annulee
                              ? const Color(0xFFFECACA)
                              : const Color(0xFFDDE3ED),
                      width: 1.5),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8)
                  ]),
              child: Column(children: [
                // Header
                Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                        color: r.statut == ReservationStatut.confirmee
                            ? const Color(0xFFDCFCE7)
                            : r.statut == ReservationStatut.annulee
                                ? const Color(0xFFFEE2E2)
                                : const Color(0xFFFEF9C3),
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(14))),
                    child: Row(children: [
                      Text('Rés. #${r.id}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: _kNavy)),
                      const SizedBox(width: 8),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: c.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(_statusLabel(r.statut),
                              style: TextStyle(
                                  color: c,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold))),
                      const Spacer(),
                      Text(
                          '${DateFormat('dd/MM').format(r.dateDebut)} → ${DateFormat('dd/MM/yyyy').format(r.dateFin)}',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12)),
                    ])),

                // Vehicle + financials
                Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      // ── IMAGE AVEC IMGBB
                      ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(photoUrl,
                              width: 90,
                              height: 68,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                  width: 90,
                                  height: 68,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.directions_car,
                                      color: Colors.grey)))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('${r.vehicleMarque} ${r.vehicleModele}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 14)),
                            const SizedBox(height: 4),
                            Text('${r.nombreJours} jours',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 6),
                            Row(children: [
                              _financialChip(
                                  'Total',
                                  '${r.prixTotal.toStringAsFixed(0)} DT',
                                  _kNavy,
                                  const Color(0xFFEFF4FB)),
                              const SizedBox(width: 6),
                              _financialChip(
                                  'Acompte',
                                  '${acompte.toStringAsFixed(0)} DT',
                                  _kAmber,
                                  const Color(0xFFFEF3DC)),
                            ]),
                            const SizedBox(height: 4),
                            _financialChip(
                                'Restant',
                                '${restant.toStringAsFixed(0)} DT',
                                isPaid ? _kGreen : _kRed,
                                isPaid
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFFEE2E2)),
                          ])),
                    ])),

                // Actions
                Container(
                    decoration: BoxDecoration(
                        border: Border(
                            top: BorderSide(color: Colors.grey.shade100))),
                    child: Row(children: [
                      if ((r.statut == ReservationStatut.confirmee ||
                              r.statut == ReservationStatut.enAttente) &&
                          !isPaid)
                        Expanded(
                            child: TextButton.icon(
                                onPressed: _payLoading
                                    ? null
                                    : () => _continuerPaiement(r),
                                icon: const Icon(Icons.credit_card,
                                    size: 16, color: _kGreen),
                                label: const Text('Payer le reste',
                                    style: TextStyle(
                                        color: _kGreen,
                                        fontWeight: FontWeight.w700)))),
                      if (isPaid)
                        const Expanded(
                            child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_circle,
                                          size: 16, color: _kGreen),
                                      SizedBox(width: 6),
                                      Text('Soldé',
                                          style: TextStyle(
                                              color: _kGreen,
                                              fontWeight: FontWeight.w700)),
                                    ]))),
                      if (r.statut == ReservationStatut.enAttente ||
                          r.statut == ReservationStatut.confirmee)
                        Expanded(
                            child: TextButton.icon(
                                onPressed: () async {
                                  final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (_) => AlertDialog(
                                              shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          16)),
                                              title: const Text(
                                                  'Annuler la réservation'),
                                              content: const Text(
                                                  'Voulez-vous annuler cette réservation ?'),
                                              actions: [
                                                TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            context, false),
                                                    child: const Text('Non')),
                                                TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            context, true),
                                                    child: const Text(
                                                        'Oui, annuler',
                                                        style: TextStyle(
                                                            color:
                                                                Colors.red))),
                                              ]));
                                  if (ok == true && mounted) {
                                    context
                                        .read<ReservationService>()
                                        .cancel(r.id);
                                  }
                                },
                                icon: const Icon(Icons.cancel_outlined,
                                    size: 16, color: Colors.red),
                                label: const Text('Annuler',
                                    style: TextStyle(color: Colors.red)))),
                    ])),
              ]));
        });
  }

  Widget _financialChip(String label, String value, Color color, Color bg) =>
      Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('$label: ',
                style: TextStyle(
                    fontSize: 10, color: color, fontWeight: FontWeight.w600)),
            Text(value,
                style: TextStyle(
                    fontSize: 11, color: color, fontWeight: FontWeight.w800)),
          ]));
}

// ── Payment dialog (inchangé)
class _PaymentDialog extends StatefulWidget {
  final Reservation reservation;
  final double montantRestant;
  const _PaymentDialog(
      {required this.reservation, required this.montantRestant});
  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _numCtrl = TextEditingController();
  final _expCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();
  bool _loading = false;

  String get _digits => _numCtrl.text.replaceAll(' ', '');
  bool get _cardOk => _digits.length == 16;

  @override
  void dispose() {
    _numCtrl.dispose();
    _expCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (!_cardOk) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Numéro de carte invalide'),
          backgroundColor: Colors.red));
      return;
    }
    setState(() => _loading = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) Navigator.pop(context, 'paid');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [
          Icon(Icons.credit_card, color: _kNavy),
          SizedBox(width: 8),
          Text('Payer le restant',
              style: TextStyle(color: _kNavy, fontSize: 16)),
        ]),
        content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    const Text('Montant à payer',
                        style: TextStyle(color: Colors.grey, fontSize: 12)),
                    Text('${widget.montantRestant.toStringAsFixed(2)} DT',
                        style: const TextStyle(
                            color: _kGreen,
                            fontSize: 28,
                            fontWeight: FontWeight.w800)),
                    Text(
                        'Rés. #${widget.reservation.id} — ${widget.reservation.vehicleMarque} ${widget.reservation.vehicleModele}',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 11),
                        textAlign: TextAlign.center),
                  ])),
              const SizedBox(height: 16),
              const Text('Carte bancaire',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _kNavy,
                      fontSize: 13)),
              const SizedBox(height: 8),
              TextField(
                  controller: _numCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 19,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                      hintText: '0000 0000 0000 0000',
                      counterText: '',
                      prefixIcon: const Icon(Icons.credit_card,
                          color: _kNavy, size: 18),
                      suffixIcon: _digits.length == 16
                          ? const Icon(Icons.check_circle,
                              color: _kGreen, size: 18)
                          : null,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: _kNavy)))),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: _expCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 5,
                        decoration: InputDecoration(
                            hintText: 'MM/AA',
                            counterText: '',
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10)),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: _kNavy))))),
                const SizedBox(width: 10),
                Expanded(
                    child: TextField(
                        controller: _cvvCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 3,
                        obscureText: true,
                        decoration: InputDecoration(
                            hintText: 'CVV',
                            counterText: '',
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10)),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: _kNavy))))),
              ]),
            ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text('Annuler', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
              onPressed: _loading ? null : _pay,
              style: ElevatedButton.styleFrom(
                  backgroundColor: _kNavy,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text('Payer ${widget.montantRestant.toStringAsFixed(0)} DT',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold))),
        ]);
  }
}

// ── Vehicle result card — avec imgbb
class _VehicleResultCard extends StatelessWidget {
  final Vehicle vehicle;
  final DateTime dateDebut;
  final DateTime dateFin;
  final int jours;
  const _VehicleResultCard(
      {required this.vehicle,
      required this.dateDebut,
      required this.dateFin,
      required this.jours});

  @override
  Widget build(BuildContext context) {
    final total = jours * vehicle.prixJournalier;
    return Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06), blurRadius: 10)
            ]),
        child: Column(children: [
          ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: Image.network(
                  _getVehiclePhoto(vehicle), // ← imgbb par immatriculation
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                      height: 150,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.directions_car,
                          size: 50, color: Colors.grey)))),
          Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('${vehicle.marque} ${vehicle.modele}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(vehicle.carrosserie,
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                          ])),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(20),
                              border:
                                  Border.all(color: const Color(0xFF16A34A))),
                          child: const Text('Disponible',
                              style: TextStyle(
                                  color: Color(0xFF16A34A),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold))),
                    ]),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Row(children: [
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${vehicle.prixJournalier.toStringAsFixed(0)} DT/jour',
                                style: const TextStyle(
                                    color: _kNavy,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16)),
                            Text(
                                'Total $jours j : ${total.toStringAsFixed(0)} DT',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                          ]),
                      const Spacer(),
                      ElevatedButton(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => ReservationScreen(
                                      vehicle: vehicle,
                                      initialDateDebut: dateDebut,
                                      initialDateFin: dateFin))),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: _kNavy,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 10),
                              elevation: 0),
                          child: const Text('Réserver',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold))),
                    ]),
                  ])),
        ]));
  }
}
