// lib/services/api_service.dart
// Service HTTP qui connecte Flutter au backend PHP/MySQL

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/vehicle.dart';
import '../models/reservation.dart';

class ApiService {
  // â”€â”€ URL de base â€” adapter si besoin
  static const String baseUrl = 'http://localhost/waieb_car_api';

  // â”€â”€ ClÃ© de stockage du token
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // TOKEN
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // HEADERS
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  static Future<Map<String, String>> _headers({bool auth = false}) async {
    final h = {'Content-Type': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // AUTH
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    try {
      final resp = await http
          .post(
            Uri.parse('$baseUrl/controllers/auth.php?action=login'),
            headers: await _headers(),
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(resp.body);
      if (data['success'] == true) {
        await saveToken(data['token']);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, jsonEncode(data['user']));
      }
      return data;
    } catch (e) {
      return {'success': false, 'message': 'Impossible de joindre le serveur'};
    }
  }

  static Future<Map<String, dynamic>> register({
    required String nom,
    required String prenom,
    required String email,
    required String telephone,
    required String password,
  }) async {
    try {
      final resp = await http
          .post(
            Uri.parse('$baseUrl/controllers/auth.php?action=register'),
            headers: await _headers(),
            body: jsonEncode({
              'nom': nom,
              'prenom': prenom,
              'email': email,
              'telephone': telephone,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(resp.body);
      if (data['success'] == true) {
        await saveToken(data['token']);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_userKey, jsonEncode(data['user']));
      }
      return data;
    } catch (e) {
      return {'success': false, 'message': 'Impossible de joindre le serveur'};
    }
  }

  static Future<Map<String, dynamic>> changePassword(
      String oldPass, String newPass) async {
    try {
      final resp = await http
          .post(
            Uri.parse('$baseUrl/controllers/auth.php?action=change-password'),
            headers: await _headers(auth: true),
            body: jsonEncode({
              'old_password': oldPass,
              'new_password': newPass,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(resp.body);
    } catch (e) {
      return {'success': false, 'message': 'Erreur reseau'};
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String nom,
    required String prenom,
    required String telephone,
    required bool notifEmail,
    required bool notifSms,
  }) async {
    try {
      final resp = await http
          .put(
            Uri.parse('$baseUrl/controllers/auth.php?action=profile'),
            headers: await _headers(auth: true),
            body: jsonEncode({
              'nom': nom,
              'prenom': prenom,
              'telephone': telephone,
              'notif_email': notifEmail ? 1 : 0,
              'notif_sms': notifSms ? 1 : 0,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(resp.body);
    } catch (e) {
      return {'success': false, 'message': 'Erreur reseau'};
    }
  }

  // RÃ©cupÃ©rer l'utilisateur stockÃ© localement
  static Future<AppUser?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null) return null;
    return AppUser.fromJson(jsonDecode(raw));
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // VÃ‰HICULES
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  static Future<List<Vehicle>> getVehicles({
    String? statut,
    String? carrosserie,
    String? search,
  }) async {
    try {
      final params = <String, String>{};
      if (statut != null) params['statut'] = statut;
      if (carrosserie != null) params['carrosserie'] = carrosserie;
      if (search != null) params['search'] = search;

      final uri = Uri.parse('$baseUrl/controllers/vehicles.php')
          .replace(queryParameters: params);
      final resp = await http
          .get(uri, headers: await _headers())
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(resp.body);
      if (data['success'] == true) {
        return (data['vehicles'] as List)
            .map((v) => Vehicle.fromJson(v))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Vehicle?> getVehicle(int id) async {
    try {
      final resp = await http
          .get(
            Uri.parse('$baseUrl/controllers/vehicles.php?id=$id'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(resp.body);
      if (data['success'] == true) {
        return Vehicle.fromJson(data['vehicle']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<List<DateTime>> getBookedDates(int vehicleId) async {
    try {
      final resp = await http
          .get(
            Uri.parse('$baseUrl/controllers/vehicles.php?booked=$vehicleId'),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(resp.body);
      if (data['success'] == true) {
        return (data['dates'] as List)
            .map((d) => DateTime.parse(d))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // RÃ‰SERVATIONS
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  static Future<List<Reservation>> getReservations({String? statut}) async {
    try {
      final params = <String, String>{};
      if (statut != null) params['statut'] = statut;
      final uri = Uri.parse('$baseUrl/controllers/reservations.php')
          .replace(queryParameters: params);
      final resp = await http
          .get(uri, headers: await _headers(auth: true))
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(resp.body);
      if (data['success'] == true) {
        return (data['reservations'] as List)
            .map((r) => Reservation.fromJson(r))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> createReservation({
    required int vehicleId,
    required DateTime dateDebut,
    required DateTime dateFin,
    required String modePaiement,
    DateTime? rdvEspeces,
  }) async {
    try {
      final body = {
        'vehicle_id': vehicleId,
        'date_debut': dateDebut.toIso8601String().substring(0, 10),
        'date_fin': dateFin.toIso8601String().substring(0, 10),
        'mode_paiement': modePaiement,
        if (rdvEspeces != null)
          'rdv_especes': rdvEspeces.toIso8601String(),
      };
      final resp = await http
          .post(
            Uri.parse('$baseUrl/controllers/reservations.php'),
            headers: await _headers(auth: true),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(resp.body);
    } catch (e) {
      return {'success': false, 'message': 'Erreur reseau'};
    }
  }

  static Future<Map<String, dynamic>> updateReservationStatut(
      int id, String statut) async {
    try {
      final resp = await http
          .put(
            Uri.parse('$baseUrl/controllers/reservations.php?id=$id'),
            headers: await _headers(auth: true),
            body: jsonEncode({'statut': statut}),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(resp.body);
    } catch (e) {
      return {'success': false, 'message': 'Erreur reseau'};
    }
  }

  static Future<Map<String, dynamic>> cancelReservation(int id) async {
    try {
      final resp = await http
          .delete(
            Uri.parse('$baseUrl/controllers/reservations.php?id=$id'),
            headers: await _headers(auth: true),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(resp.body);
    } catch (e) {
      return {'success': false, 'message': 'Erreur reseau'};
    }
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // NOTIFICATIONS
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  static Future<Map<String, dynamic>> getNotifications() async {
    try {
      final resp = await http
          .get(
            Uri.parse('$baseUrl/controllers/notifications.php'),
            headers: await _headers(auth: true),
          )
          .timeout(const Duration(seconds: 10));
      return jsonDecode(resp.body);
    } catch (e) {
      return {'success': false, 'notifications': [], 'unread_count': 0};
    }
  }

  static Future<void> markNotificationsRead() async {
    try {
      await http.put(
        Uri.parse('$baseUrl/controllers/notifications.php'),
        headers: await _headers(auth: true),
      );
    } catch (_) {}
  }
}
