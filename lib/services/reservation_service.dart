import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/reservation.dart';
import '../config/api_config.dart';
import 'auth_service.dart';

class ReservationService extends ChangeNotifier {
  final List<Reservation> _reservations = [];
  bool _isLoading = false;

  List<Reservation> get all => List.unmodifiable(_reservations);
  bool get isLoading => _isLoading;

  List<DateTime> bookedDates(int vehicleId) {
    final dates = <DateTime>[];
    for (final r in _reservations.where((r) =>
        r.vehicleId == vehicleId && r.statut != ReservationStatut.annulee)) {
      var d = r.dateDebut;
      while (!d.isAfter(r.dateFin)) {
        dates.add(DateTime(d.year, d.month, d.day));
        d = d.add(const Duration(days: 1));
      }
    }
    return dates;
  }

  Future<void> loadReservations({String? statut}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http
          .get(
            Uri.parse(ApiConfig.reservations),
            headers: AuthService.authHeaders,
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _reservations.clear();
        for (final json in data) {
          try {
            _reservations.add(_fromJson(json));
          } catch (_) {}
        }
      }
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>> create({
    required int vehicleId,
    required DateTime dateDebut,
    required DateTime dateFin,
    required String modePaiement,
    DateTime? rdvEspeces,
    int userId = 3,
    String vehicleMarque = '',
    String vehicleModele = '',
    String vehicleImage = '',
    double prixJournalier = 0,
  }) async {
    // ── Use client_id (rentals_client.id) for Django reservation
    // Falls back to userId if no client profile exists
    final clientId =
        AuthService.currentClientId ?? AuthService.currentUserId ?? userId;

    final jours = dateFin.difference(dateDebut).inDays.clamp(1, 999);
    final prixTotal = prixJournalier * jours;
    final acompte = prixTotal * 0.10;
    final mode = modePaiement == 'carte'
        ? ModePaiement.carteEnLigne
        : ModePaiement.especesRdv;
    final statutVal = modePaiement == 'carte'
        ? ReservationStatut.confirmee
        : ReservationStatut.enAttente;

    int newId = _reservations.length + 1;
    try {
      final response = await http
          .post(
            Uri.parse(ApiConfig.reservations),
            headers: AuthService.authHeaders,
            body: jsonEncode({
              'vehicle': vehicleId,
              'client': clientId, // ← rentals_client.id
              'date_debut': _fmt(dateDebut),
              'date_fin': _fmt(dateFin),
              'montant_total': prixTotal.toStringAsFixed(2),
              'acompte': acompte.toStringAsFixed(2),
              'caution': '0',
              'statut': _statutToApi(statutVal),
              'notes': '',
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        newId = data['id'] ?? newId;
      }
    } catch (_) {}

    final reservation = Reservation(
      id: newId,
      userId: AuthService.currentUserId ?? userId,
      vehicleId: vehicleId,
      vehicleMarque: vehicleMarque,
      vehicleModele: vehicleModele,
      vehicleImage: vehicleImage,
      dateDebut: dateDebut,
      dateFin: dateFin,
      prixTotal: prixTotal,
      modePaiement: mode,
      statut: statutVal,
      rdvEspeces: rdvEspeces,
      clientNom: null,
      clientEmail: null,
      clientTel: null,
      acomptePaye: modePaiement == 'carte',
    );

    _reservations.add(reservation);
    notifyListeners();
    return {'success': true, 'reservation': reservation, 'id': newId};
  }

  Future<bool> confirmer(int id) async {
    final idx = _reservations.indexWhere((r) => r.id == id);
    if (idx == -1) return false;
    try {
      await http
          .patch(
            Uri.parse('${ApiConfig.reservations}$id/'),
            headers: AuthService.authHeaders,
            body: jsonEncode({'statut': 'confirmée'}),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
    _reservations[idx].statut = ReservationStatut.confirmee;
    notifyListeners();
    return true;
  }

  Future<bool> refuse(int id) async {
    final idx = _reservations.indexWhere((r) => r.id == id);
    if (idx == -1) return false;
    try {
      await http
          .patch(
            Uri.parse('${ApiConfig.reservations}$id/'),
            headers: AuthService.authHeaders,
            body: jsonEncode({'statut': 'annulée'}),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
    _reservations[idx].statut = ReservationStatut.annulee;
    notifyListeners();
    return true;
  }

  Future<bool> annuler(int id) async => refuse(id);
  Future<bool> cancel(int id) async => refuse(id);
  Future<bool> confirm(int id) async => confirmer(id);

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _statutToApi(ReservationStatut s) {
    switch (s) {
      case ReservationStatut.confirmee:
        return 'confirmée';
      case ReservationStatut.annulee:
        return 'annulée';
      case ReservationStatut.terminee:
        return 'terminée';
      default:
        return 'en_attente';
    }
  }

  Reservation _fromJson(Map<String, dynamic> json) {
    ReservationStatut statut;
    switch (json['statut'] ?? '') {
      case 'confirmée':
        statut = ReservationStatut.confirmee;
        break;
      case 'annulée':
        statut = ReservationStatut.annulee;
        break;
      case 'terminée':
        statut = ReservationStatut.terminee;
        break;
      default:
        statut = ReservationStatut.enAttente;
    }

    final vd = json['vehicle_details'];
    final vehicleMarque = json['vehicle_marque'] ?? vd?['marque'] ?? '';
    final vehicleModele = json['vehicle_modele'] ?? vd?['modele'] ?? '';
    String vehicleImage = json['vehicle_image'] ?? '';
    if (vehicleImage.isEmpty && vd?['photo'] != null) {
      final p = vd!['photo'].toString();
      vehicleImage = p.startsWith('http') ? p : 'http://localhost:8000$p';
    }

    final cd = json['client_details'];
    String? clientNom;
    String? clientEmail;
    String? clientTel;
    if (cd != null) {
      final p = cd['prenom'] ?? '';
      final n = cd['nom'] ?? '';
      clientNom = '$p $n'.trim().isNotEmpty ? '$p $n'.trim() : null;
      clientEmail = cd['email'];
      clientTel = cd['telephone'];
    }
    clientNom ??= json['client_nom']?.toString().isNotEmpty == true
        ? json['client_nom'].toString()
        : 'Client #${json['client'] ?? ''}';

    return Reservation(
      id: json['id'] ?? 0,
      userId: json['client'] ?? 0,
      vehicleId: json['vehicle'] ?? 0,
      vehicleMarque: vehicleMarque,
      vehicleModele: vehicleModele,
      vehicleImage: vehicleImage,
      dateDebut: DateTime.parse(json['date_debut']),
      dateFin: DateTime.parse(json['date_fin']),
      prixTotal: double.tryParse(json['montant_total']?.toString() ?? '0') ?? 0,
      modePaiement: ModePaiement.especesRdv,
      statut: statut,
      clientNom: clientNom,
      clientEmail: clientEmail,
      clientTel: clientTel,
      acomptePaye: false,
    );
  }
}
