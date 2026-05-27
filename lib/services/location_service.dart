import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';
import 'reservation_service.dart';
import '../models/reservation.dart';

class LocationService extends ChangeNotifier {
  Timer? _timer;
  bool _isTracking = false;
  Position? _lastPosition;
  String _status = 'Inactif';

  bool get isTracking => _isTracking;
  Position? get lastPosition => _lastPosition;
  String get status => _status;

  Future<bool> requestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _status = 'GPS désactivé sur l\'appareil';
      notifyListeners();
      return false;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _status = 'Permission GPS refusée';
        notifyListeners();
        return false;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      _status = 'Permission GPS refusée — activez dans Paramètres';
      notifyListeners();
      return false;
    }
    return true;
  }

  Future<void> startTrackingIfConfirmed(ReservationService svc) async {
    final hasConfirmed =
        svc.all.any((r) => r.statut == ReservationStatut.confirmee);
    if (!hasConfirmed) {
      _status = 'Aucune réservation confirmée — GPS inactif';
      notifyListeners();
      return;
    }
    await startTracking();
  }

  Future<void> startTracking() async {
    if (_isTracking) return;
    final hasPermission = await requestPermission();
    if (!hasPermission) return;
    _isTracking = true;
    _status = 'Tracking actif — envoi toutes les 30s';
    notifyListeners();
    await _sendPosition();
    _timer = Timer.periodic(
        const Duration(seconds: 30), (_) async => await _sendPosition());
  }

  Future<void> stopTracking() async {
    _timer?.cancel();
    _timer = null;
    _isTracking = false;
    _status = 'Tracking arrêté';
    notifyListeners();
    try {
      await http
          .post(Uri.parse('${ApiConfig.api}/location/stop/'),
              headers: AuthService.authHeaders)
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<void> _sendPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high, distanceFilter: 10),
      ).timeout(const Duration(seconds: 10));
      _lastPosition = position;
      final res = await http
          .post(Uri.parse('${ApiConfig.api}/location/update/'),
              headers: AuthService.authHeaders,
              body: jsonEncode({
                'latitude': position.latitude,
                'longitude': position.longitude,
                'is_sharing': true,
              }))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final now = DateTime.now();
        _status =
            'Envoyé à ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      } else {
        _status = 'Erreur envoi (${res.statusCode})';
      }
      notifyListeners();
    } catch (e) {
      _status = 'Erreur GPS: $e';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
