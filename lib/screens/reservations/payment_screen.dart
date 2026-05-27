import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../models/vehicle.dart';
import '../../models/reservation.dart';
import '../../services/reservation_service.dart';
import '../../services/notification_service.dart';
import '../../services/auth_service.dart';
import '../../config/api_config.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

const _kPrimary = Color(0xFF1B3C53);
const _kBg = Color(0xFFF5F7FA);

const _toutesLesHeures = [
  '08:00',
  '08:30',
  '09:00',
  '09:30',
  '10:00',
  '10:30',
  '11:00',
  '11:30',
  '14:00',
  '14:30',
  '15:00',
  '15:30',
  '16:00',
  '16:30',
  '17:00',
  '17:30',
  '18:00',
];

const _kMinDecalage = 20;

bool _isHeureBloquee(String heure, List<String> occupes) {
  final parts = heure.split(':');
  final dt = DateTime(2000, 1, 1, int.parse(parts[0]), int.parse(parts[1]));
  for (final occ in occupes) {
    final op = occ.split(':');
    final oDt = DateTime(2000, 1, 1, int.parse(op[0]), int.parse(op[1]));
    if (dt.difference(oDt).inMinutes.abs() < _kMinDecalage) return true;
  }
  return false;
}

Future<List<String>> _getRdvOccupes(DateTime date) async {
  try {
    final res = await http
        .get(Uri.parse(ApiConfig.reservations),
            headers: AuthService.authHeaders)
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return [];
    final List data = jsonDecode(res.body);
    final List<String> occupes = [];
    for (final r in data) {
      final rdv = r['rdv_especes'];
      if (rdv == null) continue;
      final rdvDt = DateTime.tryParse(rdv);
      if (rdvDt == null) continue;
      if (rdvDt.year == date.year &&
          rdvDt.month == date.month &&
          rdvDt.day == date.day) {
        occupes.add(
            '${rdvDt.hour.toString().padLeft(2, '0')}:${rdvDt.minute.toString().padLeft(2, '0')}');
      }
    }
    return occupes;
  } catch (_) {
    return [];
  }
}

const _kAcompteRules = [
  {'min': 1, 'max': 3, 'pct': 20, 'label': '1–3 jours'},
  {'min': 4, 'max': 7, 'pct': 30, 'label': '4–7 jours'},
  {'min': 8, 'max': 14, 'pct': 40, 'label': '8–14 jours'},
  {'min': 15, 'max': 999, 'pct': 50, 'label': '15+ jours'},
];

Map<String, dynamic> _getAcompteRule(int days) {
  for (final r in _kAcompteRules) {
    if (days >= (r['min'] as int) && days <= (r['max'] as int)) return r;
  }
  return _kAcompteRules.last;
}

double _getPrixSaison(Vehicle v, DateTime dateDebut) {
  final mois = dateDebut.month;
  if (mois == 7 || mois == 8) return v.prixJournalier * 1.5;
  if (mois == 6 || mois == 9) return v.prixJournalier * 1.25;
  return v.prixJournalier;
}

String? _getSaisonLabel(DateTime dateDebut) {
  final mois = dateDebut.month;
  if (mois == 7 || mois == 8) return '🌞 Très haute saison — Juil/Août (+50%)';
  if (mois == 6 || mois == 9) return '☀️ Haute saison — Juin/Sep (+25%)';
  return null;
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 16) return old;
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final str = buffer.toString();
    return TextEditingValue(
        text: str, selection: TextSelection.collapsed(offset: str.length));
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue next) {
    final digits = next.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 4) return old;
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i == 2) buffer.write('/');
      buffer.write(digits[i]);
    }
    final str = buffer.toString();
    return TextEditingValue(
        text: str, selection: TextSelection.collapsed(offset: str.length));
  }
}

class PaymentScreen extends StatefulWidget {
  final Vehicle vehicle;
  final DateTime dateDebut;
  final DateTime dateFin;
  final double prixTotal;
  const PaymentScreen(
      {super.key,
      required this.vehicle,
      required this.dateDebut,
      required this.dateFin,
      required this.prixTotal});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  ModePaiement _mode = ModePaiement.carteEnLigne;
  bool _payerTotal = false;
  bool _loading = false;
  late DateTime _rdvDate;
  String _rdvHeure = '09:00';
  List<String> _rdvOccupes = [];
  bool _rdvLoading = false;

  final _numCtrl = TextEditingController();
  final _expCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();
  final _nomCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _adresseCtrl = TextEditingController();
  final _codePostalCtrl = TextEditingController();
  final _villeCtrl = TextEditingController();
  String _pays = 'Tunisie';
  bool _cardTouched = false;

