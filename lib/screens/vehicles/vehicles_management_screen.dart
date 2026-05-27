import 'package:flutter/material.dart';
import '../../services/vehicle_service.dart';
import '../../models/vehicle.dart';
import '../vehicles/add_vehicle_screen.dart';

class VehiclesManagementScreen extends StatefulWidget {
  const VehiclesManagementScreen({super.key});
  @override
  State<VehiclesManagementScreen> createState() => _VehiclesManagementScreenState();
}

class _VehiclesManagementScreenState extends State<VehiclesManagementScreen> {
  final _searchCtrl = TextEditingController();
  String _filterStatut = 'tous';
  late List<Vehicle> _vehicles;

  @override
  void initState() {
    super.initState();
    _vehicles = VehicleService.getVehicles();
  }

  List<Vehicle> get _filtered => _vehicles.where((v) {
    final ms = '${v.marque} ${v.modele} ${v.immatriculation}'.toLowerCase().contains(_searchCtrl.text.toLowerCase());
    final mf = _filterStatut == 'tous' || v.statut == _filterStatut;
    return ms && mf;
  }).toList();

  int get _dispos => _vehicles.where((v) => v.statut == 'disponible').length;
  int get _loues => _vehicles.where((v) => v.statut == 'loue').length;
  int get _alertes => _vehicles.where((v) {
    final age = DateTime.now().year - v.annee + DateTime.now().month / 12;
    return age > 3.6;
  }).length;

  String _ageLabel(Vehicle v) {
    final age = DateTime.now().year - v.annee + DateTime.now().month / 12;
    return '${age.toStringAsFixed(1)} ans';
  }

