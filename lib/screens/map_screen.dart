import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../config/api_config.dart';
import '../services/auth_service.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kAmber = Color(0xFFD97706);
const _agencePos = LatLng(34.7312308, 10.7664114);

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  List<dynamic> _clients = [];
  DateTime? _lastUpdate;
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchLocations();
    // Auto-refresh toutes les 10s — identique à React
    _timer =
        Timer.periodic(const Duration(seconds: 10), (_) => _fetchLocations());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchLocations() async {
    try {
      final res = await http
          .get(
            Uri.parse('${ApiConfig.api}/location/all/'),
            headers: AuthService.authHeaders,
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200 && mounted) {
        setState(() {
          _clients = jsonDecode(utf8.decode(res.bodyBytes));
          _lastUpdate = DateTime.now();
          _loading = false;
        });
        if (_clients.isNotEmpty) _fitBounds();
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fitBounds() {
    if (_clients.isEmpty) return;
    final points = [
      _agencePos,
      ..._clients.map((c) => LatLng(
            (c['latitude'] as num).toDouble(),
            (c['longitude'] as num).toDouble(),
          )),
    ];
    final bounds = LatLngBounds.fromPoints(points);
    _mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(60)),
    );
  }

  String _timeSince(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final diff = DateTime.now()
          .difference(DateTime.parse(dateStr).toLocal())
          .inSeconds;
      if (diff < 60) return '${diff}s';
      if (diff < 3600) return '${(diff / 60).floor()}min';
      return '${(diff / 3600).floor()}h';
    } catch (_) {
      return '';
    }
  }

  String _fmtTime(DateTime? d) {
    if (d == null) return '';
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // ── Header
      Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('🗺️ Carte GPS — Suivi Clients',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: _kNavy)),
            const Spacer(),
            if (_clients.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFDE68A))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                          color: _kAmber, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text('${_clients.length} client(s) en direct',
                      style: const TextStyle(
                          color: _kAmber,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ]),
              )
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20)),
                child: const Text('Aucun client GPS actif',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
              ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _fetchLocations,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: _kNavy, borderRadius: BorderRadius.circular(8)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.refresh, color: Colors.white, size: 14),
                  SizedBox(width: 4),
                  Text('Actualiser',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ]),
          if (_lastUpdate != null) ...[
            const SizedBox(height: 3),
            Text('Actualisé ${_fmtTime(_lastUpdate)}',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
          ],
        ]),
      ),

      // ── Liste clients actifs
      if (_clients.isNotEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: const Color(0xFFFFFBEB),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _clients
                  .map((c) => Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFDE68A))),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                  color: _kAmber, shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          Text(c['client_name'] ?? '',
                              style: const TextStyle(
                                  color: _kNavy,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11)),
                          if ((c['telephone'] ?? '').isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Text('📞 ${c['telephone']}',
                                style: const TextStyle(
                                    color: Color(0xFF64748B), fontSize: 10)),
                          ],
                          const SizedBox(width: 6),
                          Text('il y a ${_timeSince(c['updated_at'])}',
                              style: const TextStyle(
                                  color: Color(0xFF94A3B8), fontSize: 10)),
                        ]),
                      ))
                  .toList(),
            ),
          ),
        ),

      // ── Carte OpenStreetMap
      Expanded(
        child: Stack(children: [
          FlutterMap(
            mapController: _mapController,
            options:
                const MapOptions(initialCenter: _agencePos, initialZoom: 10),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.waieb.car_rent',
              ),
              MarkerLayer(markers: [
                // ── Agence
                Marker(
                  point: _agencePos,
                  width: 160,
                  height: 70,
                  child: GestureDetector(
                    onTap: _showAgencePopup,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                            color: _kNavy,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 4)
                            ]),
                        child: const Text('🏢 Waieb Car Rent',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold)),
                      ),
                      const Icon(Icons.location_on, color: _kNavy, size: 28),
                    ]),
                  ),
                ),
                // ── Clients GPS
                ..._clients.map((c) {
                  final lat = (c['latitude'] as num).toDouble();
                  final lng = (c['longitude'] as num).toDouble();
                  return Marker(
                    point: LatLng(lat, lng),
                    width: 140,
                    height: 70,
                    child: GestureDetector(
                      onTap: () => _showClientPopup(c),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                              color: _kAmber,
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 4)
                              ]),
                          child: Text('📍 ${c['client_name'] ?? ''}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis),
                        ),
                        const Icon(Icons.person_pin_circle,
                            color: _kAmber, size: 28),
                      ]),
                    ),
                  );
                }),
              ]),
              const RichAttributionWidget(attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ]),
            ],
          ),

          // Overlay aucun client
          if (!_loading && _clients.isEmpty)
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 20)
                    ]),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('📡', style: TextStyle(fontSize: 36)),
                  const SizedBox(height: 10),
                  const Text('Aucun client GPS actif',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _kNavy,
                          fontSize: 15)),
                  const SizedBox(height: 5),
                  Text(
                      'Les clients doivent activer\nle partage GPS dans l\'app mobile',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                ]),
              ),
            ),

          // Boutons flottants
          Positioned(
            right: 12,
            bottom: 36,
            child: Column(children: [
              FloatingActionButton.small(
                  heroTag: 'fit',
                  backgroundColor: Colors.white,
                  onPressed: _fitBounds,
                  child:
                      const Icon(Icons.zoom_out_map, color: _kNavy, size: 18)),
              const SizedBox(height: 8),
              FloatingActionButton.small(
                  heroTag: 'agence',
                  backgroundColor: _kNavy,
                  onPressed: () => _mapController.move(_agencePos, 16),
                  child:
                      const Icon(Icons.store, color: Colors.white, size: 18)),
            ]),
          ),

          if (_loading)
            const Center(child: CircularProgressIndicator(color: _kNavy)),
        ]),
      ),

      // ── Légende
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0)))),
        child: Row(children: [
          const Text('🔵 Agence Sfax',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          const SizedBox(width: 16),
          const Text('🟠 Client GPS (position réelle)',
              style: TextStyle(
                  fontSize: 11, color: _kAmber, fontWeight: FontWeight.w600)),
          const Spacer(),
          const Text('Auto : 10s',
              style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
        ]),
      ),
    ]);
  }

  void _showAgencePopup() {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('🏢 Waieb Car Rent',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _kNavy,
                        fontSize: 15)),
                const SizedBox(height: 8),
                const Text('Rue Taher Sfar, Sfax 3000',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                const Text('📞 Lun-Sam 8h00-19h00',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Fermer'))
              ],
            ));
  }

  void _showClientPopup(Map<String, dynamic> c) {
    final lat = (c['latitude'] as num).toDouble();
    final lng = (c['longitude'] as num).toDouble();
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('📍 ${c['client_name'] ?? ''}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: _kAmber)),
                    const SizedBox(height: 10),
                    if ((c['telephone'] ?? '').isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text('📞 ${c['telephone']}',
                              style: const TextStyle(
                                  color: Color(0xFF64748B), fontSize: 13))),
                    Text('${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}',
                        style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            color: Color(0xFF94A3B8))),
                    const SizedBox(height: 4),
                    Text('🕐 Mis à jour il y a ${_timeSince(c['updated_at'])}',
                        style: const TextStyle(fontSize: 12, color: _kAmber)),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: _kNavy,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8))),
                        onPressed: () async {
                          final url = Uri.parse(
                              'https://www.google.com/maps?q=$lat,$lng');
                          if (await canLaunchUrl(url)) await launchUrl(url);
                        },
                        icon: const Icon(Icons.map,
                            color: Colors.white, size: 16),
                        label: const Text('📍 Voir sur Google Maps',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Fermer'))
              ],
            ));
  }
}