  @override
  void initState() {
    super.initState();
    // ── RDV initialisé à la veille du début de réservation
    final veilleDebut = DateTime(
            widget.dateDebut.year, widget.dateDebut.month, widget.dateDebut.day)
        .subtract(const Duration(days: 1));
    final today =
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    _rdvDate = veilleDebut.isBefore(today) ? today : veilleDebut;
    _chargerRdvOccupes(_rdvDate);
  }

  @override
  void dispose() {
    _numCtrl.dispose();
    _expCtrl.dispose();
    _cvvCtrl.dispose();
    _nomCtrl.dispose();
    _emailCtrl.dispose();
    _adresseCtrl.dispose();
    _codePostalCtrl.dispose();
    _villeCtrl.dispose();
    super.dispose();
  }

  Future<void> _chargerRdvOccupes(DateTime date) async {
    setState(() => _rdvLoading = true);
    final occupes = await _getRdvOccupes(date);
    if (!mounted) return;
    setState(() {
      _rdvOccupes = occupes;
      _rdvLoading = false;
      if (_isHeureBloquee(_rdvHeure, _rdvOccupes)) {
        final libres = _toutesLesHeures
            .where((h) => !_isHeureBloquee(h, _rdvOccupes))
            .toList();
        if (libres.isNotEmpty) _rdvHeure = libres.first;
      }
    });
  }

  // ── Veille du début de réservation (date max pour RDV)
  DateTime get _veilleDebut => DateTime(
          widget.dateDebut.year, widget.dateDebut.month, widget.dateDebut.day)
      .subtract(const Duration(days: 1));
  DateTime get _today =>
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  DateTime get _rdvLastDate =>
      _veilleDebut.isBefore(_today) ? _today : _veilleDebut;

  int get _jours =>
      widget.dateFin.difference(widget.dateDebut).inDays.clamp(1, 999);
  Map<String, dynamic> get _rule => _getAcompteRule(_jours);
  double get _acompte => double.parse(
      (widget.prixTotal * (_rule['pct'] as int) / 100).toStringAsFixed(2));
  double get _montantAPayer => _payerTotal ? widget.prixTotal : _acompte;
  double get _resteAPayer => widget.prixTotal - _acompte;
  double get _prixSaison => _getPrixSaison(widget.vehicle, widget.dateDebut);

  String get _cardDigits => _numCtrl.text.replaceAll(' ', '');
  bool get _cardValid {
    if (_cardDigits.length != 16) return false;
    int sum = 0;
    bool alt = false;
    for (int i = _cardDigits.length - 1; i >= 0; i--) {
      int n = int.parse(_cardDigits[i]);
      if (alt) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alt = !alt;
    }
    return sum % 10 == 0;
  }

  bool get _expiryValid {
    final parts = _expCtrl.text.split('/');
    if (parts.length != 2) return false;
    final month = int.tryParse(parts[0]);
    final year = int.tryParse(parts[1]);
    if (month == null || year == null) return false;
    if (month < 1 || month > 12) return false;
    return DateTime(2000 + year, month + 1).isAfter(DateTime.now());
  }

  bool get _cvvValid => _cvvCtrl.text.length >= 3;

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  List<String> get _heuresLibres =>
      _toutesLesHeures.where((h) => !_isHeureBloquee(h, _rdvOccupes)).toList();

