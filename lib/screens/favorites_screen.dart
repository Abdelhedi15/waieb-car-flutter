import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/favorites_service.dart';
import '../services/vehicle_service.dart';
import '../models/vehicle.dart';
import 'reservation_screen.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kBg = Color(0xFFF5F7FA);

// ── Photos permanentes par immatriculation (imgbb)
const Map<String, String> _kVehiclePhotos = {
  '240TN5082': 'https://i.ibb.co/FZmVWK6/vec1.jpg',
  '259TN5651': 'https://i.ibb.co/F4SbDBMM/vec2.jpg',
  '243TN1422': 'https://i.ibb.co/gbw2JtTH/vec3.jpg',
  '236TN5648': 'https://i.ibb.co/0RJ31jBB/vec4.jpg',
  '234TN2126': 'https://i.ibb.co/prkyKtjv/vec5.jpg',
  '244TN7005': 'https://i.ibb.co/P81vS80/vec6.jpg',
  '251TN1694': 'https://i.ibb.co/5WBKGTGL/vec7.jpg',
  '252TN3310': 'https://i.ibb.co/9kNtVZGB/vec8.png',
  '253TN4421': 'https://i.ibb.co/jvRzYcDB/vec9.png',
  '254TN6632': 'https://i.ibb.co/hxvysSY4/vec10.png',
  '255TN7743': 'https://i.ibb.co/dsfz2VnP/vec11.png',
  '256TN8854': 'https://i.ibb.co/35ccmkFY/vec12.jpg',
};

String _getPhoto(Vehicle v) =>
    _kVehiclePhotos[v.immatriculation] ??
    v.imageUrl.replaceFirst(
        'http://127.0.0.1:8000', 'https://web-production-e6e97.up.railway.app');

// ── Map marque+modele → photo (pour les cas sans immatriculation)
String _getPhotoByMarqueModele(String marque, String modele, String fallback) {
  const Map<String, String> _mm = {
    'Mercedes Classe C': 'https://i.ibb.co/FZmVWK6/vec1.jpg',
    'Toyota RAV4': 'https://i.ibb.co/F4SbDBMM/vec2.jpg',
    'Skoda Fabia': 'https://i.ibb.co/gbw2JtTH/vec3.jpg',
    'Kia Rio': 'https://i.ibb.co/0RJ31jBB/vec4.jpg',
    'Dacia Duster': 'https://i.ibb.co/prkyKtjv/vec5.jpg',
    'Volkswagen Polo': 'https://i.ibb.co/P81vS80/vec6.jpg',
    'Renault Clio': 'https://i.ibb.co/5WBKGTGL/vec7.jpg',
    'SEAT Ibiza': 'https://i.ibb.co/9kNtVZGB/vec8.png',
    'Volkswagen Golf 7': 'https://i.ibb.co/jvRzYcDB/vec9.png',
    'Kia Picanto': 'https://i.ibb.co/hxvysSY4/vec10.png',
    'Hyundai i10': 'https://i.ibb.co/dsfz2VnP/vec11.png',
    'Peugeot 208': 'https://i.ibb.co/35ccmkFY/vec12.jpg',
  };
  return _mm['$marque $modele'] ??
      fallback.replaceFirst('http://127.0.0.1:8000',
          'https://web-production-e6e97.up.railway.app');
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<FavoritesService>();
    final vehicles = VehicleService.getVehicles();
    final favorites = vehicles.where((v) => svc.isFavorite(v.id)).toList();

    return Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
            backgroundColor: _kNavy,
            foregroundColor: Colors.white,
            title: Text('Mes Favoris (${favorites.length})',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            elevation: 0,
            actions: [
              if (favorites.isNotEmpty)
                TextButton(
                    onPressed: () => showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                                title: const Text('Vider les favoris ?'),
                                actions: [
                                  TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Annuler')),
                                  ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red),
                                      onPressed: () {
                                        context
                                            .read<FavoritesService>()
                                            .clear();
                                        Navigator.pop(context);
                                      },
                                      child: const Text('Vider',
                                          style:
                                              TextStyle(color: Colors.white))),
                                ])),
                    child: const Text('Vider',
                        style: TextStyle(color: Colors.white70))),
            ]),
        body: favorites.isEmpty
            ? Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.favorite_border,
                    size: 80, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                const Text('Aucun favori',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _kNavy)),
                const SizedBox(height: 8),
                const Text(
                    'Cliquez sur le coeur d\'un véhicule pour l\'ajouter',
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
              ]))
            : ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: favorites.length,
                itemBuilder: (_, i) => _FavoriteCard(vehicle: favorites[i])));
  }
}

class _FavoriteCard extends StatelessWidget {
  final Vehicle vehicle;
  const _FavoriteCard({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final svc = context.read<FavoritesService>();
    final v = vehicle;
    final dispo = v.statut == 'disponible';
    final photo = _getPhoto(v); // ← imgbb par immatriculation

    return Card(
        margin: const EdgeInsets.only(bottom: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 2,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Image avec imgbb
          ClipRRect(
              borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16), topRight: Radius.circular(16)),
              child: Image.network(photo,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _placeholder())),

          Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Titre + cœur
                    Row(children: [
                      Expanded(
                          child: Text('${v.marque} ${v.modele}',
                              style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: _kNavy))),
                      GestureDetector(
                          onTap: () => svc.toggle(v.id),
                          child: const Icon(Icons.favorite,
                              color: Colors.red, size: 24)),
                    ]),
                    const SizedBox(height: 6),

                    // Prix + statut
                    Row(children: [
                      Text('${v.prixJournalier.toStringAsFixed(0)} DT/jour',
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kNavy)),
                      const Spacer(),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                              color: dispo
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: dispo ? Colors.green : Colors.red)),
                          child: Text(dispo ? 'Disponible' : 'Indisponible',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: dispo ? Colors.green : Colors.red))),
                    ]),
                    const SizedBox(height: 8),

                    // Specs
                    Row(children: [
                      _chip(Icons.local_gas_station,
                          v.carburant.isNotEmpty ? v.carburant : 'essence'),
                      const SizedBox(width: 8),
                      _chip(Icons.people, '${v.places} pl'),
                      const SizedBox(width: 8),
                      _chip(Icons.calendar_today, '${v.annee}'),
                    ]),
                    const SizedBox(height: 8),
                    _chip(Icons.palette_outlined,
                        v.couleur.isNotEmpty ? v.couleur : '—'),
                    const SizedBox(height: 12),

                    // Boutons — VehicleDetailScreen supprimé, Réserver direct
                    SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                            onPressed: dispo
                                ? () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            ReservationScreen(vehicle: v)))
                                : null,
                            style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    dispo ? Colors.green : Colors.grey,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12)),
                            icon: const Icon(Icons.calendar_month,
                                size: 16, color: Colors.white),
                            label: Text(dispo ? 'Réserver' : 'Indisponible',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13)))),
                  ])),
        ]));
  }

  Widget _placeholder() => Container(
      height: 160,
      width: double.infinity,
      color: Colors.grey.shade200,
      child: const Icon(Icons.directions_car, size: 60, color: Colors.grey));

  Widget _chip(IconData icon, String label) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: Colors.grey),
        const SizedBox(width: 3),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]);
}
