import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../config/api_config.dart';

class AuthService extends ChangeNotifier {
  AppUser? _currentUser;
  String? _token;

  bool get isLoggedIn => _currentUser != null;
  AppUser? get currentUser => _currentUser;
  String? get token => _token;

  static String? _staticToken;
  static int? _staticUserId;
  static int? _staticClientId;
  static String? _staticUsername;

  static int? get currentUserId => _staticUserId;
  static int? get currentClientId => _staticClientId;

  static Map<String, String> get authHeaders => {
        'Content-Type': 'application/json',
        if (_staticToken != null) 'Authorization': 'Bearer $_staticToken',
      };

  Future<String?> login(String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.login),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'username': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _token = data['access'];
        _staticToken = _token;
        _staticClientId = null;
        _staticUsername = email;

        final userRes = await http
            .get(
              Uri.parse(ApiConfig.me),
              headers: authHeaders,
            )
            .timeout(const Duration(seconds: 10));

        if (userRes.statusCode == 200) {
          final u = jsonDecode(userRes.body);
          UserRole role = UserRole.client;
          final roleStr = u['role'] ?? '';
          if (roleStr == 'admin') role = UserRole.admin;
          if (roleStr == 'employee') role = UserRole.employee;
          if (roleStr == 'client') role = UserRole.client;

          _currentUser = AppUser(
            id: u['id'] ?? 0,
            nom: u['nom'] ?? '',
            prenom: u['prenom'] ?? '',
            email: u['email'] ?? email,
            role: role,
            telephone: u['telephone'] ?? '',
          );
          _staticUserId = _currentUser?.id;
          _staticClientId = u['client_id'];
          _staticUsername = u['username'] ?? email;
        }
        notifyListeners();
        return null;
      } else {
        try {
          final err = jsonDecode(response.body);
          return err['detail'] ??
              err['non_field_errors']?[0] ??
              'Identifiants incorrects';
        } catch (_) {
          return 'Identifiants incorrects';
        }
      }
    } on Exception catch (e) {
      return 'Erreur connexion: verifiez votre internet. ($e)';
    }
  }

  Future<String?> forgotPassword(String email) async {
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.forgotPassword),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) return null;
      try {
        final err = jsonDecode(response.body);
        return err['detail'] ?? 'Erreur serveur';
      } catch (_) {
        return 'Erreur serveur (${response.statusCode})';
      }
    } on Exception catch (e) {
      return 'Erreur connexion ($e)';
    }
  }

  Future<String?> register({
    required String nom,
    required String prenom,
    required String email,
    required String telephone,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.users),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': email,
              'password': password,
              'nom': nom,
              'prenom': prenom,
              'email': email,
              'telephone': telephone,
              'role': 'client',
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 201) return await login(email, password);

      try {
        final body = jsonDecode(response.body);
        if (body is Map) {
          if (body.containsKey('detail')) return body['detail'].toString();
          if (body.containsKey('username')) return 'Email deja utilise';
          if (body.containsKey('email')) return 'Email deja utilise';
          if (body.containsKey('password')) return 'Mot de passe trop faible';
          final first = body.values.first;
          if (first is List) return first.first.toString();
          if (first is String) return first;
        }
      } catch (_) {}
      return 'Erreur inscription (${response.statusCode})';
    } on Exception catch (e) {
      return 'Serveur inaccessible ($e)';
    }
  }

  Future<void> loadCachedUser() async {}

  Future<void> updateNotifPrefs({bool? email, bool? sms}) async {
    notifyListeners();
  }

  /// Verify old password first, then update to new password
  Future<bool> changePassword(String oldPassword, String newPassword) async {
    try {
      if (_staticUserId == null ||
          _staticToken == null ||
          _staticUsername == null) return false;

      // Step 1: verify old password by trying to login
      final verifyRes = await http
          .post(
            Uri.parse(ApiConfig.login),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(
                {'username': _staticUsername, 'password': oldPassword}),
          )
          .timeout(const Duration(seconds: 10));

      if (verifyRes.statusCode != 200) return false; // old password wrong

      // Step 2: update to new password
      final updateRes = await http
          .patch(
            Uri.parse('${ApiConfig.users}$_staticUserId/'),
            headers: authHeaders,
            body: jsonEncode({'password': newPassword}),
          )
          .timeout(const Duration(seconds: 10));

      return updateRes.statusCode == 200;
    } catch (e) {
      print('[changePassword] error: $e');
      return false;
    }
  }

  Future<void> updateProfile(
      {String? nom, String? prenom, String? telephone}) async {
    try {
      if (_staticUserId == null || _staticToken == null) return;
      final body = <String, dynamic>{};
      if (nom != null) body['nom'] = nom;
      if (prenom != null) body['prenom'] = prenom;
      if (telephone != null) body['telephone'] = telephone;
      final response = await http
          .patch(
            Uri.parse('${ApiConfig.users}$_staticUserId/'),
            headers: authHeaders,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final u = jsonDecode(response.body);
        _currentUser = AppUser(
          id: _currentUser!.id,
          nom: u['nom'] ?? _currentUser!.nom,
          prenom: u['prenom'] ?? _currentUser!.prenom,
          email: _currentUser!.email,
          role: _currentUser!.role,
          telephone: u['telephone'] ?? _currentUser!.telephone,
        );
        notifyListeners();
      }
    } catch (e) {
      print('[updateProfile] error: $e');
    }
  }

  void logout() {
    _currentUser = null;
    _token = null;
    _staticToken = null;
    _staticUserId = null;
    _staticClientId = null;
    _staticUsername = null;
    notifyListeners();
  }
}
