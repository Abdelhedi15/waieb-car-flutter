import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/vehicle.dart';
import '../../models/reservation.dart';
import '../../services/reservation_service.dart';
import '../../services/notification_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

const _kPrimary = Color(0xFF1B3C53);
const _kBg = Color(0xFFF5F7FA);

class PaymentScreen extends StatefulWidget {
  final Vehicle vehicle;
  final DateTime dateDebut;
  final DateTime dateFin;
  final double prixTotal;
  const PaymentScreen({super.key, required this.vehicle, required this.dateDebut, required this.dateFin, required this.prixTotal});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  ModePaiement _mode = ModePaiement.carteEnLigne;
  bool _payerTotal = false;
  bool _loading = false;
  late DateTime _rdvDate;
  String _rdvHeure = '09:00';

  final _numCtrl = TextEditingController();
  final _expCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();
  final _nomCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _adresseCtrl = TextEditingController();
  final _codePostalCtrl = TextEditingController();
  final _villeCtrl = TextEditingController();
  String _pays = 'Tunisie';

  @override
  void initState() {
    super.initState();
    // RDV initialisé à la veille du début de réservation
    final veilleDebut = DateTime(widget.dateDebut.year, widget.dateDebut.month, widget.dateDebut.day)
        .subtract(const Duration(days: 1));
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    _rdvDate = veilleDebut.isBefore(today) ? today : veilleDebut;
  }

  int get _jours => widget.dateFin.difference(widget.dateDebut).inDays + 1;
  double get _acompte => double.parse((widget.prixTotal * 0.10).toStringAsFixed(0));
  double get _montantAPayer => _payerTotal ? widget.prixTotal : _acompte;
  double get _resteAPayer => widget.prixTotal - _acompte;

  String _fmt(DateTime d) => '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';

  @override
  void dispose() {
    _numCtrl.dispose(); _expCtrl.dispose(); _cvvCtrl.dispose();
    _nomCtrl.dispose(); _emailCtrl.dispose(); _adresseCtrl.dispose();
    _codePostalCtrl.dispose(); _villeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ── Dates pures sans heure pour comparaison correcte
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final veilleDebut = DateTime(widget.dateDebut.year, widget.dateDebut.month, widget.dateDebut.day)
        .subtract(const Duration(days: 1));
    final rdvFirstDate = today;
    // lastDate = toujours veille du début, jamais dans la période de réservation
    final rdvLastDate = veilleDebut.isBefore(today) ? today : veilleDebut;

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kPrimary, foregroundColor: Colors.white,
        title: const Text('Paiement', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // ── Recap
          _card('Recapitulatif', Icons.receipt_outlined, child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(8),
              child: Image.network(widget.vehicle.imageUrl, width: 80, height: 64, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(width: 80, height: 64,
                  color: Colors.grey.shade200, child: const Icon(Icons.directions_car)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${widget.vehicle.marque} ${widget.vehicle.modele}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _kPrimary)),
              const SizedBox(height: 4),
              Text('${_fmt(widget.dateDebut)} → ${_fmt(widget.dateFin)}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              Text('$_jours jours × ${widget.vehicle.prixJournalier.toStringAsFixed(0)} DT',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            ])),
            Text('${widget.prixTotal.toStringAsFixed(0)} DT',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _kPrimary)),
          ])),
          const SizedBox(height: 14),

          // ── Choix montant
          _card('Montant a payer', Icons.payments_outlined, child: Column(children: [
            _radioRow(
              title: 'Acompte 10% — ${_acompte.toStringAsFixed(0)} DT',
              subtitle: 'Reste ${_resteAPayer.toStringAsFixed(0)} DT a payer lors de la prise en charge',
              selected: !_payerTotal,
              onTap: () => setState(() => _payerTotal = false)),
            const SizedBox(height: 8),
            _radioRow(
              title: 'Paiement total — ${widget.prixTotal.toStringAsFixed(0)} DT',
              subtitle: 'Payer la totalite maintenant',
              selected: _payerTotal,
              onTap: () => setState(() => _payerTotal = true)),
          ])),
          const SizedBox(height: 14),

