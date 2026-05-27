import 'package:flutter/material.dart';
import '../../models/vehicle.dart';

class VehicleDetailScreen extends StatelessWidget {
  final Vehicle vehicle;

  const VehicleDetailScreen({super.key, required this.vehicle});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(vehicle.modele)),
      body: Column(
        children: [
          Image.network(vehicle.imageUrl),
          Text(vehicle.marque),
          Text('${vehicle.prixJournalier} DT'),
        ],
      ),
    );
  }
}