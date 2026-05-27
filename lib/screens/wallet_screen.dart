import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../config/api_config.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kGreen = Color(0xFF16A34A);
const _kRed = Color(0xFFDC2626);
const _kAmber = Color(0xFFE8A020);
const _kBg = Color(0xFFF5F7FA);

// ── Règles d'échange points → DT
const _kRewards = [
  {
    'pts': 200,
    'dts': 10,
    'label': 'Réduction 10 DT',
    'icon': 0xe1b9
  }, // discount
  {
    'pts': 500,
    'dts': 25,
    'label': 'Réduction 25 DT',
    'icon': 0xe6de
  }, // local_offer
  {
    'pts': 1000,
    'dts': 50,
    'label': '1 Jour gratuit',
    'icon': 0xe1f6
  }, // card_giftcard
  {
    'pts': 2500,
    'dts': 150,
    'label': 'Week-end gratuit',
    'icon': 0xe5f9
  }, // star
  {
    'pts': 5000,
    'dts': 350,
    'label': 'Semaine gratuite',
    'icon': 0xe5d7
  }, // emoji_events
];

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _loading = true;
  bool _exchangeLoading = false;

  // ── Données depuis Django
  double _totalPaye = 0;
  double _totalRestant = 0;
  int _points = 0; // points gagnés
  int _pointsUtilises = 0; // points déjà échangés (depuis Django)
  int _nbReservations = 0;
  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _echanges = []; // historique échanges
  List<Map<String, dynamic>> _reservations = [];

  static const int _ptsParResa = 100;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  // ════════════════════════════════════════════
  // LOAD — récupère réservations + profil utilisateur
  // ════════════════════════════════════════════
  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      // 1. Réservations du client
      final resRes = await http
          .get(
            Uri.parse(
                '${ApiConfig.reservations}?client=${AuthService.currentClientId}'),
            headers: AuthService.authHeaders,
          )
          .timeout(const Duration(seconds: 10));

      // 2. Profil utilisateur (points_utilises persisté dans Django)
      final profileRes = await http
          .get(
            Uri.parse(ApiConfig.me),
            headers: AuthService.authHeaders,
          )
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      double paye = 0, restant = 0;
      final List<Map<String, dynamic>> tx = [];
      int nbConfirmees = 0;

      if (resRes.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(resRes.bodyBytes));
        _reservations = data.map((r) => Map<String, dynamic>.from(r)).toList();

        for (final r in data) {
          final acompte = double.tryParse(r['acompte']?.toString() ?? '0') ?? 0;
          final total =
              double.tryParse(r['montant_total']?.toString() ?? '0') ?? 0;
          final marque = r['vehicle_marque'] ?? r['marque'] ?? 'Véhicule';
          final modele = r['vehicle_modele'] ?? r['modele'] ?? '';
          final date = (r['date_debut'] ?? '').toString();
          final statut = r['statut'] ?? '';

          if (statut == 'confirmée' ||
              statut == 'confirmee' ||
              statut == 'terminée') {
            nbConfirmees++;
          }
          if (acompte > 0) {
            paye += acompte;
            tx.add({
              'label': 'Acompte $marque $modele',
              'montant': -acompte,
              'date': date,
              'type': 'depense',
              'statut': statut
            });
          }
          if (total > acompte) restant += (total - acompte);
        }
      }

      // Points depuis profil Django
      int pointsUtilisesBackend = 0;
      List<Map<String, dynamic>> echangesBackend = [];
      if (profileRes.statusCode == 200) {
        final profile = jsonDecode(utf8.decode(profileRes.bodyBytes));
        pointsUtilisesBackend = (profile['points_utilises'] as int?) ?? 0;
        // Historique des échanges si disponible
        if (profile['echanges_points'] is List) {
          echangesBackend = (profile['echanges_points'] as List)
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }

      setState(() {
        _totalPaye = paye;
        _totalRestant = restant;
        _nbReservations = nbConfirmees;
        _points = nbConfirmees * _ptsParResa;
        _pointsUtilises = pointsUtilisesBackend;
        _transactions = tx.reversed.toList();
        _echanges = echangesBackend;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  int get _ptsDispo => _points - _pointsUtilises;

  // ════════════════════════════════════════════
  // ÉCHANGE POINTS → DT (sauvegardé dans Django)
  // ════════════════════════════════════════════
  Future<void> _echanger(Map<String, dynamic> reward) async {
    final reqPts = reward['pts'] as int;
    final dts = reward['dts'] as int;

    if (_ptsDispo < reqPts) {
      _snack('Points insuffisants — vous avez $_ptsDispo pts disponibles',
          isError: true);
      return;
    }

    // Trouver la réservation active à réduire
    final active = _reservations.where((r) {
      final s = r['statut']?.toString() ?? '';
      return s == 'confirmée' || s == 'confirmee' || s == 'en_attente';
    }).toList();

    if (active.isEmpty) {
      _snack('Aucune réservation active pour appliquer la réduction',
          isError: true);
      return;
    }

    // Confirmer
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                title: Row(children: [
                  Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: _kNavy.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.swap_horiz,
                          color: _kNavy, size: 22)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(reward['label'] as String,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold))),
                ]),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  _dialogRow('Points requis', '$reqPts pts', _kAmber),
                  _dialogRow('Points disponibles', '$_ptsDispo pts', _kGreen),
                  _dialogRow('Réduction obtenue', '$dts DT', _kNavy),
                  _dialogRow('Points restants après',
                      '${_ptsDispo - reqPts} pts', Colors.grey),
                  const SizedBox(height: 10),
                  Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(10)),
                      child: Row(children: [
                        const Icon(Icons.info_outline,
                            color: _kGreen, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(
                                'La réduction de $dts DT sera appliquée sur votre prochaine réservation.',
                                style: const TextStyle(
                                    color: _kGreen, fontSize: 12))),
                      ])),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Annuler')),
                  ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: _kNavy,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                      child: Text('Échanger $reqPts pts → $dts DT',
                          style: const TextStyle(color: Colors.white))),
                ]));

    if (ok != true || !mounted) return;

    setState(() => _exchangeLoading = true);

    try {
      // 1. Appliquer la réduction sur la réservation active la plus récente
      final latestRes = active.last;
      final resId = latestRes['id'];
      final currentTotal =
          double.tryParse(latestRes['montant_total']?.toString() ?? '0') ?? 0;
      final newTotal = (currentTotal - dts).clamp(0.0, double.infinity);

      await http
          .patch(
            Uri.parse('${ApiConfig.reservations}$resId/'),
            headers: AuthService.authHeaders,
            body: jsonEncode({'montant_total': newTotal.toStringAsFixed(2)}),
          )
          .timeout(const Duration(seconds: 10));

      // 2. Sauvegarder points_utilises dans Django profil
      final newPointsUtilises = _pointsUtilises + reqPts;
      await http
          .patch(
            Uri.parse(ApiConfig.me),
            headers: AuthService.authHeaders,
            body: jsonEncode({'points_utilises': newPointsUtilises}),
          )
          .timeout(const Duration(seconds: 10));

      // 3. Recharger les données
      await _load();

      if (mounted) {
        _snack(
            '✅ ${reward['label']} appliqué ! -$reqPts pts → -$dts DT sur votre réservation #$resId');
      }
    } catch (e) {
      if (mounted) _snack('Erreur lors de l\'échange: $e', isError: true);
    } finally {
      if (mounted) setState(() => _exchangeLoading = false);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: isError ? _kRed : _kGreen,
        duration: Duration(seconds: isError ? 3 : 4)));
  }

  Widget _dialogRow(String label, String value, Color color) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(
            child: Text(label,
                style: const TextStyle(color: Colors.grey, fontSize: 13))),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13, color: color)),
      ]));

  // ════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: _kBg,
        body: Column(children: [
          // ── Header
          Container(
            color: _kNavy,
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 12, 16, 0),
            child: Column(children: [
              Row(children: [
                const Icon(Icons.account_balance_wallet_outlined,
                    color: Colors.white, size: 22),
                const SizedBox(width: 10),
                const Text('Mon Portefeuille',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                if (_exchangeLoading)
                  const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2)),
                IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white70),
                    onPressed: _load),
              ]),
              const SizedBox(height: 12),

              // ── Balance card
              Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2))),
                  child: Column(children: [
                    Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            const Text('Total payé',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 11)),
                            _loading
                                ? const CircularProgressIndicator(
                                    color: Colors.white)
                                : Text('${_totalPaye.toStringAsFixed(0)} DT',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold)),
                            Text(
                                'Restant: ${_totalRestant.toStringAsFixed(0)} DT',
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 11)),
                          ])),
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20)),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.stars,
                                          color: Colors.amber, size: 16),
                                      const SizedBox(width: 6),
                                      Text('$_ptsDispo pts',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14)),
                                    ])),
                            const SizedBox(height: 4),
                            Text('$_pointsUtilises pts utilisés',
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 10)),
                          ]),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      _headerBtn(Icons.swap_horiz, 'Échanger', Colors.amber,
                          () => _tab.animateTo(1)),
                      const SizedBox(width: 8),
                      _headerBtn(Icons.history, 'Historique', Colors.blue,
                          () => _tab.animateTo(2)),
                      const SizedBox(width: 8),
                      _headerBtn(
                          Icons.refresh, 'Actualiser', Colors.green, _load),
                    ]),
                  ])),
              const SizedBox(height: 12),
              TabBar(
                  controller: _tab,
                  indicatorColor: Colors.white,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
                  tabs: const [
                    Tab(text: 'Aperçu'),
                    Tab(text: 'Échanger pts'),
                    Tab(text: 'Transactions')
                  ]),
            ]),
          ),

          // ── Body
          Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: _kNavy))
                  : TabBarView(controller: _tab, children: [
                      _buildApercu(),
                      _buildEchangePoints(),
                      _buildTransactions(),
                    ])),
        ]));
  }

  // ════════════════════════════════════════════
  // TAB 1 — APERÇU
  // ════════════════════════════════════════════
  Widget _buildApercu() {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          // ── Stats financières
          Row(children: [
            _statCard('Total payé', '${_totalPaye.toStringAsFixed(0)} DT',
                Icons.arrow_upward, _kGreen),
            const SizedBox(width: 10),
            _statCard('Reste à payer', '${_totalRestant.toStringAsFixed(0)} DT',
                Icons.arrow_downward, _kRed),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _statCard('Points gagnés', '$_points pts', Icons.star, _kAmber),
            const SizedBox(width: 10),
            _statCard(
                'Points dispo', '$_ptsDispo pts', Icons.swap_horiz, _kNavy),
          ]),
          const SizedBox(height: 14),

          // ── Points summary card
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
                    const Row(children: [
                      Icon(Icons.stars, color: _kAmber, size: 18),
                      SizedBox(width: 8),
                      Text('Programme Fidélité',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _kNavy)),
                    ]),
                    const SizedBox(height: 12),
                    _pointsRow('Réservations confirmées',
                        '$_nbReservations × $_ptsParResa pts'),
                    _pointsRow('Points totaux gagnés', '$_points pts',
                        color: _kGreen),
                    _pointsRow(
                        'Points utilisés (échangés)', '$_pointsUtilises pts',
                        color: _kRed),
                    const Divider(height: 20),
                    _pointsRow('Points disponibles', '$_ptsDispo pts',
                        bold: true, color: _kNavy),
                    const SizedBox(height: 12),
                    SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                            onPressed: () => _tab.animateTo(1),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: _kAmber,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10))),
                            icon: const Icon(Icons.swap_horiz,
                                color: Colors.white, size: 18),
                            label: Text(
                                'Échanger mes points (\${_ptsDispo} pts dispo)',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)))),
                  ])),
          const SizedBox(height: 14),

          // ── Dernières transactions
          if (_transactions.isNotEmpty)
            Container(
                padding: const EdgeInsets.all(14),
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
                      const Text('Dernières transactions',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _kNavy)),
                      const SizedBox(height: 10),
                      ..._transactions.take(3).map(_txTile),
                    ])),
        ]));
  }

  // ════════════════════════════════════════════
  // TAB 2 — ÉCHANGER POINTS
  // ════════════════════════════════════════════
  Widget _buildEchangePoints() {
    return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          // ── Points disponibles banner
          Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [_kNavy, Color(0xFF2A4F8F)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.stars, color: Colors.amber, size: 32),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('$_ptsDispo pts disponibles',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                      Text(
                          '$_nbReservations résa × $_ptsParResa pts = $_points pts | $_pointsUtilises pts utilisés',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11)),
                    ])),
              ])),
          const SizedBox(height: 6),
          Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700, size: 16),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Les points échangés sont sauvegardés dans votre profil et ne se réinitialisent jamais.',
                        style: TextStyle(
                            color: Colors.blue.shade700, fontSize: 12))),
              ])),
          const SizedBox(height: 14),

          // ── Rewards list
          ..._kRewards.map((r) {
            final reqPts = r['pts'] as int;
            final dts = r['dts'] as int;
            final label = r['label'] as String;
            final canRedeem = _ptsDispo >= reqPts && !_exchangeLoading;
            final pct = (_ptsDispo / reqPts).clamp(0.0, 1.0);

            return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: canRedeem
                            ? _kGreen.withValues(alpha: 0.3)
                            : Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6)
                    ]),
                child: Column(children: [
                  Row(children: [
                    Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                            color: canRedeem
                                ? _kGreen.withValues(alpha: 0.1)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.card_giftcard,
                            color: canRedeem ? _kGreen : Colors.grey,
                            size: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(label,
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: canRedeem ? _kNavy : Colors.grey)),
                          Text(
                              '$reqPts pts → réduction $dts DT sur réservation',
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12)),
                        ])),
                    ElevatedButton(
                        onPressed: canRedeem ? () => _echanger(r) : null,
                        style: ElevatedButton.styleFrom(
                            backgroundColor:
                                canRedeem ? _kGreen : Colors.grey.shade300,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            elevation: 0),
                        child: _exchangeLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : Text(canRedeem ? 'Échanger' : 'Insuffisant',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700))),
                  ]),
                  const SizedBox(height: 8),
                  // Progress bar
                  Row(children: [
                    Expanded(
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 6,
                                backgroundColor: Colors.grey.shade100,
                                valueColor: AlwaysStoppedAnimation(
                                    canRedeem ? _kGreen : _kAmber)))),
                    const SizedBox(width: 8),
                    Text(
                        canRedeem
                            ? '✅ Disponible'
                            : '${(_ptsDispo)} / $reqPts pts',
                        style: TextStyle(
                            fontSize: 10,
                            color: canRedeem ? _kGreen : Colors.grey,
                            fontWeight: FontWeight.w600)),
                  ]),
                ]));
          }),

          // ── Historique échanges
          if (_echanges.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6)
                    ]),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Historique de vos échanges',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _kNavy)),
                      const SizedBox(height: 10),
                      ..._echanges.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            const Icon(Icons.swap_horiz,
                                color: _kAmber, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(e['label']?.toString() ?? 'Échange',
                                    style: const TextStyle(fontSize: 13))),
                            Text('-${e['pts']} pts',
                                style: const TextStyle(
                                    color: _kRed,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                            const SizedBox(width: 8),
                            Text('+${e['dts']} DT',
                                style: const TextStyle(
                                    color: _kGreen,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                          ]))),
                    ])),
          ],
        ]));
  }

  // ════════════════════════════════════════════
  // TAB 3 — TRANSACTIONS
  // ════════════════════════════════════════════
  Widget _buildTransactions() {
    if (_transactions.isEmpty) {
      return const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.receipt_long_outlined, size: 56, color: Colors.grey),
        SizedBox(height: 12),
        Text('Aucune transaction',
            style: TextStyle(color: Colors.grey, fontSize: 15)),
      ]));
    }
    return ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _transactions.length,
        itemBuilder: (_, i) => _txTile(_transactions[i]));
  }

  // ════════════════════════════════════════════
  // WIDGETS HELPERS
  // ════════════════════════════════════════════
  Widget _headerBtn(
          IconData icon, String label, Color color, VoidCallback onTap) =>
      Expanded(
          child: GestureDetector(
              onTap: onTap,
              child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10)),
                  child: Column(children: [
                    Icon(icon, color: Colors.white, size: 20),
                    const SizedBox(height: 3),
                    Text(label,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ]))));

  Widget _statCard(String label, String value, IconData icon, Color color) =>
      Expanded(
          child: Container(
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
                Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: color, size: 18)),
                const SizedBox(width: 8),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(value,
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: color)),
                      Text(label,
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 10)),
                    ])),
              ])));

  Widget _pointsRow(String label, String value,
          {bool bold = false, Color? color}) =>
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(
                child: Text(label,
                    style: const TextStyle(color: Colors.grey, fontSize: 13))),
            Text(value,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                    color: color ?? Colors.black87,
                    fontSize: bold ? 15 : 13)),
          ]));

  Widget _txTile(Map<String, dynamic> tx) {
    final montant = (tx['montant'] as double?) ?? 0;
    final isPos = montant > 0;
    return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFDDE3ED))),
        child: Row(children: [
          Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: isPos
                      ? _kGreen.withValues(alpha: 0.1)
                      : _kRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(isPos ? Icons.arrow_downward : Icons.arrow_upward,
                  color: isPos ? _kGreen : _kRed, size: 18)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(tx['label'] ?? '',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                Text(tx['date'] ?? '',
                    style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${isPos ? '+' : ''}${montant.toStringAsFixed(2)} DT',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: isPos ? _kGreen : _kRed)),
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: _kNavy.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8)),
                child: Text(tx['statut'] ?? '',
                    style: const TextStyle(
                        fontSize: 10,
                        color: _kNavy,
                        fontWeight: FontWeight.w600))),
          ]),
        ]));
  }
}
