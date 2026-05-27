import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../services/reservation_service.dart';
import '../../config/api_config.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kGreen = Color(0xFF16A34A);
const _kAmber = Color(0xFFE8A020);
const _kBg = Color(0xFFF5F7FA);

class LoyaltyScreen extends StatefulWidget {
  const LoyaltyScreen({super.key});
  @override
  State<LoyaltyScreen> createState() => _LoyaltyScreenState();
}

class _LoyaltyScreenState extends State<LoyaltyScreen> {
  bool _loading = true;
  int _nbReservations = 0;
  int _points = 0;
  int _pointsUtilises = 0; // points spent on discounts
  String _niveau = 'Bronze';
  String _prochainNiveau = 'Argent';
  int _pointsProchain = 500;
  late String _code;

  static const int _ptsParResa = 100;

  final List<Map<String, dynamic>> _rewards = [
    {
      't': 'Réduction 10 DT',
      'p': 200,
      'dts': 10,
      'i': Icons.discount_outlined,
      'c': _kGreen
    },
    {
      't': 'Réduction 25 DT',
      'p': 500,
      'dts': 25,
      'i': Icons.local_offer_outlined,
      'c': _kNavy
    },
    {
      't': '1 jour gratuit',
      'p': 1000,
      'dts': 50,
      'i': Icons.card_giftcard_outlined,
      'c': const Color(0xFF7C3AED)
    },
    {
      't': 'Week-end gratuit',
      'p': 2500,
      'dts': 150,
      'i': Icons.star_outline,
      'c': _kAmber
    },
    {
      't': 'Semaine gratuite',
      'p': 5000,
      'dts': 350,
      'i': Icons.emoji_events_outlined,
      'c': const Color(0xFFDC2626)
    },
  ];

  @override
  void initState() {
    super.initState();
    final uid = AuthService.currentUserId ?? 0;
    _code = 'WAIEB-${DateTime.now().year}-${uid.toString().padLeft(3, '0')}';
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await http
          .get(
            Uri.parse(
                '${ApiConfig.reservations}?client=${AuthService.currentClientId}'),
            headers: AuthService.authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        final nb = data
            .where(
                (r) => r['statut'] == 'confirmée' || r['statut'] == 'terminée')
            .length;
        final pts = nb * _ptsParResa;

        String niveau, prochain;
        int ptProchain;
        if (pts >= 2000) {
          niveau = 'Platine';
          prochain = 'Max';
          ptProchain = 5000;
        } else if (pts >= 1000) {
          niveau = 'Or';
          prochain = 'Platine';
          ptProchain = 2000;
        } else if (pts >= 500) {
          niveau = 'Argent';
          prochain = 'Or';
          ptProchain = 1000;
        } else {
          niveau = 'Bronze';
          prochain = 'Argent';
          ptProchain = 500;
        }

        setState(() {
          _nbReservations = nb;
          _points = pts;
          _niveau = niveau;
          _prochainNiveau = prochain;
          _pointsProchain = ptProchain;
          _loading = false;
        });
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  // ── Échanger: deduct points + apply discount to latest active reservation
  Future<void> _echanger(Map<String, dynamic> reward) async {
    final reqPts = reward['p'] as int;
    final dts = reward['dts'] as int;
    final ptsDispo = _points - _pointsUtilises;

    if (ptsDispo < reqPts) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Points insuffisants — vous avez $ptsDispo pts'),
          backgroundColor: const Color(0xFFDC2626)));
      return;
    }