          // ── Mode paiement
          _card('Mode de paiement', Icons.credit_card_outlined, child: Column(children: [
            _modeTile(ModePaiement.carteEnLigne, Icons.credit_card, 'Carte bancaire / Poste',
              'Payer ${_montantAPayer.toStringAsFixed(0)} DT en ligne', badge: 'Recommande'),
            const SizedBox(height: 8),
            _modeTile(ModePaiement.especesRdv, Icons.account_balance_wallet_outlined,
              'Especes au bureau', 'Fixer un RDV pour payer en especes'),
          ])),
          const SizedBox(height: 14),

          // ── Carte OU RDV
          if (_mode == ModePaiement.carteEnLigne) ...[
            _card('Informations carte', Icons.credit_card, child: Column(children: [
              _tf(_numCtrl, 'Numero de carte', Icons.credit_card, type: TextInputType.number),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _tf(_expCtrl, 'MM/AA', Icons.calendar_today_outlined, type: TextInputType.number)),
                const SizedBox(width: 10),
                Expanded(child: _tf(_cvvCtrl, 'CVV', Icons.lock_outline, type: TextInputType.number)),
              ]),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                child: Row(children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade700, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    _payerTotal
                      ? 'Le montant total de ${widget.prixTotal.toStringAsFixed(0)} DT sera debite.'
                      : 'Acompte ${_acompte.toStringAsFixed(0)} DT (10%) sera debite. Reste ${_resteAPayer.toStringAsFixed(0)} DT a la prise en charge.',
                    style: TextStyle(color: Colors.blue.shade700, fontSize: 12))),
                ])),
            ])),
            const SizedBox(height: 14),
            _card('Adresse de facturation', Icons.location_on_outlined, child: Column(children: [
              _tf(_nomCtrl, 'Nom complet', Icons.person_outline),
              const SizedBox(height: 10),
              _tf(_emailCtrl, 'Adresse email', Icons.email_outlined, type: TextInputType.emailAddress),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300)),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                  value: _pays, isExpanded: true,
                  items: ['Tunisie','France','Algerie','Maroc','Autre']
                    .map((p) => DropdownMenuItem(value: p, child: Row(children: [
                      const Icon(Icons.flag_outlined, size: 16, color: _kPrimary),
                      const SizedBox(width: 8),
                      Text(p, style: const TextStyle(fontSize: 13)),
                    ]))).toList(),
                  onChanged: (v) => setState(() => _pays = v ?? 'Tunisie')))),
              const SizedBox(height: 10),
              _tf(_adresseCtrl, 'Adresse - Ligne 1', Icons.home_outlined),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _tf(_codePostalCtrl, 'Code postal', Icons.markunread_mailbox_outlined, type: TextInputType.number)),
                const SizedBox(width: 10),
                Expanded(child: _tf(_villeCtrl, 'Ville', Icons.location_city_outlined)),
              ]),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200)),
                child: Row(children: [
                  Icon(Icons.security, color: Colors.green.shade700, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Paiement securise SSL 256-bit. Vos donnees sont protegees.',
                    style: TextStyle(color: Colors.green.shade700, fontSize: 11))),
                ])),
            ])),
          ] else
            _card('Fixer un rendez-vous', Icons.event_outlined, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Choisissez un jour et une heure pour rencontrer notre equipe.',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 8),
              // Info RDV
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200)),
                child: Row(children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade700, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    'Le RDV doit avoir lieu AVANT le début de votre réservation (${_fmt(widget.dateDebut)}). Date max autorisée : ${_fmt(veilleDebut)}.',
                    style: TextStyle(color: Colors.blue.shade700, fontSize: 12))),
                ])),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: GestureDetector(
                  onTap: () async {
                    final initDate = _rdvDate.isAfter(rdvLastDate)
                        ? rdvLastDate
                        : (_rdvDate.isBefore(rdvFirstDate) ? rdvFirstDate : _rdvDate);
                    final d = await showDatePicker(
                      context: context,
                      initialDate: initDate,
                      firstDate: rdvFirstDate,
                      lastDate: rdvLastDate,
                    );
                    if (d != null) setState(() => _rdvDate = d);
                  },
                  child: Container(padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300)),
                    child: Row(children: [
                      const Icon(Icons.calendar_today, size: 16, color: _kPrimary),
                      const SizedBox(width: 8),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Date du RDV', style: TextStyle(fontSize: 10, color: Colors.grey)),
                        Text(_fmt(_rdvDate), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ])
                    ])))),
                const SizedBox(width: 10),
                Expanded(child: Container(padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300)),
                  child: DropdownButtonHideUnderline(child: DropdownButton<String>(
                    value: _rdvHeure, isDense: true,
                    items: ['08:00','09:00','10:00','11:00','14:00','15:00','16:00','17:00','18:00']
                      .map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                    onChanged: (v) => setState(() => _rdvHeure = v ?? '09:00'))))),
              ]),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200)),
                child: Row(children: [
                  Icon(Icons.warning_amber_outlined, color: Colors.orange.shade700, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(child: Text(
                    'Votre reservation ne sera confirmee qu\'apres le paiement lors du RDV.',
                    style: TextStyle(fontSize: 12, color: Colors.deepOrange))),
                ])),
            ])),

          const SizedBox(height: 20),
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _confirmer,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: _loading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text(
                    _mode == ModePaiement.carteEnLigne
                      ? 'Payer ${_montantAPayer.toStringAsFixed(0)} DT ${_payerTotal ? "(total)" : "(acompte 10%)"}'
                      : 'Confirmer le RDV',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)))),
          const SizedBox(height: 20),
        ])));
  }

  Widget _radioRow({required String title, required String subtitle, required bool selected, required VoidCallback onTap}) =>
    GestureDetector(onTap: onTap,
      child: Container(padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? _kPrimary.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? _kPrimary : Colors.grey.shade200, width: selected ? 1.5 : 1)),
        child: Row(children: [
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? _kPrimary : Colors.grey, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
              color: selected ? _kPrimary : Colors.black87)),
            Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
          ])),
        ])));

  Widget _modeTile(ModePaiement mode, IconData icon, String title, String sub, {String? badge}) {
    final sel = _mode == mode;
    return GestureDetector(onTap: () => setState(() => _mode = mode),
      child: Container(padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: sel ? _kPrimary.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: sel ? _kPrimary : Colors.grey.shade200, width: sel ? 1.5 : 1)),
        child: Row(children: [
          Container(width: 40, height: 40,
            decoration: BoxDecoration(color: sel ? _kPrimary : Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: sel ? Colors.white : Colors.grey, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                color: sel ? _kPrimary : Colors.black87)),
              if (badge != null) ...[const SizedBox(width: 8),
                Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(6)),
                  child: Text(badge, style: const TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.w600)))],
            ]),
            Text(sub, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
          ])),
          if (sel) const Icon(Icons.check_circle, color: _kPrimary, size: 20),
        ])));
  }

  Widget _tf(TextEditingController c, String hint, IconData icon, {TextInputType? type}) =>
    TextField(controller: c, keyboardType: type, style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        hintText: hint, hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
        prefixIcon: Icon(icon, size: 18, color: _kPrimary),
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)));

  Widget _card(String title, IconData icon, {required Widget child}) =>
    Container(padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icon, size: 16, color: _kPrimary), const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _kPrimary))]),
        const SizedBox(height: 12), child]));

  Future<void> _confirmer() async {
    if (_mode == ModePaiement.carteEnLigne) {
      if (_numCtrl.text.isEmpty || _expCtrl.text.isEmpty || _cvvCtrl.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Veuillez remplir les informations de carte'),
          backgroundColor: Colors.red));
        return;
      }
      if (_nomCtrl.text.isEmpty || _emailCtrl.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Veuillez remplir l\'adresse de facturation'),
          backgroundColor: Colors.red));
        return;
      }
    }

    // ══ VALIDATION RDV STRICTE ══
    if (_mode == ModePaiement.especesRdv) {
      final rdvDay   = DateTime(_rdvDate.year, _rdvDate.month, _rdvDate.day);
      final debutDay = DateTime(widget.dateDebut.year, widget.dateDebut.month, widget.dateDebut.day);
      if (!rdvDay.isBefore(debutDay)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            rdvDay == debutDay
              ? 'Le RDV ne peut pas être le jour de début de réservation !'
              : 'Le RDV doit être avant le ${_fmt(widget.dateDebut)} !'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4)));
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
      prixJournalier: widget.vehicle.prixJournalier,
    );

    if (!mounted) return;
    final reservation = result['reservation'] as Reservation;

    notifSvc.addNotification(
      title: _mode == ModePaiement.carteEnLigne ? 'Paiement confirme ✅' : 'RDV demande 📅',
      body: _mode == ModePaiement.carteEnLigne
        ? '${_montantAPayer.toStringAsFixed(0)} DT debite pour ${widget.vehicle.marque} ${widget.vehicle.modele}.'
        : 'RDV fixe le ${_fmt(_rdvDate)} a $_rdvHeure pour payer en especes.',
      type: 'reservation');

    if (_mode == ModePaiement.especesRdv) {
      notifSvc.addNotification(
        title: 'Nouveau RDV demande 📋',
        body: 'Client demande RDV le ${_fmt(_rdvDate)} a $_rdvHeure (${widget.prixTotal.toStringAsFixed(0)} DT).',
        type: 'rdv_admin');
    }

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context,
      MaterialPageRoute(builder: (_) => ConfirmationScreen(
        reservation: reservation,
        vehicle: widget.vehicle,
        montantPaye: _mode == ModePaiement.carteEnLigne ? _montantAPayer : 0,
        modePaiement: _mode,
        rdvDate: _mode == ModePaiement.especesRdv ? '${_fmt(_rdvDate)} a $_rdvHeure' : null,
        nomClient: _nomCtrl.text,
        emailClient: _emailCtrl.text,
        villeClient: _villeCtrl.text,
      )),
      (route) => route.isFirst);
  }
}

