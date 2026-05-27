import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../models/vehicle.dart';
import '../../services/reservation_service.dart';
import '../../services/auth_service.dart';
import 'auth/login_screen.dart';
import 'reservations/payment_screen.dart';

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

String _getPhoto(Vehicle v) =>
    _kVehiclePhotos[v.immatriculation] ??
    v.imageUrl.replaceFirst(
        'http://127.0.0.1:8000', 'https://web-production-e6e97.up.railway.app');

// ══════════════════════════════════════════
// COEFFICIENT SAISONNIER (comme app Web)
// ══════════════════════════════════════════
double _coefSaisonnier(DateTime date) {
  final m = date.month;
  if (m >= 6 && m <= 8) return 1.30; // Été : +30%
  if (m == 12 || m == 1) return 1.20; // Hiver/fêtes : +20%
  if (m >= 3 && m <= 5) return 1.10; // Printemps : +10%
  return 1.0; // Automne : prix normal
}

String _saisonLabel(DateTime date) {
  final m = date.month;
  if (m >= 6 && m <= 8) return '🌞 Saison estivale (+30%)';
  if (m == 12 || m == 1) return '❄️ Période de fêtes (+20%)';
  if (m >= 3 && m <= 5) return '🌸 Printemps (+10%)';
  return '🍂 Tarif normal';
}

// Prix total avec coefficient (moyenne des coefs sur la période)
double _prixAvecCoef(DateTime debut, DateTime fin, double prixJour) {
  if (debut.isAfter(fin)) return 0;
  double total = 0;
  DateTime cur = debut;
  while (!cur.isAfter(fin)) {
    total += prixJour * _coefSaisonnier(cur);
    cur = cur.add(const Duration(days: 1));
  }
  return total;
}

class ReservationScreen extends StatefulWidget {
  final Vehicle vehicle;
  final DateTime? initialDateDebut; // ← reçues depuis Rechercher
  final DateTime? initialDateFin;
  const ReservationScreen({
    super.key,
    required this.vehicle,
    this.initialDateDebut,
    this.initialDateFin,
  });
  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  late DateTime _focusedDay;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  final RangeSelectionMode _rangeMode = RangeSelectionMode.toggledOn;

  @override
  void initState() {
    super.initState();
    // ── Si dates passées depuis Rechercher, les pré-sélectionner
    _rangeStart = widget.initialDateDebut;
    _rangeEnd = widget.initialDateFin;
    _focusedDay = widget.initialDateDebut ?? DateTime.now();
  }

  int get _jours {
    if (_rangeStart == null || _rangeEnd == null) return 0;
    final j = _rangeEnd!.difference(_rangeStart!).inDays;
    return j < 1 ? 1 : j;
  }

  double get _total => _rangeStart != null && _rangeEnd != null
      ? _prixAvecCoef(_rangeStart!, _rangeEnd!, widget.vehicle.prixJournalier)
      : 0;

  bool _isBooked(DateTime day) {
    final booked =
        context.read<ReservationService>().bookedDates(widget.vehicle.id);
    return booked.any(
        (d) => d.year == day.year && d.month == day.month && d.day == day.day);
  }