  @override
  Widget build(BuildContext context) {
    final saisonLabel = _getSaisonLabel(widget.dateDebut);
    return Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
            backgroundColor: _kPrimary,
            foregroundColor: Colors.white,
            title: const Text('Paiement',
                style: TextStyle(fontWeight: FontWeight.bold)),
            elevation: 0),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ── Saison badge
              if (saisonLabel != null) ...[
                Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        color: widget.dateDebut.month == 7 ||
                                widget.dateDebut.month == 8
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFFEF3DC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: widget.dateDebut.month == 7 ||
                                    widget.dateDebut.month == 8
                                ? Colors.red.shade300
                                : Colors.orange.shade300)),
                    child: Text(saisonLabel,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: widget.dateDebut.month == 7 ||
                                    widget.dateDebut.month == 8
                                ? Colors.red.shade700
                                : Colors.orange.shade700))),
                const SizedBox(height: 12),
              ],

              // ── Recap
              _card('Récapitulatif', Icons.receipt_outlined,
                  child: Row(children: [
                    ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(widget.vehicle.imageUrl,
                            width: 80,
                            height: 64,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                                width: 80,
                                height: 64,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.directions_car)))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(
                              '${widget.vehicle.marque} ${widget.vehicle.modele}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: _kPrimary)),
                          const SizedBox(height: 4),
                          Text(
                              '${_fmt(widget.dateDebut)} → ${_fmt(widget.dateFin)}',
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 12)),
                          Text(
                              '$_jours jours × ${_prixSaison.toStringAsFixed(0)} DT/j',
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 12)),
                        ])),
                    Text('${widget.prixTotal.toStringAsFixed(0)} DT',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: _kPrimary)),
                  ])),
              const SizedBox(height: 14),

              // ── Acompte
              _card('Montant à payer', Icons.payments_outlined,
                  child: Column(children: [
                    Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                            color: const Color(0xFFEFF4FB),
                            borderRadius: BorderRadius.circular(8)),
                        child: Text(
                            '${_rule['pct']}% acompte requis pour ${_rule['label']}',
                            style: const TextStyle(
                                fontSize: 11.5,
                                color: _kPrimary,
                                fontWeight: FontWeight.w600))),
                    _radioRow(
                        title:
                            'Acompte ${_rule['pct']}% — ${_acompte.toStringAsFixed(0)} DT',
                        subtitle:
                            'Reste ${_resteAPayer.toStringAsFixed(0)} DT à payer lors de la prise en charge',
                        selected: !_payerTotal,
                        onTap: () => setState(() => _payerTotal = false)),
                    const SizedBox(height: 8),
                    _radioRow(
                        title:
                            'Paiement total — ${widget.prixTotal.toStringAsFixed(0)} DT',
                        subtitle: 'Payer la totalité maintenant',
                        selected: _payerTotal,
                        onTap: () => setState(() => _payerTotal = true)),
                  ])),
              const SizedBox(height: 14),

              // ── Mode paiement
              _card('Mode de paiement', Icons.credit_card_outlined,
                  child: Column(children: [
                    _modeTile(
                        ModePaiement.carteEnLigne,
                        Icons.credit_card,
                        'Carte bancaire / Poste',
                        'Payer ${_montantAPayer.toStringAsFixed(0)} DT en ligne',
                        badge: 'Recommandé'),
                    const SizedBox(height: 8),
                    _modeTile(
                        ModePaiement.especesRdv,
                        Icons.account_balance_wallet_outlined,
                        'Espèces au bureau',
                        'Fixer un RDV pour payer en espèces'),
                  ])),
              const SizedBox(height: 14),

              // ── Carte
              if (_mode == ModePaiement.carteEnLigne) ...[
                _card('Informations carte', Icons.credit_card,
                    child: Column(children: [
                      _tfCard(_numCtrl, 'Numéro de carte (16 chiffres)',
                          Icons.credit_card,
                          inputFormatters: [_CardNumberFormatter()],
                          maxLength: 19,
                          valid: _cardTouched ? _cardValid : null,
                          errorText: _cardTouched && !_cardValid
                              ? (_cardDigits.isEmpty
                                  ? 'Numéro requis'
                                  : _cardDigits.length < 16
                                      ? 'Numéro incomplet (${_cardDigits.length}/16)'
                                      : 'Numéro invalide')
                              : null,
                          onChanged: (_) =>
                              setState(() => _cardTouched = true)),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                            child: _tfCard(_expCtrl, 'MM/AA',
                                Icons.calendar_today_outlined,
                                inputFormatters: [_ExpiryFormatter()],
                                maxLength: 5,
                                valid: _expCtrl.text.length == 5
                                    ? _expiryValid
                                    : null,
                                errorText:
                                    _expCtrl.text.length == 5 && !_expiryValid
                                        ? 'Date expirée'
                                        : null,
                                onChanged: (_) => setState(() {}))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _tfCard(_cvvCtrl, 'CVV (3 chiffres)',
                                Icons.lock_outline,
                                maxLength: 3,
                                valid:
                                    _cvvCtrl.text.isNotEmpty ? _cvvValid : null,
                                errorText:
                                    _cvvCtrl.text.isNotEmpty && !_cvvValid
                                        ? 'CVV invalide'
                                        : null,
                                onChanged: (_) => setState(() {}))),
                      ]),
                      const SizedBox(height: 10),
                      Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8)),
                          child: Row(children: [
                            Icon(Icons.info_outline,
                                color: Colors.blue.shade700, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(
                                    _payerTotal
                                        ? 'Montant total ${widget.prixTotal.toStringAsFixed(0)} DT sera débité.'
                                        : 'Acompte ${_acompte.toStringAsFixed(0)} DT (${_rule['pct']}%) sera débité. Reste ${_resteAPayer.toStringAsFixed(0)} DT à la prise en charge.',
                                    style: TextStyle(
                                        color: Colors.blue.shade700,
                                        fontSize: 12))),
                          ])),
                    ])),
                const SizedBox(height: 14),
                _card('Adresse de facturation', Icons.location_on_outlined,
                    child: Column(children: [
                      _tf(_nomCtrl, 'Nom complet', Icons.person_outline),
                      const SizedBox(height: 10),
                      _tf(_emailCtrl, 'Adresse email', Icons.email_outlined,
                          type: TextInputType.emailAddress),
                      const SizedBox(height: 10),
                      Container(
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300)),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                  value: _pays,
                                  isExpanded: true,
                                  items: [
                                    'Tunisie',
                                    'France',
                                    'Algerie',
                                    'Maroc',
                                    'Autre'
                                  ]
                                      .map((p) => DropdownMenuItem(
                                          value: p,
                                          child: Row(children: [
                                            const Icon(Icons.flag_outlined,
                                                size: 16, color: _kPrimary),
                                            const SizedBox(width: 8),
                                            Text(p,
                                                style: const TextStyle(
                                                    fontSize: 13)),
                                          ])))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _pays = v ?? 'Tunisie')))),
                      const SizedBox(height: 10),
                      _tf(_adresseCtrl, 'Adresse', Icons.home_outlined),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                            child: _tf(_codePostalCtrl, 'Code postal',
                                Icons.markunread_mailbox_outlined,
                                type: TextInputType.number)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _tf(_villeCtrl, 'Ville',
                                Icons.location_city_outlined)),
                      ]),
                      const SizedBox(height: 10),
                      Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green.shade200)),
                          child: Row(children: [
                            Icon(Icons.security,
                                color: Colors.green.shade700, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text('Paiement sécurisé SSL 256-bit.',
                                    style: TextStyle(
                                        color: Colors.green.shade700,
                                        fontSize: 11))),
                          ])),
                    ])),
              ] else ...[
                // ── RDV
                _card('Fixer un rendez-vous', Icons.event_outlined,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Alerte : RDV doit être AVANT le début
                          Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.blue.shade200)),
                              child: Row(children: [
                                Icon(Icons.info_outline,
                                    color: Colors.blue.shade700, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                    child: Text(
                                        'Le RDV doit etre AVANT le debut de votre reservation (${_fmt(widget.dateDebut)}). Date max autorisee : ${_fmt(_veilleDebut)}.',
                                        style: TextStyle(
                                            color: Colors.blue.shade700,
                                            fontSize: 12))),
                              ])),

                          Row(children: [
                            // Sélecteur date
                            Expanded(
                                child: GestureDetector(
                                    onTap: () async {
                                      final initDate =
                                          _rdvDate.isAfter(_rdvLastDate)
                                              ? _rdvLastDate
                                              : _rdvDate;
                                      final d = await showDatePicker(
                                          context: context,
                                          initialDate: initDate,
                                          firstDate: _today,
                                          // ✅ FIX: lastDate = veille du début de réservation
                                          lastDate: _rdvLastDate);
                                      if (d != null) {
                                        setState(() => _rdvDate = d);
                                        await _chargerRdvOccupes(d);
                                      }
                                    },
                                    child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: Colors.grey.shade300)),
                                        child: Row(children: [
                                          const Icon(Icons.calendar_today,
                                              size: 16, color: _kPrimary),
                                          const SizedBox(width: 8),
                                          Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text('Date RDV',
                                                    style: TextStyle(
                                                        fontSize: 10,
                                                        color: Colors.grey)),
                                                Text(_fmt(_rdvDate),
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: 13)),
                                              ]),
                                        ])))),
                            const SizedBox(width: 10),
                            // Sélecteur heure
                            Expanded(
                                child: _rdvLoading
                                    ? Container(
                                        height: 52,
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: Colors.grey.shade300)),
                                        child: const Center(
                                            child: SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: _kPrimary))))
                                    : Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: Colors.grey.shade300)),
                                        child: DropdownButtonHideUnderline(
                                            child: DropdownButton<String>(
                                                value: _isHeureBloquee(
                                                        _rdvHeure, _rdvOccupes)
                                                    ? null
                                                    : _rdvHeure,
                                                isDense: true,
                                                isExpanded: true,
                                                hint: const Text(
                                                    'Choisir heure',
                                                    style: TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.grey)),
                                                items:
                                                    _toutesLesHeures.map((h) {
                                                  final bloque =
                                                      _isHeureBloquee(
                                                          h, _rdvOccupes);
                                                  return DropdownMenuItem<
                                                          String>(
                                                      value: bloque ? null : h,
                                                      enabled: !bloque,
                                                      child: Row(children: [
                                                        Icon(
                                                            bloque
                                                                ? Icons.block
                                                                : Icons
                                                                    .access_time,
                                                            size: 14,
                                                            color: bloque
                                                                ? Colors.red
                                                                    .shade300
                                                                : Colors.grey),
                                                        const SizedBox(
                                                            width: 6),
                                                        Text(h,
                                                            style: TextStyle(
                                                                fontSize: 13,
                                                                color: bloque
                                                                    ? Colors.red
                                                                        .shade300
                                                                    : Colors
                                                                        .black87,
                                                                decoration: bloque
                                                                    ? TextDecoration
                                                                        .lineThrough
                                                                    : null)),
                                                        if (bloque) ...[
                                                          const SizedBox(
                                                              width: 4),
                                                          Text(
                                                              '±${_kMinDecalage}min',
                                                              style: TextStyle(
                                                                  fontSize: 9,
                                                                  color: Colors
                                                                      .red
                                                                      .shade300)),
                                                        ],
                                                      ]));
                                                }).toList(),
                                                onChanged: (v) {
                                                  if (v != null)
                                                    setState(
                                                        () => _rdvHeure = v);
                                                })))),
                          ]),
                          const SizedBox(height: 10),

                          if (_rdvOccupes.isNotEmpty)
                            Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                        Border.all(color: Colors.red.shade200)),
                                child: Row(children: [
                                  Icon(Icons.info_outline,
                                      color: Colors.red.shade700, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(
                                          '${_rdvOccupes.length} créneau(x) déjà pris ce jour. Décalage min ${_kMinDecalage} min requis.',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.red.shade700))),
                                ])),

                          if (!_rdvLoading && _heuresLibres.isNotEmpty)
                            Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: Colors.green.shade200)),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          '${_heuresLibres.length} créneaux disponibles :',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.green.shade700,
                                              fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 6),
                                      Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: _heuresLibres
                                              .map((h) => GestureDetector(
                                                  onTap: () => setState(
                                                      () => _rdvHeure = h),
                                                  child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                              horizontal: 10,
                                                              vertical: 4),
                                                      decoration: BoxDecoration(
                                                          color: _rdvHeure == h
                                                              ? Colors.green
                                                              : Colors.white,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(20),
                                                          border: Border.all(
                                                              color: Colors
                                                                  .green
                                                                  .shade400)),
                                                      child: Text(h, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _rdvHeure == h ? Colors.white : Colors.green.shade700)))))
                                              .toList()),
                                    ])),

                          if (!_rdvLoading && _heuresLibres.isEmpty)
                            Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                        Border.all(color: Colors.red.shade300)),
                                child: Row(children: [
                                  Icon(Icons.event_busy,
                                      color: Colors.red.shade700, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(
                                          'Aucun créneau disponible ce jour. Choisissez une autre date.',
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.red.shade700))),
                                ])),

                          Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: Colors.orange.shade200)),
                              child: Row(children: [
                                Icon(Icons.warning_amber_outlined,
                                    color: Colors.orange.shade700, size: 16),
                                const SizedBox(width: 8),
                                const Expanded(
                                    child: Text(
                                        'Réservation confirmée après paiement au RDV.',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.deepOrange))),
                              ])),
                        ])),
              ],

              const SizedBox(height: 20),
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                      onPressed: _loading ? null : _confirmer,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: _kPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : Text(
                              _mode == ModePaiement.carteEnLigne
                                  ? 'Payer ${_montantAPayer.toStringAsFixed(0)} DT ${_payerTotal ? "(total)" : "(acompte ${_rule['pct']}%)"}'
                                  : 'Confirmer le RDV — $_rdvHeure',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15)))),
              const SizedBox(height: 20),
            ])));
  }

  Future<void> _confirmer() async {
    if (_mode == ModePaiement.carteEnLigne) {
      setState(() => _cardTouched = true);
      if (!_cardValid) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Numéro de carte invalide (16 chiffres requis)'),
            backgroundColor: Colors.red));
        return;
      }
      if (!_expiryValid) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Date d'expiration invalide ou expirée"),
            backgroundColor: Colors.red));
        return;
      }
      if (!_cvvValid) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('CVV invalide (3 chiffres requis)'),
            backgroundColor: Colors.red));
        return;
      }
      if (_nomCtrl.text.isEmpty || _emailCtrl.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Remplissez l'adresse de facturation"),
            backgroundColor: Colors.red));
        return;
      }
    }

    if (_mode == ModePaiement.especesRdv) {
      // ✅ FIX 1: RDV doit être STRICTEMENT AVANT le début de réservation
      final rdvDay = DateTime(_rdvDate.year, _rdvDate.month, _rdvDate.day);
      final debutDay = DateTime(
          widget.dateDebut.year, widget.dateDebut.month, widget.dateDebut.day);
      if (!rdvDay.isBefore(debutDay)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Le RDV doit etre AVANT le debut de reservation (${_fmt(widget.dateDebut)}). Date max : ${_fmt(_veilleDebut)}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5)));
        return;
      }

      // ✅ FIX 2: Vérification décalage 20 min
      if (_heuresLibres.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Aucun créneau disponible ce jour. Choisissez une autre date.'),
            backgroundColor: Colors.red));
        return;
      }
      if (_isHeureBloquee(_rdvHeure, _rdvOccupes)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                "Ce creneau est trop proche d'un RDV existant. Ecart min \${_kMinDecalage} min requis."),
            backgroundColor: Colors.red));
        return;
      }
      // Double-vérification serveur
      final occupesActuels = await _getRdvOccupes(_rdvDate);
      if (_isHeureBloquee(_rdvHeure, occupesActuels)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: const Text(
                "Ce creneau vient d'etre pris. Choisissez un autre."),
            backgroundColor: Colors.orange));
        await _chargerRdvOccupes(_rdvDate);
        return;
      }
    }

    setState(() => _loading = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _loading = false);

    final svc = context.read<ReservationService>();
    final notifSvc = context.read<NotificationService>();

    final result = await svc.create(
      vehicleId: widget.vehicle.id,
      dateDebut: widget.dateDebut,
      dateFin: widget.dateFin,
      modePaiement: _mode == ModePaiement.carteEnLigne ? 'carte' : 'especes',
      rdvEspeces: _mode == ModePaiement.especesRdv ? _rdvDate : null,
      vehicleMarque: widget.vehicle.marque,
      vehicleModele: widget.vehicle.modele,
      vehicleImage: widget.vehicle.imageUrl,
      prixJournalier: _prixSaison,
    );

    if (!mounted) return;
    final reservation = result['reservation'] as Reservation;

    notifSvc.addNotification(
        title: _mode == ModePaiement.carteEnLigne
            ? 'Paiement confirmé ✅'
            : 'RDV demandé 📅',
        body: _mode == ModePaiement.carteEnLigne
            ? '${_montantAPayer.toStringAsFixed(0)} DT débité pour ${widget.vehicle.marque} ${widget.vehicle.modele}.'
            : 'RDV fixé le ${_fmt(_rdvDate)} à $_rdvHeure pour payer en espèces.',
        type: 'reservation');

    if (_mode == ModePaiement.especesRdv) {
      notifSvc.addNotification(
          title: 'Nouveau RDV 📋',
          body:
              'Client demande RDV le ${_fmt(_rdvDate)} à $_rdvHeure (${widget.prixTotal.toStringAsFixed(0)} DT).',
          type: 'rdv_admin');
    }

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
            builder: (_) => ConfirmationScreen(
                reservation: reservation,
                vehicle: widget.vehicle,
                montantPaye:
                    _mode == ModePaiement.carteEnLigne ? _montantAPayer : 0,
                modePaiement: _mode,
                rdvDate: _mode == ModePaiement.especesRdv
                    ? '${_fmt(_rdvDate)} à $_rdvHeure'
                    : null,
                nomClient: _nomCtrl.text,
                emailClient: _emailCtrl.text,
                villeClient: _villeCtrl.text,
                acomptePct: _rule['pct'] as int)),
        (route) => route.isFirst);
  }

  Widget _tfCard(TextEditingController c, String hint, IconData icon,
      {List<TextInputFormatter>? inputFormatters,
      int? maxLength,
      bool? valid,
      String? errorText,
      void Function(String)? onChanged}) {
    Color borderColor = Colors.grey.shade300;
    Color fillColor = Colors.white;
    Widget? suffix;
    if (valid == true) {
      borderColor = Colors.green;
      fillColor = Colors.green.shade50;
      suffix = const Icon(Icons.check_circle, color: Colors.green, size: 18);
    } else if (valid == false) {
      borderColor = Colors.red;
      fillColor = Colors.red.shade50;
      suffix = const Icon(Icons.error, color: Colors.red, size: 18);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: inputFormatters,
          maxLength: maxLength,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13, letterSpacing: 1.5),
          decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
              prefixIcon: Icon(icon, size: 18, color: _kPrimary),
              suffixIcon: suffix,
              counterText: '',
              filled: true,
              fillColor: fillColor,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: borderColor)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                      color: borderColor, width: valid != null ? 1.5 : 1)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: borderColor, width: 2)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10))),
      if (errorText != null)
        Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(errorText,
                style: const TextStyle(
                    color: Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.w600))),
    ]);
  }

  Widget _tf(TextEditingController c, String hint, IconData icon,
          {TextInputType? type}) =>
      TextField(
          controller: c,
          keyboardType: type,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
              prefixIcon: Icon(icon, size: 18, color: _kPrimary),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10)));

  Widget _radioRow(
          {required String title,
          required String subtitle,
          required bool selected,
          required VoidCallback onTap}) =>
      GestureDetector(
          onTap: onTap,
          child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: selected
                      ? _kPrimary.withValues(alpha: 0.06)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: selected ? _kPrimary : Colors.grey.shade200,
                      width: selected ? 1.5 : 1)),
              child: Row(children: [
                Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: selected ? _kPrimary : Colors.grey,
                    size: 20),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(title,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: selected ? _kPrimary : Colors.black87)),
                      Text(subtitle,
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 11)),
                    ])),
              ])));

  Widget _modeTile(ModePaiement mode, IconData icon, String title, String sub,
      {String? badge}) {
    final sel = _mode == mode;
    return GestureDetector(
        onTap: () => setState(() => _mode = mode),
        child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: sel ? _kPrimary.withValues(alpha: 0.06) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: sel ? _kPrimary : Colors.grey.shade200,
                    width: sel ? 1.5 : 1)),
            child: Row(children: [
              Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: sel ? _kPrimary : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon,
                      color: sel ? Colors.white : Colors.grey, size: 20)),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Text(title,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: sel ? _kPrimary : Colors.black87)),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(6)),
                            child: Text(badge,
                                style: const TextStyle(
                                    color: Colors.green,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600)))
                      ],
                    ]),
                    Text(sub,
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 11)),
                  ])),
              if (sel)
                const Icon(Icons.check_circle, color: _kPrimary, size: 20),
            ])));
  }

  Widget _card(String title, IconData icon, {required Widget child}) =>
      Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)
              ]),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, size: 16, color: _kPrimary),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: _kPrimary))
            ]),
            const SizedBox(height: 12),
            child
          ]));
}

