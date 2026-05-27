enum ReservationStatut { enAttente, confirmee, annulee, terminee }
enum ModePaiement { carteEnLigne, especesRdv }

class Reservation {
  final int id;
  final int vehicleId;
  final int userId;
  final DateTime dateDebut;
  final DateTime dateFin;
  final double prixTotal;
  ReservationStatut statut;
  final String vehicleMarque;
  final String vehicleModele;
  final String vehicleImage;
  final ModePaiement modePaiement;
  bool acomptePaye;
  DateTime? rdvEspeces;
  final String? clientNom;
  final String? clientEmail;
  final String? clientTel;

  Reservation({
    required this.id,
    required this.vehicleId,
    required this.userId,
    required this.dateDebut,
    required this.dateFin,
    required this.prixTotal,
    required this.statut,
    required this.vehicleMarque,
    required this.vehicleModele,
    required this.vehicleImage,
    required this.modePaiement,
    this.acomptePaye = false,
    this.rdvEspeces,
    this.clientNom,
    this.clientEmail,
    this.clientTel,
  });

  int get nombreJours => dateFin.difference(dateDebut).inDays;
  double get resteAPayer => prixTotal - (acomptePaye ? 50.0 : 0.0);

  factory Reservation.fromJson(Map<String, dynamic> j) {
    ReservationStatut st;
    switch (j['statut']) {
      case 'confirmee': st = ReservationStatut.confirmee; break;
      case 'annulee':   st = ReservationStatut.annulee; break;
      case 'terminee':  st = ReservationStatut.terminee; break;
      default:          st = ReservationStatut.enAttente;
    }
    final ModePaiement mode = j['mode_paiement'] == 'carte_en_ligne'
        ? ModePaiement.carteEnLigne
        : ModePaiement.especesRdv;
    return Reservation(
      id: j['id'] is int ? j['id'] : int.parse(j['id'].toString()),
      vehicleId: j['vehicle_id'] is int ? j['vehicle_id'] : int.parse(j['vehicle_id'].toString()),
      userId: j['user_id'] is int ? j['user_id'] : int.parse(j['user_id'].toString()),
      dateDebut: DateTime.parse(j['date_debut']),
      dateFin: DateTime.parse(j['date_fin']),
      prixTotal: double.parse(j['prix_total'].toString()),
      statut: st,
      vehicleMarque: j['marque'] ?? '',
      vehicleModele: j['modele'] ?? '',
      vehicleImage: j['image_url'] ?? '',
      modePaiement: mode,
      acomptePaye: j['acompte_paye'] == 1 || j['acompte_paye'] == true,
      rdvEspeces: j['rdv_especes'] != null ? DateTime.parse(j['rdv_especes']) : null,
      clientNom: j['nom'] != null ? '${j['prenom']} ${j['nom']}' : null,
      clientEmail: j['email'],
      clientTel: j['telephone'],
    );
  }
}
