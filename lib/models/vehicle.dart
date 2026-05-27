class Vehicle {
  final int id;
  final String marque;
  final String modele;
  final String immatriculation;
  final int annee;
  final String couleur;
  final List<String> couleursDisponibles;
  final double prixJournalier;
  final String statut;
  final String carrosserie;
  final int places;
  final int vitesseMax;
  final String carburant;
  final String imageUrl;
  final List<String> photos;
  final String description;

  Vehicle({required this.id, required this.marque, required this.modele,
    required this.immatriculation, required this.annee, required this.couleur,
    required this.couleursDisponibles, required this.prixJournalier,
    required this.statut, required this.carrosserie, required this.places,
    required this.vitesseMax, required this.carburant, required this.imageUrl,
    required this.photos, required this.description});

  factory Vehicle.fromJson(Map<String, dynamic> j) {
    List<String> parseList(dynamic v) {
      if (v == null) return [];
      if (v is List) return v.map((e) => e.toString()).toList();
      return [];
    }
    return Vehicle(
      id: j['id'] is int ? j['id'] : int.parse(j['id'].toString()),
      marque: j['marque'] ?? '', modele: j['modele'] ?? '',
      immatriculation: j['immatriculation'] ?? '',
      annee: j['annee'] is int ? j['annee'] : int.parse(j['annee'].toString()),
      couleur: j['couleur'] ?? '',
      couleursDisponibles: parseList(j['couleurs_disponibles']),
      prixJournalier: double.parse(j['prix_journalier'].toString()),
      statut: j['statut'] ?? 'disponible',
      carrosserie: j['carrosserie'] ?? '',
      places: j['places'] is int ? j['places'] : int.parse((j['places'] ?? 5).toString()),
      vitesseMax: j['vitesse_max'] is int ? j['vitesse_max'] : int.parse((j['vitesse_max'] ?? 180).toString()),
      carburant: j['carburant'] ?? '',
      imageUrl: j['image_url'] ?? '',
      photos: parseList(j['photos']),
      description: j['description'] ?? '',
    );
  }
}
