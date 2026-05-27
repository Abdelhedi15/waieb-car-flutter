import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';

const String _base = 'https://web-production-e6e97.up.railway.app/api';

class AdminReservationsScreen extends StatefulWidget {
  const AdminReservationsScreen({super.key});
  @override
  State<AdminReservationsScreen> createState() =>
      _AdminReservationsScreenState();
}

class _AdminReservationsScreenState extends State<AdminReservationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<dynamic> _reservations = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<String?> get _token async {
    final auth = context.read<AuthService>();
    return auth.token;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tok = await _token;
      final res = await http.get(
        Uri.parse('$_base/reservations/'),
        headers: {'Authorization': 'Bearer $tok'},
      );
      if (res.statusCode == 200) {
        setState(() {
          _reservations = jsonDecode(utf8.decode(res.bodyBytes));
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Erreur ${res.statusCode}';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Erreur réseau: $e';
        _loading = false;
      });
    }
  }

  Future<void> _updateStatut(int id, String statut) async {
    try {
      final tok = await _token;
      final res = await http.patch(
        Uri.parse('$_base/reservations/$id/'),
        headers: {
          'Authorization': 'Bearer $tok',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'statut': statut}),
      );
      if (res.statusCode == 200) {
        await _load();
        if (mounted) {
          final msg = statut == 'confirmee'
              ? '✅ Réservation confirmée — email envoyé au client'
              : '❌ Réservation annulée — email envoyé au client';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor:
                  statut == 'confirmee' ? Colors.green : Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Erreur: ${res.statusCode}'),
                backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Erreur réseau: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  List<dynamic> _filtered(String statut) {
    if (statut == 'all') return _reservations;
    return _reservations.where((r) {
      final s = (r['statut'] ?? '').toString().toLowerCase();
      return s == statut || s == '${statut}e';
    }).toList();
  }

  List<dynamic> get _enAttente => _reservations.where((r) {
        final s = (r['statut'] ?? '').toString().toLowerCase();
        return s == 'en_attente';
      }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: Column(children: [
        // ── Header ──
        Container(
          color: const Color(0xFF1f4e79),
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 10, 16, 0),
          child: Column(children: [
            Row(children: [
              const Icon(Icons.calendar_month, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              const Text('Gestion des Réservations',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const Spacer(),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh, color: Colors.white),
                tooltip: 'Actualiser',
              ),
            ]),
            const SizedBox(height: 12),
            // Stats
            Row(children: [
              _stat('Total', '${_reservations.length}', Icons.list_alt),
              const SizedBox(width: 8),
              _stat('En attente', '${_enAttente.length}', Icons.hourglass_empty,
                  urgent: _enAttente.isNotEmpty),
              const SizedBox(width: 8),
              _stat('Confirmées', '${_filtered('confirmee').length}',
                  Icons.check_circle_outline),
            ]),
            const SizedBox(height: 12),
            // Tabs
            TabBar(
              controller: _tabs,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              tabs: [
                Tab(
                    text:
                        'En attente${_enAttente.isNotEmpty ? " (${_enAttente.length})" : ""}'),
                const Tab(text: 'Confirmées'),
                const Tab(text: 'Annulées'),
                const Tab(text: 'Toutes'),
              ],
            ),
          ]),
        ),

        // ── Banner urgence ──
        if (_enAttente.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.orange.shade50,
            child: Row(children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                    color: Colors.orange, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_enAttente.length} réservation(s) en attente de confirmation',
                  style: TextStyle(
                      color: Colors.orange.shade800,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),

        // ── Content ──
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF1f4e79)))
              : _error != null
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.error_outline,
                          color: Colors.red, size: 40),
                      const SizedBox(height: 8),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                          onPressed: _load, child: const Text('Réessayer')),
                    ]))
                  : TabBarView(
                      controller: _tabs,
                      children: [
                        _ReservationList(
                            items: _filtered('en_attente'),
                            onUpdate: _updateStatut,
                            showActions: true),
                        _ReservationList(
                            items: _filtered('confirmee'),
                            onUpdate: _updateStatut,
                            showActions: false),
                        _ReservationList(
                            items: _filtered('annulee'),
                            onUpdate: _updateStatut,
                            showActions: false),
                        _ReservationList(
                            items: _reservations,
                            onUpdate: _updateStatut,
                            showActions: true),
                      ],
                    ),
        ),
      ]),
    );
  }

  Widget _stat(String l, String v, IconData i, {bool urgent = false}) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: urgent
                ? Colors.orange.withValues(alpha: 0.25)
                : Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
            border:
                urgent ? Border.all(color: Colors.orange, width: 1.5) : null,
          ),
          child: Column(children: [
            Icon(i, color: Colors.white, size: 16),
            const SizedBox(height: 3),
            Text(v,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15)),
            Text(l,
                style: const TextStyle(color: Colors.white70, fontSize: 10),
                textAlign: TextAlign.center),
          ]),
        ),
      );
}

