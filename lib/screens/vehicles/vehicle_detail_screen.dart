import 'package:flutter/material.dart';
import '../../models/vehicle.dart';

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
    v.imageUrl.replaceFirst('http://127.0.0.1:8000',
        'https://web-production-e6e97.up.railway.app') ??
    'https://images.unsplash.com/photo-1503376780353-7e6692767b70?w=500&q=80';

class VehicleDetailScreen extends StatelessWidget {
  final Vehicle vehicle;
  const VehicleDetailScreen({super.key, required this.vehicle});

  @override
  Widget build(BuildContext context) {
    final v = vehicle;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
          backgroundColor: const Color(0xFF1B3A6B),
          foregroundColor: Colors.white,
          title: Text('${v.marque} ${v.modele}'),
          elevation: 0),
      body: SingleChildScrollView(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Photo
        SizedBox(
            width: double.infinity,
            height: 220,
            child: Image.network(_getPhoto(v),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey.shade200,
                    child: const Center(
                        child: Icon(Icons.directions_car,
                            size: 80, color: Colors.grey))))),

        Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Titre + prix
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('${v.marque} ${v.modele}',
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A2535))),
                      Text(v.immatriculation,
                          style: const TextStyle(
                              color: Color(0xFF1B3A6B),
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                    ])),
                Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                        color: const Color(0xFF16A34A).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12)),
                    child: Text('${v.prixJournalier.toStringAsFixed(0)} DT/j',
                        style: const TextStyle(
                            color: Color(0xFF16A34A),
                            fontWeight: FontWeight.w800,
                            fontSize: 18))),
              ]),
              const SizedBox(height: 16),

              // Statut
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                      color: v.statut == 'disponible'
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(
                      v.statut == 'disponible' ? '✅ Disponible' : '🚗 Loué',
                      style: TextStyle(
                          color: v.statut == 'disponible'
                              ? const Color(0xFF16A34A)
                              : const Color(0xFF1B3A6B),
                          fontWeight: FontWeight.w700,
                          fontSize: 13))),
              const SizedBox(height: 16),

              // Specs
              Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8)
                      ]),
                  child: Column(children: [
                    _specRow(Icons.local_gas_station_outlined, 'Carburant',
                        v.carburant),
                    _specRow(Icons.people_outline, 'Places',
                        '${v.places} personnes'),
                    _specRow(
                        Icons.calendar_today_outlined, 'Année', '${v.annee}'),
                    _specRow(Icons.palette_outlined, 'Couleur', v.couleur),
                    _specRow(Icons.directions_car_outlined, 'Carrosserie',
                        v.carrosserie),
                  ])),

              if (v.description.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('Description',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 6),
                Text(v.description,
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 13, height: 1.5)),
              ],

              const SizedBox(height: 24),
              if (v.statut == 'disponible')
                SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1B3A6B),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12))),
                        child: const Text('Réserver ce véhicule',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15)))),
            ])),
      ])),
    );
  }

  Widget _specRow(IconData icon, String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, size: 18, color: const Color(0xFF1B3A6B)),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const Spacer(),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ]));
}