    // Confirm dialog
    final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Row(children: [
                  Icon(reward['i'] as IconData, color: reward['c'] as Color),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(reward['t'] as String,
                          style: const TextStyle(fontSize: 15))),
                ]),
                content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          'Échanger $reqPts points contre une réduction de $dts DT ?',
                          style: const TextStyle(fontSize: 14)),
                      const SizedBox(height: 8),
                      Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: const Color(0xFFFFF9EB),
                              borderRadius: BorderRadius.circular(8)),
                          child: Text(
                              'Vos points: $ptsDispo pts → ${ptsDispo - reqPts} pts après échange',
                              style: const TextStyle(
                                  color: _kAmber,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600))),
                    ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Annuler')),
                  ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(backgroundColor: _kNavy),
                      child: Text('Échanger $dts DT',
                          style: const TextStyle(color: Colors.white))),
                ]));

    if (ok != true) return;

    // Apply discount to latest active reservation in Django
    try {
      final res = await http
          .get(
            Uri.parse(
                '${ApiConfig.reservations}?client=${AuthService.currentClientId}'),
            headers: AuthService.authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        // Find latest active reservation
        final active = data
            .where((r) =>
                r['statut'] == 'confirmée' || r['statut'] == 'en_attente')
            .toList();

        if (active.isNotEmpty) {
          final latest = active.last;
          final resId = latest['id'];
          final currentTotal =
              double.tryParse(latest['montant_total']?.toString() ?? '0') ?? 0;
          final newTotal = (currentTotal - dts).clamp(0, double.infinity);

          // PATCH Django — reduce montant_total
          await http
              .patch(
                Uri.parse('${ApiConfig.reservations}$resId/'),
                headers: AuthService.authHeaders,
                body:
                    jsonEncode({'montant_total': newTotal.toStringAsFixed(2)}),
              )
              .timeout(const Duration(seconds: 8));

          // Reload reservations
          if (mounted) {
            context.read<ReservationService>().loadReservations();
          }
        }
      }
    } catch (_) {}

    // Deduct points locally
    setState(() => _pointsUtilises += reqPts);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '✅ ${reward['t']} appliqué ! -$reqPts pts utilisés. Réduction de $dts DT sur votre réservation.'),
          backgroundColor: _kGreen,
          duration: const Duration(seconds: 4)));
    }
  }

  Color get _niveauColor {
    switch (_niveau) {
      case 'Platine':
        return Colors.cyan;
      case 'Or':
        return Colors.amber;
      case 'Argent':
        return Colors.grey;
      default:
        return Colors.brown;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ptsDispo = _points - _pointsUtilises;
    final prog = _pointsProchain > 0
        ? (ptsDispo / _pointsProchain).clamp(0.0, 1.0)
        : 1.0;

    return Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
            backgroundColor: _kNavy,
            foregroundColor: Colors.white,
            title: const Text('Programme Fidélité',
                style: TextStyle(fontWeight: FontWeight.bold)),
            elevation: 0,
            actions: [
              IconButton(icon: const Icon(Icons.refresh), onPressed: _load)
            ]),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: _kNavy))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  // ── Loyalty card
                  Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [_kNavy, Color(0xFF2A4F8F)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                                color: _kNavy.withValues(alpha: 0.4),
                                blurRadius: 20,
                                offset: const Offset(0, 8))
                          ]),
                      child: Column(children: [
                        Row(children: [
                          const Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text('Waieb Car',
                                    style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        letterSpacing: 2)),
                                Text('Programme Fidélité',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold)),
                              ])),
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20)),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.star,
                                        color: _niveauColor, size: 16),
                                    const SizedBox(width: 4),
                                    Text(_niveau,
                                        style: TextStyle(
                                            color: _niveauColor,
                                            fontWeight: FontWeight.bold)),
                                  ])),
                        ]),
                        const SizedBox(height: 20),
                        Row(children: [
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text('$ptsDispo pts disponibles',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800)),
                                Text(
                                    '$_nbReservations résa × $_ptsParResa pts'
                                    '${_pointsUtilises > 0 ? ' — $_pointsUtilises pts utilisés' : ''}',
                                    style: const TextStyle(
                                        color: Colors.white60, fontSize: 11)),
                              ])),
                          Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Prochain: $_prochainNiveau',
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 12)),
                                Text('$_pointsProchain pts',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold)),
                              ]),
                        ]),
                        const SizedBox(height: 12),
                        ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                                value: prog,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.2),
                                valueColor:
                                    AlwaysStoppedAnimation(_niveauColor),
                                minHeight: 10)),
                        const SizedBox(height: 6),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('$ptsDispo pts',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11)),
                              Text('$_pointsProchain pts',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11)),
                            ]),
                      ])),
                  const SizedBox(height: 16),

                  // ── Niveau steps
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
                            const Text('Niveaux',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: _kNavy)),
                            const SizedBox(height: 12),
                            Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  {'n': 'Bronze', 'p': '0', 'c': Colors.brown},
                                  {'n': 'Argent', 'p': '500', 'c': Colors.grey},
                                  {'n': 'Or', 'p': '1000', 'c': Colors.amber},
                                  {
                                    'n': 'Platine',
                                    'p': '2000',
                                    'c': Colors.cyan
                                  },
                                ].map((l) {
                                  final isActive = l['n'] == _niveau;
                                  return Column(children: [
                                    Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                            color: isActive
                                                ? (l['c'] as Color)
                                                    .withValues(alpha: 0.15)
                                                : const Color(0xFFF1F5F9),
                                            shape: BoxShape.circle,
                                            border: isActive
                                                ? Border.all(
                                                    color: l['c'] as Color,
                                                    width: 2)
                                                : null),
                                        child: Icon(Icons.star,
                                            color: isActive
                                                ? l['c'] as Color
                                                : Colors.grey.shade300,
                                            size: 22)),
                                    const SizedBox(height: 4),
                                    Text(l['n'] as String,
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: isActive
                                                ? FontWeight.w700
                                                : FontWeight.normal,
                                            color: isActive
                                                ? l['c'] as Color
                                                : Colors.grey)),
                                    Text('${l['p']} pts',
                                        style: const TextStyle(
                                            fontSize: 10, color: Colors.grey)),
                                  ]);
                                }).toList()),
                          ])),
                  const SizedBox(height: 16),

                  // ── Referral code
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
                              Icon(Icons.people_outline,
                                  color: _kNavy, size: 18),
                              SizedBox(width: 8),
                              Text('Parrainez vos amis',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: _kNavy)),
                            ]),
                            const SizedBox(height: 6),
                            const Text('Gagnez 100 pts par ami parrainé !',
                                style: TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 12),
                            Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                    color: const Color(0xFFEFF4FB),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: const Color(0xFFDDE3ED))),
                                child: Row(children: [
                                  Expanded(
                                      child: Text(_code,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                              color: _kNavy,
                                              letterSpacing: 2))),
                                  GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(
                                            ClipboardData(text: _code));
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content: Text('Code copié !'),
                                                backgroundColor: _kGreen,
                                                duration:
                                                    Duration(seconds: 2)));
                                      },
                                      child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                              color: _kNavy,
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                          child: const Icon(Icons.copy,
                                              color: Colors.white, size: 18))),
                                ])),
                          ])),
                  const SizedBox(height: 16),

                  // ── Rewards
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
                            const Text('Récompenses',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: _kNavy)),
                            const SizedBox(height: 4),
                            Text('$ptsDispo pts disponibles',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                            const SizedBox(height: 12),
                            ..._rewards.map((r) {
                              final canRedeem = ptsDispo >= (r['p'] as int);
                              return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color: canRedeem
                                          ? const Color(0xFFF0FFF4)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: canRedeem
                                              ? const Color(0xFF86EFAC)
                                              : const Color(0xFFDDE3ED))),
                                  child: Row(children: [
                                    Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                            color: (r['c'] as Color)
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                        child: Icon(r['i'] as IconData,
                                            color: r['c'] as Color, size: 20)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text(r['t'] as String,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13)),
                                          Text(
                                              '${r['p']} pts → réduction ${r['dts']} DT',
                                              style: const TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 11)),
                                        ])),
                                    ElevatedButton(
                                        onPressed: canRedeem
                                            ? () => _echanger(r)
                                            : null,
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: canRedeem
                                                ? _kGreen
                                                : Colors.grey.shade300,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 8),
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8)),
                                            elevation: 0),
                                        child: Text(
                                            canRedeem
                                                ? 'Échanger'
                                                : 'Insuffisant',
                                            style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700))),
                                  ]));
                            }),
                          ])),
                  const SizedBox(height: 20),
                ])));
  }
}