  // ── Validation: les dates doivent être dans la période de recherche si fournie
  bool _isDateValide(DateTime day) {
    if (widget.initialDateDebut != null && widget.initialDateFin != null) {
      final d = DateTime(day.year, day.month, day.day);
      final debut = DateTime(widget.initialDateDebut!.year,
          widget.initialDateDebut!.month, widget.initialDateDebut!.day);
      final fin = DateTime(widget.initialDateFin!.year,
          widget.initialDateFin!.month, widget.initialDateFin!.day);
      if (d.isBefore(debut) || d.isAfter(fin)) return false;
    }
    if (_isBooked(day)) return false;
    // Pas de date passée
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    if (DateTime(day.year, day.month, day.day).isBefore(today)) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vehicle;
    final coef = _rangeStart != null ? _coefSaisonnier(_rangeStart!) : 1.0;
    final saisonTxt = _rangeStart != null ? _saisonLabel(_rangeStart!) : '';
    final hasInitialPeriod =
        widget.initialDateDebut != null && widget.initialDateFin != null;

    return Scaffold(
        backgroundColor: const Color(0xFFF5F6FA),
        appBar: AppBar(
            backgroundColor: const Color(0xFF1B3A6B),
            foregroundColor: Colors.white,
            title: Text('Réserver — ${v.marque} ${v.modele}'),
            elevation: 0),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ── Carte véhicule
              _VehicleCard(vehicle: v),
              const SizedBox(height: 16),

              // ── Info période de recherche (si fournie)
              if (hasInitialPeriod)
                Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                        color: const Color(0xFFEFF4FB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFF1B3A6B)
                                .withValues(alpha: 0.3))),
                    child: Row(children: [
                      const Icon(Icons.lock_clock,
                          color: Color(0xFF1B3A6B), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(
                              'Période disponible : ${DateFormat('dd/MM/yyyy').format(widget.initialDateDebut!)} → ${DateFormat('dd/MM/yyyy').format(widget.initialDateFin!)}. Vous ne pouvez réserver qu\'entre ces dates.',
                              style: const TextStyle(
                                  color: Color(0xFF1B3A6B), fontSize: 12))),
                    ])),

              // ── Titre calendrier
              Row(children: [
                Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        color: const Color(0xFF1B3A6B).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.calendar_month,
                        color: Color(0xFF1B3A6B), size: 20)),
                const SizedBox(width: 10),
                const Text('Choisissez vos dates',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 6),
              Text(
                  hasInitialPeriod
                      ? 'Sélectionnez dans la période disponible ci-dessus'
                      : 'Sélectionnez la date de début puis la date de fin',
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 12),

              // ── Calendrier
              Container(
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 12)
                      ]),
                  child: TableCalendar(
                      locale: 'fr_FR',
                      firstDay: widget.initialDateDebut ?? DateTime.now(),
                      lastDay: widget.initialDateFin ??
                          DateTime.now().add(const Duration(days: 365)),
                      focusedDay: _focusedDay,
                      rangeStartDay: _rangeStart,
                      rangeEndDay: _rangeEnd,
                      rangeSelectionMode: _rangeMode,
                      calendarFormat: CalendarFormat.month,
                      headerStyle: const HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                          titleTextStyle: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B3A6B)),
                          leftChevronIcon: Icon(Icons.chevron_left,
                              color: Color(0xFF1B3A6B)),
                          rightChevronIcon: Icon(Icons.chevron_right,
                              color: Color(0xFF1B3A6B))),
                      calendarStyle: CalendarStyle(
                          rangeHighlightColor:
                              const Color(0xFF1B3A6B).withValues(alpha: 0.15),
                          rangeStartDecoration: const BoxDecoration(
                              color: Color(0xFF1B3A6B), shape: BoxShape.circle),
                          rangeEndDecoration: const BoxDecoration(
                              color: Color(0xFF1B3A6B), shape: BoxShape.circle),
                          todayDecoration: BoxDecoration(
                              border:
                                  Border.all(color: const Color(0xFF1B3A6B)),
                              shape: BoxShape.circle),
                          todayTextStyle:
                              const TextStyle(color: Color(0xFF1B3A6B)),
                          disabledTextStyle:
                              const TextStyle(color: Colors.red)),
                      enabledDayPredicate: _isDateValide,
                      onRangeSelected: (start, end, focused) {
                        setState(() {
                          _rangeStart = start;
                          _rangeEnd = end;
                          _focusedDay = focused;
                        });
                      },
                      onPageChanged: (f) => _focusedDay = f)),
              const SizedBox(height: 10),

              // ── Légende
              Row(children: [
                _LegendDot(
                    color: const Color(0xFF1B3A6B), label: 'Sélectionné'),
                const SizedBox(width: 16),
                _LegendDot(color: Colors.red.shade300, label: 'Indisponible'),
                const SizedBox(width: 16),
                _LegendDot(color: Colors.grey.shade300, label: 'Disponible'),
              ]),

              // ── Coefficient saisonnier
              if (_rangeStart != null) ...[
                const SizedBox(height: 14),
                Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: coef > 1.0
                            ? Colors.orange.shade50
                            : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: coef > 1.0
                                ? Colors.orange.shade200
                                : Colors.green.shade200)),
                    child: Row(children: [
                      Text(coef > 1.0 ? '🌟' : '✅',
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(saisonTxt,
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: coef > 1.0
                                        ? Colors.orange.shade800
                                        : Colors.green.shade800)),
                            Text(
                                'Le prix varie selon la saison de réservation.',
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 11)),
                          ])),
                    ])),
              ],

              // ── Résumé prix
              if (_jours > 0) ...[
                const SizedBox(height: 14),
                _PriceSummary(
                    jours: _jours,
                    prixJour: v.prixJournalier,
                    total: _total,
                    rangeStart: _rangeStart!,
                    rangeEnd: _rangeEnd!),
              ],
              const SizedBox(height: 100),
            ])),
        bottomNavigationBar: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            decoration: BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, -3))
            ]),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (_rangeStart != null && _rangeEnd != null)
                Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                              '${DateFormat('dd/MM').format(_rangeStart!)} → ${DateFormat('dd/MM').format(_rangeEnd!)}',
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 13)),
                          Text('${_total.toStringAsFixed(0)} DT total',
                              style: const TextStyle(
                                  color: Color(0xFF1B3A6B),
                                  fontWeight: FontWeight.bold)),
                        ])),
              SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                      onPressed: _jours == 0
                          ? null
                          : () {
                              final auth = context.read<AuthService>();
                              if (!auth.isLoggedIn) {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const LoginScreen()));
                                return;
                              }
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => PaymentScreen(
                                          vehicle: widget.vehicle,
                                          dateDebut: _rangeStart!,
                                          dateFin: _rangeEnd!,
                                          prixTotal: _total)));
                            },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: _jours > 0
                              ? const Color(0xFF1B3A6B)
                              : Colors.grey.shade300,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      child: Text(
                          _jours > 0
                              ? 'Confirmer les dates ($_jours j) — ${_total.toStringAsFixed(0)} DT'
                              : 'Sélectionnez des dates',
                          style: TextStyle(
                              color: _jours > 0 ? Colors.white : Colors.grey,
                              fontSize: 14,
                              fontWeight: FontWeight.bold)))),
            ])));
  }
}