// ════════════════════════════════════════════
// CONFIRMATION + PDF
// ════════════════════════════════════════════
class ConfirmationScreen extends StatelessWidget {
  final Reservation reservation;
  final Vehicle vehicle;
  final double montantPaye;
  final ModePaiement modePaiement;
  final String? rdvDate;
  final String nomClient;
  final String emailClient;
  final String villeClient;
  final int acomptePct;

  const ConfirmationScreen(
      {super.key,
      required this.reservation,
      required this.vehicle,
      required this.montantPaye,
      required this.modePaiement,
      this.rdvDate,
      this.nomClient = '',
      this.emailClient = '',
      this.villeClient = '',
      this.acomptePct = 20});

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  int get _jours => reservation.dateFin
      .difference(reservation.dateDebut)
      .inDays
      .clamp(1, 999);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        appBar: AppBar(
            backgroundColor: _kPrimary,
            foregroundColor: Colors.white,
            title: const Text('Confirmation',
                style: TextStyle(fontWeight: FontWeight.bold)),
            automaticallyImplyLeading: false,
            elevation: 0),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                      color: Colors.green, shape: BoxShape.circle),
                  child:
                      const Icon(Icons.check, color: Colors.white, size: 44)),
              const SizedBox(height: 16),
              Text(
                  modePaiement == ModePaiement.carteEnLigne
                      ? 'Paiement confirmé !'
                      : 'RDV enregistré !',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _kPrimary)),
              const SizedBox(height: 8),
              Text(
                  modePaiement == ModePaiement.carteEnLigne
                      ? 'Réservation confirmée. Facture disponible.'
                      : 'RDV fixé. Admin va valider votre demande.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 24),
              Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8)
                      ]),
                  child: Column(children: [
                    _row('Véhicule', '${vehicle.marque} ${vehicle.modele}'),
                    _row('Début', _fmt(reservation.dateDebut)),
                    _row('Fin', _fmt(reservation.dateFin)),
                    _row('Durée', '$_jours jours'),
                    _row('Prix total',
                        '${reservation.prixTotal.toStringAsFixed(0)} DT'),
                    if (modePaiement == ModePaiement.carteEnLigne) ...[
                      _row('Montant payé',
                          '${montantPaye.toStringAsFixed(0)} DT',
                          color: Colors.green),
                      _row('Reste à payer',
                          '${(reservation.prixTotal - montantPaye).toStringAsFixed(0)} DT'),
                    ],
                    if (rdvDate != null)
                      _row('RDV', rdvDate!, color: Colors.orange),
                    if (nomClient.isNotEmpty) _row('Client', nomClient),
                    if (emailClient.isNotEmpty) _row('Email', emailClient),
                    _row(
                        'Statut',
                        reservation.statut == ReservationStatut.confirmee
                            ? 'Confirmée ✅'
                            : 'En attente RDV ⏳',
                        color: reservation.statut == ReservationStatut.confirmee
                            ? Colors.green
                            : Colors.orange),
                  ])),
              const SizedBox(height: 20),
              if (modePaiement == ModePaiement.carteEnLigne) ...[
                SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                        onPressed: () => _genererPDF(context),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: _kPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12))),
                        icon: const Icon(Icons.picture_as_pdf,
                            color: Colors.white),
                        label: const Text('Télécharger la facture PDF',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)))),
                const SizedBox(height: 10),
              ],
              SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                      onPressed: () =>
                          Navigator.of(context).popUntil((r) => r.isFirst),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      child: const Text("Retour à l'accueil",
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)))),
            ])));
  }

  Widget _row(String label, String value, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Text(label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        const Spacer(),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: color ?? _kPrimary)),
      ]));

  Future<void> _genererPDF(BuildContext context) async {
    try {
      final pdf = pw.Document();
      final numF = reservation.id.toString().padLeft(6, '0');
      pdf.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context ctx) => pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text('WAIEB CAR',
                                    style: pw.TextStyle(
                                        fontSize: 22,
                                        fontWeight: pw.FontWeight.bold)),
                                pw.Text('Location de Véhicules',
                                    style: pw.TextStyle(
                                        fontSize: 11,
                                        color: PdfColors.grey600)),
                                pw.Text('Sfax, Tunisie | waiebcar@gmail.com',
                                    style: pw.TextStyle(
                                        fontSize: 10,
                                        color: PdfColors.grey600)),
                              ]),
                          pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.end,
                              children: [
                                pw.Text('FACTURE',
                                    style: pw.TextStyle(
                                        fontSize: 18,
                                        fontWeight: pw.FontWeight.bold,
                                        color: PdfColors.blue900)),
                                pw.Text('N° $numF',
                                    style: pw.TextStyle(
                                        fontSize: 11,
                                        color: PdfColors.grey600)),
                                pw.Text('Date: ${_fmt(DateTime.now())}',
                                    style: pw.TextStyle(fontSize: 10)),
                              ]),
                        ]),
                    pw.Divider(height: 20, color: PdfColors.grey300),
                    if (nomClient.isNotEmpty) ...[
                      pw.Text('CLIENT',
                          style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue900)),
                      pw.SizedBox(height: 4),
                      pw.Text(nomClient, style: pw.TextStyle(fontSize: 11)),
                      if (emailClient.isNotEmpty)
                        pw.Text(emailClient,
                            style: pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey600)),
                      pw.SizedBox(height: 10),
                    ],
                    pw.Text('DETAILS LOCATION',
                        style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900)),
                    pw.SizedBox(height: 8),
                    pw.Table(
                        border: pw.TableBorder.all(
                            color: PdfColors.grey300, width: 0.5),
                        children: [
                          _pdfRow(
                              'Véhicule', '${vehicle.marque} ${vehicle.modele}',
                              header: true),
                          _pdfRow('Début', _fmt(reservation.dateDebut)),
                          _pdfRow('Fin', _fmt(reservation.dateFin)),
                          _pdfRow('Durée', '$_jours jours'),
                          _pdfRow('Prix/j',
                              '${vehicle.prixJournalier.toStringAsFixed(0)} DT'),
                          _pdfRow('Acompte', '$acomptePct%'),
                        ]),
                    pw.SizedBox(height: 14),
                    pw.Container(
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(
                            color: PdfColors.blue50,
                            borderRadius: pw.BorderRadius.circular(6)),
                        child: pw.Column(children: [
                          pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text('Total'),
                                pw.Text(
                                    '${reservation.prixTotal.toStringAsFixed(0)} DT'),
                              ]),
                          pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text('Payé',
                                    style: pw.TextStyle(
                                        color: PdfColors.green700)),
                                pw.Text('${montantPaye.toStringAsFixed(0)} DT',
                                    style: pw.TextStyle(
                                        color: PdfColors.green700)),
                              ]),
                          pw.Divider(color: PdfColors.grey400),
                          pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text('RESTE',
                                    style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold)),
                                pw.Text(
                                    '${(reservation.prixTotal - montantPaye).toStringAsFixed(0)} DT',
                                    style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold,
                                        color: PdfColors.blue900)),
                              ]),
                        ])),
                    pw.SizedBox(height: 16),
                    pw.Center(
                        child: pw.Text('Merci de votre confiance — Waieb Car',
                            style: pw.TextStyle(
                                fontSize: 10,
                                color: PdfColors.grey600,
                                fontStyle: pw.FontStyle.italic))),
                  ])));
      await Printing.sharePdf(
          bytes: await pdf.save(),
          filename: 'facture_waieb_${reservation.id}.pdf');
    } catch (e) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Erreur PDF: $e'), backgroundColor: Colors.red));
    }
  }

  pw.TableRow _pdfRow(String l, String v, {bool header = false}) => pw.TableRow(
          decoration:
              header ? const pw.BoxDecoration(color: PdfColors.blue50) : null,
          children: [
            pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(l,
                    style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: header ? pw.FontWeight.bold : null))),
            pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(v, style: pw.TextStyle(fontSize: 10))),
          ]);
}
