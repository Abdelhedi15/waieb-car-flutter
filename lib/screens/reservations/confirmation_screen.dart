import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/reservation.dart';
import '../../models/vehicle.dart';
import '../home_screen.dart';

class ConfirmationScreen extends StatelessWidget {
  final Reservation reservation;
  final Vehicle vehicle;
  final String? banque;
  const ConfirmationScreen({super.key, required this.reservation, required this.vehicle, this.banque});

  double get _ht => reservation.prixTotal / 1.19;
  double get _tva => reservation.prixTotal - _ht;
  int get _jours => reservation.nombreJours;

  @override
  Widget build(BuildContext context) {
    final carte = reservation.modePaiement == ModePaiement.carteEnLigne;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1f4e79),
        foregroundColor: Colors.white,
        title: const Text('Confirmation'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: carte ? Colors.green.shade50 : Colors.orange.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(carte ? Icons.check_circle : Icons.event_available,
                  size: 48, color: carte ? Colors.green : Colors.orange),
            ),
            const SizedBox(height: 12),
            Text(carte ? 'Reservation confirmee !' : 'RDV enregistre !',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              carte
                  ? 'Acompte 50 DT debite${banque != null ? " par $banque" : ""}'
                  : reservation.rdvEspeces != null
                      ? 'RDV le ${DateFormat("dd/MM/yyyy").format(reservation.rdvEspeces!)} a ${reservation.rdvEspeces!.hour}h${reservation.rdvEspeces!.minute.toString().padLeft(2, "0")}'
                      : 'En attente de confirmation',
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // CONTRAT
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Color(0xFF1f4e79),
                      borderRadius: BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14)),
                    ),
                    child: const Column(children: [
                      Icon(Icons.directions_car, color: Colors.white, size: 28),
                      Text('WAIEB CAR', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2)),
                      Text('RENT A CAR', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Text('Sfax, Tunisie', style: TextStyle(color: Colors.white60, fontSize: 11)),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(child: Text(
                          'CONTRAT N° ${reservation.id.toString().substring(reservation.id.toString().length > 6 ? reservation.id.toString().length - 6 : 0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                        const SizedBox(height: 16),
                        const Text('VEHICULE', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1f4e79), fontSize: 12)),
                        const Divider(),
                        _row('Marque / Modele', '${vehicle.marque} ${vehicle.modele}'),
                        _row('Matricule', vehicle.immatriculation),
                        _row('Annee', vehicle.annee.toString()),
                        _row('Carburant', vehicle.carburant),
                        const SizedBox(height: 12),
                        const Text('DUREE DE LOCATION', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1f4e79), fontSize: 12)),
                        const Divider(),
                        _row('Date debut', DateFormat('dd/MM/yyyy').format(reservation.dateDebut)),
                        _row('Date fin', DateFormat('dd/MM/yyyy').format(reservation.dateFin)),
                        _row('Nombre de jours', '$_jours jours'),
                        _row('Kilometrage', '400 km/jour max'),
                        const SizedBox(height: 12),
                        const Text('PAIEMENT', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1f4e79), fontSize: 12)),
                        const Divider(),
                        _row('Mode', reservation.modePaiement == ModePaiement.carteEnLigne ? 'Carte (${banque ?? ""})' : 'Especes'),
                        _row('Acompte verse', '50.000 DT'),
                        _row('Reste a payer', '${reservation.resteAPayer.toStringAsFixed(3)} DT'),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
                          child: const Text('Kilometre limite a 400 km/jour. Exces facture 0.200 DT/km.', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        ),
                        const SizedBox(height: 20),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Column(children: [Container(width: 100, height: 1, color: Colors.black54), const SizedBox(height: 4), const Text('Signature Locataire', style: TextStyle(fontSize: 11))]),
                          Column(children: [Container(width: 100, height: 1, color: Colors.black54), const SizedBox(height: 4), const Text('Signature & Cachet', style: TextStyle(fontSize: 11))]),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // FACTURE
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
              child: Column(
                children: [
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(color: Color(0xFF1f4e79), borderRadius: BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14))),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('FACTURE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 2)),
                      Text('N° ${reservation.id.toString().substring(reservation.id.toString().length > 6 ? reservation.id.toString().length - 6 : 0)}', style: const TextStyle(color: Colors.white70)),
                    ])),
                  Padding(padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _row('Date', DateFormat('dd/MM/yyyy').format(DateTime.now())),
                      const Divider(),
                      Container(width: double.infinity, padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Location ${vehicle.marque} ${vehicle.modele}', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                          Text('Immat. ${vehicle.immatriculation}', style: const TextStyle(fontSize: 12)),
                          Text('$_jours JOURS — Du ${DateFormat("dd/MM/yyyy").format(reservation.dateDebut)} au ${DateFormat("dd/MM/yyyy").format(reservation.dateFin)}', style: const TextStyle(fontSize: 12)),
                        ])),
                      const SizedBox(height: 12),
                      _fRow('Montant HT', '${_ht.toStringAsFixed(3)} DT'),
                      _fRow('TVA 19%', '${_tva.toStringAsFixed(3)} DT'),
                      _fRow('Taxe', '30.000 DT'),
                      _fRow('Timbre', '1.000 DT'),
                      const Divider(),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text('TOTAL TTC', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        Text('${(reservation.prixTotal + 31).toStringAsFixed(3)} DT',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1f4e79), fontSize: 16)),
                      ]),
                      const SizedBox(height: 8),
                      _fRow('Acompte paye', '50.000 DT'),
                      _fRow('Reste a payer', '${reservation.resteAPayer.toStringAsFixed(3)} DT'),
                      const Divider(),
                      const Text('Mode de reglement :', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                      const SizedBox(height: 8),
                      Row(children: [
                        _check('Cheque', false),
                        const SizedBox(width: 16),
                        _check('Carte', reservation.modePaiement == ModePaiement.carteEnLigne),
                        const SizedBox(width: 16),
                        _check('Especes', reservation.modePaiement == ModePaiement.especesRdv),
                      ]),
                    ])),
                ],
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen()), (r) => false),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1f4e79), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Retour a l\'accueil', style: TextStyle(color: Colors.white, fontSize: 15)))),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contrat envoye par email'), backgroundColor: Colors.green)),
                icon: const Icon(Icons.email_outlined, color: Color(0xFF1f4e79)),
                label: const Text('Recevoir par email', style: TextStyle(color: Color(0xFF1f4e79))),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF1f4e79)), padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _row(String l, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [
      SizedBox(width: 130, child: Text(l, style: const TextStyle(color: Colors.grey, fontSize: 12))),
      const Text(': ', style: TextStyle(color: Colors.grey)),
      Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12))),
    ]));

  Widget _fRow(String l, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(l, style: const TextStyle(color: Colors.grey, fontSize: 12)), Text(v, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))]));

  Widget _check(String l, bool v) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 14, height: 14, decoration: BoxDecoration(border: Border.all(color: Colors.black54), color: v ? const Color(0xFF1f4e79) : Colors.white),
        child: v ? const Icon(Icons.check, size: 10, color: Colors.white) : null),
    const SizedBox(width: 4),
    Text(l, style: const TextStyle(fontSize: 11)),
  ]);
}