// ══════════════════════════════════════════
// WIDGETS
// ══════════════════════════════════════════
class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]);
}

class _PriceSummary extends StatelessWidget {
  final int jours;
  final double prixJour;
  final double total;
  final DateTime rangeStart;
  final DateTime rangeEnd;
  const _PriceSummary(
      {required this.jours,
      required this.prixJour,
      required this.total,
      required this.rangeStart,
      required this.rangeEnd});

  double get _acompte => total * 0.10;

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xFF1B3A6B).withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: const Color(0xFF1B3A6B).withValues(alpha: 0.15))),
      child: Column(children: [
        _row('Prix de base/jour', '${prixJour.toStringAsFixed(0)} DT'),
        _row('Nombre de jours', '$jours jours'),
        const Divider(height: 20),
        _row('Total avec saison', '${total.toStringAsFixed(0)} DT',
            bold: true, color: const Color(0xFF1B3A6B)),
        const SizedBox(height: 6),
        _row('Acompte (10%)', '${_acompte.toStringAsFixed(0)} DT',
            color: Colors.orange.shade700),
        _row('Reste à payer', '${(total - _acompte).toStringAsFixed(0)} DT',
            color: Colors.grey),
      ]));

  Widget _row(String label, String value, {bool bold = false, Color? color}) =>
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(label,
                style: TextStyle(color: color ?? Colors.black54, fontSize: 13)),
            Text(value,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                    color: color ?? Colors.black87,
                    fontSize: bold ? 16 : 13)),
          ]));
}

class _VehicleCard extends StatelessWidget {
  final Vehicle vehicle;
  const _VehicleCard({required this.vehicle});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)
          ]),
      child: Row(children: [
        ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(_getPhoto(vehicle),
                width: 90,
                height: 68,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    width: 90,
                    height: 68,
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.directions_car)))),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${vehicle.marque} ${vehicle.modele}',
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text(vehicle.carrosserie,
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 6),
          Text('${vehicle.prixJournalier.toStringAsFixed(0)} DT/jour (base)',
              style: const TextStyle(
                  color: Color(0xFF1B3A6B), fontWeight: FontWeight.bold)),
        ])),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: vehicle.statut == 'disponible'
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: vehicle.statut == 'disponible'
                        ? Colors.green
                        : Colors.red)),
            child: Text(vehicle.statut == 'disponible' ? 'Dispo' : 'Loué',
                style: TextStyle(
                    color: vehicle.statut == 'disponible'
                        ? Colors.green
                        : Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.bold))),
      ]));
}
