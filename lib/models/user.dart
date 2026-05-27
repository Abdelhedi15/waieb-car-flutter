enum UserRole { client, employee, admin }

class AppUser {
  final int id;
  final String nom;
  final String prenom;
  final String email;
  final String telephone;
  final UserRole role;
  final String? photoUrl;
  bool notifEmail;
  bool notifSms;

  AppUser({required this.id, required this.nom, required this.prenom,
    required this.email, required this.telephone, required this.role,
    this.photoUrl, this.notifEmail = true, this.notifSms = true});

  String get fullName => '$prenom $nom';
  bool get isAdmin => role == UserRole.admin;
  bool get isEmployee => role == UserRole.employee;
  bool get isClient => role == UserRole.client;

  factory AppUser.fromJson(Map<String, dynamic> j) {
    UserRole r;
    switch (j['role']) {
      case 'admin': r = UserRole.admin; break;
      case 'employee': r = UserRole.employee; break;
      default: r = UserRole.client;
    }
    return AppUser(
      id: j['id'] is int ? j['id'] : int.parse(j['id'].toString()),
      nom: j['nom'] ?? '', prenom: j['prenom'] ?? '',
      email: j['email'] ?? '', telephone: j['telephone'] ?? '',
      role: r, photoUrl: j['photo_url'],
      notifEmail: j['notif_email'] == true || j['notif_email'] == 1,
      notifSms: j['notif_sms'] == true || j['notif_sms'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'nom': nom, 'prenom': prenom, 'email': email,
    'telephone': telephone, 'role': role.name,
    'photo_url': photoUrl, 'notif_email': notifEmail, 'notif_sms': notifSms,
  };
}