// ══════════════════════════════════════════
// ÉCRAN CONFIRMATION + PDF
// ══════════════════════════════════════════
class ConfirmationScreen extends StatelessWidget {
  final Reservation reservation;
  final Vehicle vehicle;
  final double montantPaye;
  final ModePaiement modePaiement;
  final String? rdvDate;
  final String nomClient;
  final String emailClient;
  final String villeClient;

  const ConfirmationScreen({super.key,
    required this.reservation, required this.vehicle,
    required this.montantPaye, required this.modePaiement,
    this.rdvDate,
    this.nomClient = '', this.emailClient = '', this.villeClient = ''});

  String _fmt(DateTime d) => '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';
  int get _jours => reservation.dateFin.difference(reservation.dateDebut).inDays + 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(backgroundColor: const Color(0xFF1B3C53), foregroundColor: Colors.white,
        title: const Text('Confirmation', style: TextStyle(fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false, elevation: 0),
      body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(children: [
        Container(width: 80, height: 80,
          decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
          child: const Icon(Icons.check, color: Colors.white, size: 44)),
        const SizedBox(height: 16),
        Text(modePaiement == ModePaiement.carteEnLigne ? 'Paiement confirme !' : 'RDV enregistre !',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1B3C53))),
        const SizedBox(height: 8),
        Text(
          modePaiement == ModePaiement.carteEnLigne
            ? 'Votre reservation est confirmee. Facture disponible ci-dessous.'
            : 'RDV fixe. L\'admin va valider votre demande et vous notifier par email.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        const SizedBox(height: 24),
        Container(padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)]),
          child: Column(children: [
            _row('Vehicule', '${vehicle.marque} ${vehicle.modele}'),
            _row('Debut', _fmt(reservation.dateDebut)),
            _row('Fin', _fmt(reservation.dateFin)),
            _row('Duree', '$_jours jours'),
            _row('Prix total', '${reservation.prixTotal.toStringAsFixed(0)} DT'),
            if (modePaiement == ModePaiement.carteEnLigne) ...[
              _row('Montant paye', '${montantPaye.toStringAsFixed(0)} DT', color: Colors.green),
              _row('Reste a payer', '${(reservation.prixTotal - montantPaye).toStringAsFixed(0)} DT'),
            ],
            if (rdvDate != null) _row('RDV fixe', rdvDate!, color: Colors.orange),
            if (nomClient.isNotEmpty) _row('Client', nomClient),
            if (emailClient.isNotEmpty) _row('Email', emailClient),
            _row('Statut',
              reservation.statut == ReservationStatut.confirmee ? 'Confirmee ✅' : 'En attente RDV ⏳',
              color: reservation.statut == ReservationStatut.confirmee ? Colors.green : Colors.orange),
          ])),
        const SizedBox(height: 20),
        if (modePaiement == ModePaiement.carteEnLigne) ...[
          SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _genererPDF(context),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3C53),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
              label: const Text('Telecharger la facture PDF',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _imprimerPDF(context),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF1B3C53)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              icon: const Icon(Icons.print, color: Color(0xFF1B3C53)),
              label: const Text('Imprimer la facture',
                style: TextStyle(color: Color(0xFF1B3C53), fontWeight: FontWeight.bold)))),
          const SizedBox(height: 10),
        ],
        SizedBox(width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text('Retour a l\'accueil',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))),
      ])));
  }

  Widget _row(String label, String value, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
      const Spacer(),
      Text(value, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
        color: color ?? const Color(0xFF1B3C53))),
    ]));

  Future<pw.Document> _buildPDF() async {
    final pdf = pw.Document();
    final idStr = reservation.id.toString();
    final numFacture = idStr.length > 6 ? idStr.substring(idStr.length - 6) : idStr;
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (pw.Context ctx) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('WAIEB CAR', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.Text('Location de Vehicules', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey600)),
            pw.SizedBox(height: 4),
            pw.Text('Rue Taher Sfar, Sfax, Tunisie', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
            pw.Text('Tel: +216 71 000 001', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
          ]),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('FACTURE', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
            pw.Text('N° $numFacture', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey600)),
            pw.Text('Date: ${_fmt(DateTime.now())}', style: pw.TextStyle(fontSize: 10)),
          ]),
        ]),
        pw.Divider(height: 24, color: PdfColors.grey300),
        if (nomClient.isNotEmpty) ...[
          pw.Text('CLIENT', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
          pw.SizedBox(height: 6),
          pw.Text(nomClient, style: pw.TextStyle(fontSize: 11)),
          if (emailClient.isNotEmpty) pw.Text(emailClient, style: pw.TextStyle(fontSize: 11, color: PdfColors.grey600)),
          if (villeClient.isNotEmpty) pw.Text(villeClient, style: pw.TextStyle(fontSize: 11, color: PdfColors.grey600)),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey300),
        ],
        pw.Text('DETAILS DE LA LOCATION', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
        pw.SizedBox(height: 10),
        pw.Table(border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5), children: [
          _pdfRow('Vehicule', '${vehicle.marque} ${vehicle.modele}', header: true),
          _pdfRow('Date de debut', _fmt(reservation.dateDebut)),
          _pdfRow('Date de fin', _fmt(reservation.dateFin)),
          _pdfRow('Duree', '$_jours jours'),
          _pdfRow('Prix par jour', '${vehicle.prixJournalier.toStringAsFixed(0)} DT'),
        ]),
        pw.SizedBox(height: 16),
        pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(color: PdfColors.blue50, borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Column(children: [
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('Total', style: pw.TextStyle(fontSize: 12)),
              pw.Text('${reservation.prixTotal.toStringAsFixed(0)} DT', style: pw.TextStyle(fontSize: 12)),
            ]),
            pw.SizedBox(height: 4),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('Montant paye', style: pw.TextStyle(fontSize: 12, color: PdfColors.green700)),
              pw.Text('${montantPaye.toStringAsFixed(0)} DT', style: pw.TextStyle(fontSize: 12, color: PdfColors.green700)),
            ]),
            pw.Divider(color: PdfColors.grey400),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('RESTE A PAYER', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.Text('${(reservation.prixTotal - montantPaye).toStringAsFixed(0)} DT',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
            ]),
          ])),
        pw.SizedBox(height: 20),
        pw.Center(child: pw.Text('Merci de votre confiance - Waieb Car',
          style: pw.TextStyle(fontSize: 11, color: PdfColors.grey600, fontStyle: pw.FontStyle.italic))),
      ])));
    return pdf;
  }

  pw.TableRow _pdfRow(String label, String value, {bool header = false}) =>
    pw.TableRow(
      decoration: header ? const pw.BoxDecoration(color: PdfColors.blue50) : null,
      children: [
        pw.Padding(padding: const pw.EdgeInsets.all(6),
          child: pw.Text(label, style: pw.TextStyle(fontSize: 11, fontWeight: header ? pw.FontWeight.bold : null))),
        pw.Padding(padding: const pw.EdgeInsets.all(6),
          child: pw.Text(value, style: pw.TextStyle(fontSize: 11))),
      ]);

  Future<void> _genererPDF(BuildContext context) async {
    try {
      final pdf = await _buildPDF();
      await Printing.sharePdf(bytes: await pdf.save(), filename: 'facture_waieb_${reservation.id}.pdf');
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur PDF: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _imprimerPDF(BuildContext context) async {
    try {
      final pdf = await _buildPDF();
      await Printing.layoutPdf(onLayout: (_) => pdf.save());
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur impression: $e'), backgroundColor: Colors.red));
    }
  }
}