// ══════════════════════════════════════════════════════
class _ReservationList extends StatelessWidget {
  final List<dynamic> items;
  final Future<void> Function(int id, String statut) onUpdate;
  final bool showActions;

  const _ReservationList({
    required this.items,
    required this.onUpdate,
    required this.showActions,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.inbox_outlined, size: 48, color: Colors.grey),
          SizedBox(height: 8),
          Text('Aucune réservation', style: TextStyle(color: Colors.grey)),
        ]),
      );
    }
    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (_, i) => _ReservationCard(
          data: items[i],
          onUpdate: onUpdate,
          showActions: showActions,
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
class _ReservationCard extends StatefulWidget {
  final Map<String, dynamic> data;
  final Future<void> Function(int id, String statut) onUpdate;
  final bool showActions;

  const _ReservationCard({
    required this.data,
    required this.onUpdate,
    required this.showActions,
  });

  @override
  State<_ReservationCard> createState() => _ReservationCardState();
}

class _ReservationCardState extends State<_ReservationCard> {
  bool _busy = false;

  Map<String, dynamic> get d => widget.data;

  String get _statut => (d['statut'] ?? 'en_attente').toString().toLowerCase();
  bool get _isEnAttente => _statut == 'en_attente';
  bool get _isConfirmee => _statut == 'confirmee' || _statut == 'confirmée';
  bool get _isAnnulee => _statut == 'annulee' || _statut == 'annulée';

  Color get _statutColor {
    if (_isConfirmee) return Colors.green;
    if (_isAnnulee) return Colors.red;
    return Colors.orange;
  }

  String get _statutLabel {
    if (_isConfirmee) return 'Confirmée';
    if (_isAnnulee) return 'Annulée';
    if (_statut == 'terminee' || _statut == 'terminée') return 'Terminée';
    return 'En attente';
  }

  String _fmt(String? d) {
    if (d == null) return '—';
    try {
      return DateFormat('dd/MM/yyyy').format(DateTime.parse(d));
    } catch (_) {
      return d;
    }
  }

  Future<void> _confirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 8),
          Text('Confirmer la réservation'),
        ]),
        content: Text(
          'Confirmer la réservation #${d['id']} ?\n\nUn email de confirmation sera envoyé au client.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Confirmer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    await widget.onUpdate(d['id'] as int, 'confirmee');
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _refuse() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(children: [
          Icon(Icons.cancel, color: Colors.red),
          SizedBox(width: 8),
          Text('Annuler la réservation'),
        ]),
        content: Text(
          'Annuler la réservation #${d['id']} ?\n\nUn email d\'annulation sera envoyé au client.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Retour')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Annuler la résa',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    await widget.onUpdate(d['id'] as int, 'annulee');
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final marque = d['vehicle_marque'] ?? d['marque'] ?? '—';
    final modele = d['vehicle_modele'] ?? d['modele'] ?? '';
    final clientNom = d['client_nom'] ?? d['nom_client'] ?? '—';
    final clientEmail = d['client_email'] ?? d['email'] ?? '';
    final montant = d['montant_total'] ?? d['prix_total'] ?? 0;
    final acompte = d['acompte'] ?? 0;
    final imageUrl = d['vehicle_image'] ?? d['image_url'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: _isEnAttente
            ? Border.all(color: Colors.orange.shade300, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10)
        ],
      ),
      child: Column(children: [
        // ── Header ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _isEnAttente
                ? Colors.orange.shade50
                : const Color(0xFF1f4e79).withValues(alpha: 0.03),
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16), topRight: Radius.circular(16)),
            border: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1f4e79).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('#${d['id']}',
                  style: const TextStyle(
                      color: Color(0xFF1f4e79),
                      fontWeight: FontWeight.bold,
                      fontSize: 14)),
            ),
            const SizedBox(width: 10),
            // Statut badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _statutColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _statutColor.withValues(alpha: 0.3)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                      color: _statutColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Text(_statutLabel,
                    style: TextStyle(
                        color: _statutColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
            const Spacer(),
            Text(_fmt(d['date_debut']?.toString()),
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const Text(' → ', style: TextStyle(color: Colors.grey)),
            Text(_fmt(d['date_fin']?.toString()),
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ]),
        ),

        // ── Body ──
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Véhicule image
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: imageUrl.isNotEmpty
                  ? Image.network(imageUrl,
                      width: 80,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder())
                  : _placeholder(),
            ),
            const SizedBox(width: 14),
            // Infos
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Véhicule
                    Text('$marque $modele',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 6),
                    // Client
                    Row(children: [
                      const Icon(Icons.person_outline,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                          child: Text(clientNom,
                              style: const TextStyle(
                                  color: Colors.black87, fontSize: 13))),
                    ]),
                    if (clientEmail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(children: [
                        const Icon(Icons.email_outlined,
                            size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                            child: Text(clientEmail,
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12),
                                overflow: TextOverflow.ellipsis)),
                      ]),
                    ],
                    const SizedBox(height: 8),
                    // Montants
                    Row(children: [
                      _chip('${montant} DT', Colors.blue, 'Total'),
                      const SizedBox(width: 8),
                      _chip('${acompte} DT', Colors.orange, 'Acompte'),
                    ]),
                  ]),
            ),
          ]),
        ),

        // ── Actions (seulement pour en_attente ou all) ──
        if (widget.showActions && _isEnAttente)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16)),
              border: const Border(top: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Row(children: [
              const Icon(Icons.notifications_active_outlined,
                  size: 16, color: Colors.orange),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('Action requise',
                    style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
              // Refuser
              _busy
                  ? const SizedBox(
                      width: 80,
                      child: Center(
                          child: SizedBox(
                              width: 20,
                              height: 20,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2))))
                  : Row(children: [
                      GestureDetector(
                        onTap: _refuse,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Colors.red.withValues(alpha: 0.3)),
                          ),
                          child: const Text('Refuser',
                              style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Confirmer
                      GestureDetector(
                        onTap: _confirm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check,
                                    color: Colors.white, size: 16),
                                SizedBox(width: 4),
                                Text('Confirmer',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold)),
                              ]),
                        ),
                      ),
                    ]),
            ]),
          ),

        // ── Footer pour les autres statuts ──
        if (!_isEnAttente)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16)),
              border: const Border(top: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Row(children: [
              Icon(_isConfirmee ? Icons.check_circle : Icons.cancel,
                  size: 16, color: _statutColor),
              const SizedBox(width: 6),
              Text(
                _isConfirmee
                    ? 'Email de confirmation envoyé au client'
                    : _isAnnulee
                        ? 'Email d\'annulation envoyé au client'
                        : _statutLabel,
                style: TextStyle(
                    color: _statutColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500),
              ),
            ]),
          ),
      ]),
    );
  }

  Widget _placeholder() => Container(
      width: 80,
      height: 60,
      decoration: BoxDecoration(
          color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
      child: const Icon(Icons.directions_car, color: Colors.grey, size: 32));

  Widget _chip(String val, Color color, String label) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6)),
      child: Column(children: [
        Text(val,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        Text(label,
            style:
                TextStyle(color: color.withValues(alpha: 0.7), fontSize: 10)),
      ]));
}