  bool _isOld(Vehicle v) {
    final age = DateTime.now().year - v.annee + DateTime.now().month / 12;
    return age > 3.6;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: Column(children: [
        // HEADER
        Container(
          color: const Color(0xFF1f4e79),
          padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 10, 16, 16),
          child: Column(children: [
            Row(children: [
              const Icon(Icons.directions_car, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              const Text('Gestion des Vehicules', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddVehicleScreen())),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF1f4e79), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Ajouter un vehicule', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _stat('Total', '${_vehicles.length}', Icons.directions_car, Colors.white),
              const SizedBox(width: 8),
              _stat('Disponibles', '$_dispos', Icons.check_circle_outline, Colors.green.shade300),
              const SizedBox(width: 8),
              _stat('Loues', '$_loues', Icons.directions_car, Colors.blue.shade300),
              const SizedBox(width: 8),
              _stat('Alertes', '$_alertes', Icons.warning_outlined, Colors.red.shade300),
            ]),
          ])),

        // SEARCH + FILTRES
        Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          Row(children: [
            Expanded(child: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5)]),
              child: TextField(controller: _searchCtrl, onChanged: (_) => setState(() {}),
                decoration: InputDecoration(hintText: 'Rechercher par marque, modele, immatriculation...', hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13), prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 12))))),
          ]),
          const SizedBox(height: 10),
          SingleChildScrollView(scrollDirection: Axis.horizontal,
            child: Row(children: [
              _chip('tous', 'Tous les statuts'),
              const SizedBox(width: 8),
              _chip('disponible', 'Disponibles'),
              const SizedBox(width: 8),
              _chip('loue', 'Loues'),
              const SizedBox(width: 8),
              _chip('maintenance', 'Maintenance'),
            ])),
        ])),

        // GRILLE VEHICULES
        Expanded(child: _filtered.isEmpty
          ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.directions_car, size: 60, color: Colors.grey), SizedBox(height: 12), Text('Aucun vehicule trouve', style: TextStyle(color: Colors.grey))]))
          : GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, childAspectRatio: 0.72, mainAxisSpacing: 12, crossAxisSpacing: 12),
              itemCount: _filtered.length,
              itemBuilder: (_, i) => _buildVehicleCard(_filtered[i]))),
      ]),
    );
  }

  Widget _buildVehicleCard(Vehicle v) {
    final isOld = _isOld(v);
    Color statutColor;
    String statutLabel;
    switch (v.statut) {
      case 'disponible': statutColor = Colors.green; statutLabel = 'disponible'; break;
      case 'loue': statutColor = Colors.blue; statutLabel = 'loue'; break;
      default: statutColor = Colors.orange; statutLabel = 'maintenance';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10)],
        border: isOld ? Border.all(color: Colors.red.shade200, width: 1.5) : null,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Photo + statut
        Stack(children: [
          ClipRRect(borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
            child: Image.network(v.imageUrl, height: 110, width: double.infinity, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(height: 110, color: Colors.grey.shade200,
                child: const Center(child: Icon(Icons.directions_car, size: 40, color: Colors.grey))))),
          Positioned(top: 8, right: 8,
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: statutColor.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(12)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 5, height: 5, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text(statutLabel, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ]))),
          if (isOld) Positioned(top: 8, left: 8,
            child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(color: Colors.red.shade600, borderRadius: BorderRadius.circular(8)),
              child: const Text('A VENDRE', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)))),
        ]),

        // Infos vehicule
        Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${v.marque} ${v.modele}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text('${v.prixJournalier.toStringAsFixed(0)} DT/j', style: const TextStyle(color: Color(0xFF1f4e79), fontWeight: FontWeight.bold, fontSize: 12)),
          ]),
          const SizedBox(height: 3),
          Text(v.immatriculation, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
          const SizedBox(height: 6),
          Row(children: [
            _info(Icons.local_gas_station_outlined, v.carburant, Colors.grey),
            const SizedBox(width: 8),
            _info(Icons.people_outline, '${v.places} places', Colors.grey),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            _info(Icons.speed_outlined, '${v.vitesseMax} km/h', Colors.grey),
            const SizedBox(width: 8),
            _info(Icons.circle, v.couleur, Colors.grey),
          ]),
          const SizedBox(height: 6),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isOld ? Colors.red.shade50 : Colors.green.shade50,
              borderRadius: BorderRadius.circular(6)),
            child: Row(children: [
              Icon(isOld ? Icons.warning_amber : Icons.check_circle_outline, size: 12, color: isOld ? Colors.red : Colors.green),
              const SizedBox(width: 4),
              Expanded(child: Text(
                isOld ? '${_ageLabel(v)} — Eligible vente' : _ageLabel(v),
                style: TextStyle(color: isOld ? Colors.red : Colors.green, fontSize: 10, fontWeight: FontWeight.w600),
                maxLines: 1, overflow: TextOverflow.ellipsis)),
            ])),

          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddVehicleScreen(vehicle: {'immatriculation': v.immatriculation, 'marque': v.marque, 'modele': v.modele, 'annee': v.annee, 'couleur': v.couleur, 'prix_journalier': v.prixJournalier, 'places': v.places, 'statut': v.statut}))),
              child: Container(padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.edit_outlined, size: 14, color: Colors.blue), SizedBox(width: 4), Text('Modifier', style: TextStyle(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.w600))])))),
            const SizedBox(width: 6),
            Expanded(child: GestureDetector(
              onTap: () => _confirmerSuppression(v),
              child: Container(padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.delete_outline, size: 14, color: Colors.red), SizedBox(width: 4), Text('Supprimer', style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.w600))])))),
          ]),
        ])),
      ]),
    );
  }

  Widget _info(IconData icon, String label, Color color) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 11, color: color),
    const SizedBox(width: 2),
    Text(label, style: TextStyle(color: color, fontSize: 10)),
  ]);

  Widget _stat(String l, String v, IconData i, Color c) => Expanded(child: Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
    child: Column(children: [Icon(i, color: c, size: 16), const SizedBox(height: 2), Text(v, style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 16)), Text(l, style: const TextStyle(color: Colors.white60, fontSize: 9), textAlign: TextAlign.center)])));

  Widget _chip(String val, String label) {
    final sel = _filterStatut == val;
    return GestureDetector(onTap: () => setState(() => _filterStatut = val),
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(color: sel ? const Color(0xFF1f4e79) : Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: sel ? const Color(0xFF1f4e79) : Colors.grey.shade300)),
        child: Text(label, style: TextStyle(color: sel ? Colors.white : Colors.grey, fontSize: 12, fontWeight: FontWeight.w600))));
  }

  void _confirmerSuppression(Vehicle v) {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Supprimer le vehicule', style: TextStyle(color: Colors.red)),
      content: Text('Supprimer ${v.marque} ${v.modele} (${v.immatriculation}) ?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () { setState(() => _vehicles.removeWhere((x) => x.id == v.id)); Navigator.pop(context); },
          child: const Text('Supprimer', style: TextStyle(color: Colors.white))),
      ]));
  }
}
