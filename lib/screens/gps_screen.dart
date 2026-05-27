import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../services/location_service.dart';
import '../services/reservation_service.dart';
import '../models/reservation.dart';

const _kNavy = Color(0xFF1B3A6B);
const _agencePos = LatLng(34.7312308, 10.7664114);

class GpsScreen extends StatefulWidget {
  const GpsScreen({super.key});
  @override
  State<GpsScreen> createState() => _GpsScreenState();
}

class _GpsScreenState extends State<GpsScreen> {
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final svc = context.read<ReservationService>();
      context.read<LocationService>().startTrackingIfConfirmed(svc);
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocationService>();
    final svc = context.watch<ReservationService>();

    final confirmedResa =
        svc.all.where((r) => r.statut == ReservationStatut.confirmee).toList();

    final currentPos = loc.lastPosition != null
        ? LatLng(loc.lastPosition!.latitude, loc.lastPosition!.longitude)
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(children: [
        // Header
        Container(
          color: _kNavy,
          padding: EdgeInsets.fromLTRB(
              16, MediaQuery.of(context).padding.top + 12, 16, 16),
          child: Column(children: [
            Row(children: [
              const Icon(Icons.gps_fixed, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              const Expanded(
                  child: Text('Ma Localisation',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold))),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                    color: loc.isTracking
                        ? Colors.green.withValues(alpha: 0.25)
                        : Colors.red.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: loc.isTracking ? Colors.green : Colors.red)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: loc.isTracking ? Colors.green : Colors.red,
                          shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(loc.isTracking ? 'Actif' : 'Inactif',
                      style: TextStyle(
                          color: loc.isTracking ? Colors.green : Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ]),
              ),
            ]),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(loc.status,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          ]),
        ),

        // Banner
        if (confirmedResa.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.green.shade50,
            child: Row(children: [
              const Icon(Icons.directions_car, color: Colors.green, size: 18),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(
                      'Location active : ${confirmedResa.first.vehicleMarque} ${confirmedResa.first.vehicleModele}',
                      style: TextStyle(
                          color: Colors.green.shade800,
                          fontWeight: FontWeight.w600,
                          fontSize: 13))),
            ]),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.orange.shade50,
            child: Row(children: [
              Icon(Icons.info_outline, color: Colors.orange.shade700, size: 18),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(
                      'Le GPS s\'active automatiquement lors d\'une location confirmée.',
                      style: TextStyle(
                          color: Colors.orange.shade800, fontSize: 12))),
            ]),
          ),

        // Carte
        Expanded(
          child: Stack(children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                  initialCenter: currentPos ?? _agencePos, initialZoom: 14),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.waieb.car_rent',
                ),
                MarkerLayer(markers: [
                  // Agence
                  Marker(
                    point: _agencePos,
                    width: 150,
                    height: 70,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: _kNavy,
                            borderRadius: BorderRadius.circular(6)),
                        child: const Text('🏢 Agence',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold)),
                      ),
                      const Icon(Icons.store, color: _kNavy, size: 28),
                    ]),
                  ),
                  // Ma position
                  if (currentPos != null)
                    Marker(
                      point: currentPos,
                      width: 100,
                      height: 70,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(6)),
                          child: const Text('📍 Vous',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                        const Icon(Icons.person_pin_circle,
                            color: Colors.blue, size: 28),
                      ]),
                    ),
                ]),
                const RichAttributionWidget(attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ]),
              ],
            ),

            // Boutons flottants
            Positioned(
              right: 12,
              bottom: 12,
              child: Column(children: [
                if (currentPos != null) ...[
                  FloatingActionButton.small(
                      heroTag: 'me',
                      backgroundColor: _kNavy,
                      onPressed: () => _mapController.move(currentPos, 16),
                      child: const Icon(Icons.my_location,
                          color: Colors.white, size: 18)),
                  const SizedBox(height: 8),
                ],
                FloatingActionButton.small(
                    heroTag: 'agence',
                    backgroundColor: Colors.white,
                    onPressed: () => _mapController.move(_agencePos, 16),
                    child: const Icon(Icons.store, color: _kNavy, size: 18)),
              ]),
            ),
          ]),
        ),

        // Contrôles
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Column(children: [
            if (loc.lastPosition != null)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FA),
                    borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  const Icon(Icons.location_on, color: _kNavy, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(
                          'Lat: ${loc.lastPosition!.latitude.toStringAsFixed(5)}'
                          '  Lng: ${loc.lastPosition!.longitude.toStringAsFixed(5)}',
                          style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              color: Colors.grey))),
                ]),
              ),
            Row(children: [
              Expanded(
                  child: ElevatedButton.icon(
                      onPressed: loc.isTracking
                          ? null
                          : () =>
                              context.read<LocationService>().startTracking(),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          disabledBackgroundColor: Colors.grey.shade200,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 12)),
                      icon: const Icon(Icons.play_arrow,
                          color: Colors.white, size: 18),
                      label: const Text('Démarrer',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)))),
              const SizedBox(width: 12),
              Expanded(
                  child: ElevatedButton.icon(
                      onPressed: !loc.isTracking
                          ? null
                          : () =>
                              context.read<LocationService>().stopTracking(),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          disabledBackgroundColor: Colors.grey.shade200,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 12)),
                      icon:
                          const Icon(Icons.stop, color: Colors.white, size: 18),
                      label: const Text('Arrêter',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)))),
            ]),
            const SizedBox(height: 8),
            Text('Position envoyée toutes les 30 secondes à l\'agence',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                textAlign: TextAlign.center),
          ]),
        ),
      ]),
    );
  }
}
