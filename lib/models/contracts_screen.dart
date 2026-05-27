import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ContractsScreen extends StatefulWidget {
  const ContractsScreen({super.key});
  @override
  State<ContractsScreen> createState() => _ContractsScreenState();
}

class _ContractsScreenState extends State<ContractsScreen> {
  final _searchCtrl = TextEditingController();

  final List<Map<String, dynamic>> _contrats = [
    {'id':'AC0001','client':'Kammoun Nour','vehicule':'Volkswagen Polo','immat':'789 456789','debut':'2026-04-01','fin':'2026-04-07','date_contrat':'2026-04-01','montant':90.0,'statut':'actif'},
    {'id':'AC0002','client':'Souissi Ali','vehicule':'Mercedes PALIO','immat':'6778','debut':'2026-04-07','fin':'2026-04-14','date_contrat':'2026-04-07','montant':89.0,'statut':'actif'},
  ];

  List<Map<String,dynamic>> get _filtered => _contrats.where((c) =>
    '${c['id']} ${c['client']} ${c['vehicule']}'.toLowerCase().contains(_searchCtrl.text.toLowerCase())).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: Column(children: [
        // HEADER
        Container(
          color: const Color(0xFF1f4e79),
          padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top+10, 16, 16),
          child: Column(children: [
            Row(children: [
              const Icon(Icons.description_outlined, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              const Text('Gestion des Contrats', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showNewContractDialog(),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF1f4e79), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Nouveau contrat', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _stat('Total Contrats', '${_contrats.length}', Icons.description_outlined),
              const SizedBox(width: 10),
              _stat('Ce mois', '${_contrats.length}', Icons.calendar_month_outlined),
              const SizedBox(width: 10),
              _stat('CA Total', '${_contrats.fold(0.0,(s,c)=>s+(c['montant'] as double)).toStringAsFixed(0)} DT', Icons.monetization_on_outlined),
            ]),
          ])),

        // SEARCH
        Padding(padding: const EdgeInsets.all(12),
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5)]),
            child: TextField(controller: _searchCtrl, onChanged: (_) => setState((){}),
              decoration: InputDecoration(hintText: 'Rechercher par client, vehicule...', hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13), prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 12))))),

        // LISTE CARTES
        Expanded(child: _filtered.isEmpty
          ? const Center(child: Text('Aucun contrat', style: TextStyle(color: Colors.grey)))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _filtered.length,
              itemBuilder: (_, i) => _buildCard(_filtered[i]))),
      ]),
    );
  }

  Widget _buildCard(Map<String, dynamic> c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10)],
      ),
      child: Column(children: [
        // Header carte
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1f4e79).withValues(alpha: 0.04),
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
            border: const Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Row(children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF1f4e79).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
              child: Text(c['id'] as String, style: const TextStyle(color: Color(0xFF1f4e79), fontWeight: FontWeight.bold, fontSize: 14))),
            const SizedBox(width: 10),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.green.shade200)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                const Text('Actif', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.w600)),
              ])),
            const Spacer(),
            Row(children: [
              const Icon(Icons.calendar_today_outlined, size: 13, color: Colors.grey),
              const SizedBox(width: 4),
              Text(c['date_contrat'] as String, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ]),
          ])),

        // Corps carte
        Padding(padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // CLIENT
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)),
                  child: const Text('CLIENT', style: TextStyle(color: Colors.blue, fontSize: 10, fontWeight: FontWeight.bold))),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Container(width: 36, height: 36,
                  decoration: BoxDecoration(color: const Color(0xFF1f4e79).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                  child: Center(child: Text((c['client'] as String)[0], style: const TextStyle(color: Color(0xFF1f4e79), fontWeight: FontWeight.bold, fontSize: 16)))),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c['client'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const Text('Client', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ])),
              ]),
            ])),

            Container(width: 1, height: 60, color: Colors.grey.shade200, margin: const EdgeInsets.symmetric(horizontal: 12)),

            // VEHICULE
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(4)),
                  child: const Text('VEHICULE', style: TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold))),
              ]),
              const SizedBox(height: 8),
              Text(c['vehicule'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text(c['immat'] as String, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Row(children: [
                const Icon(Icons.calendar_today_outlined, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Text('${c['debut']} → ${c['fin']}', style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ]),
            ])),

            Container(width: 1, height: 60, color: Colors.grey.shade200, margin: const EdgeInsets.symmetric(horizontal: 12)),

            // MONTANT
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(4)),
                child: const Text('MONTANT', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold))),
              const SizedBox(height: 8),
              Text('${c['montant']} DT', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
          ])),

        // Actions
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16)),
            border: const Border(top: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Row(children: [
            _actBtn('Modifier', Colors.blue, Icons.edit_outlined, () {}),
            const SizedBox(width: 8),
            _actBtn('Contrat', Colors.indigo, Icons.print_outlined, () => _showContratPreview(c)),
            const SizedBox(width: 8),
            _actBtn('Facture', Colors.green, Icons.receipt_outlined, () => _showFacturePreview(c)),
            const Spacer(),
            GestureDetector(onTap: () => _confirmerSuppression(c),
              child: Container(padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.delete_outline, color: Colors.red, size: 18))),
          ])),
      ]),
    );
  }

  Widget _stat(String l, String v, IconData i) => Expanded(child: Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
    child: Column(children: [Icon(i, color: Colors.white, size: 16), const SizedBox(height: 3), Text(v, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)), Text(l, style: const TextStyle(color: Colors.white60, fontSize: 10), textAlign: TextAlign.center)])));

  Widget _actBtn(String l, Color c, IconData i, VoidCallback f) => GestureDetector(onTap: f,
    child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: c.withValues(alpha: 0.2))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(i, color: c, size: 15), const SizedBox(width: 5), Text(l, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600))])));

  void _showNewContractDialog() {
    String? selectedResa;
    final reservations = ['#7 — Souissi Ali — Mercedes PALIO (2026-04-07 → 2026-04-07)', '#8 — Kammoun Nour — Volkswagen Polo (2026-04-10 → 2026-04-15)'];
    showDialog(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setS) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(width: double.maxFinite, constraints: const BoxConstraints(maxWidth: 550, maxHeight: 600),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(20), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB)))),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFF1f4e79).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.add, color: Color(0xFF1f4e79), size: 20)),
              const SizedBox(width: 10),
              const Text('Nouveau Contrat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1f4e79))),
              const Spacer(),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.grey)),
            ])),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Reservation *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: selectedResa,
              hint: const Text('Selectionner une reservation', style: TextStyle(color: Colors.grey, fontSize: 13)),
              decoration: InputDecoration(filled: true, fillColor: const Color(0xFFF7F8FA), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              items: reservations.map((r) => DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: (v) => setS(() => selectedResa = v)),
            const SizedBox(height: 16),
            const Text('Date du contrat *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: TextEditingController(text: DateFormat('dd/MM/yyyy').format(DateTime.now())),
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(filled: true, fillColor: const Color(0xFFF7F8FA), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
            const SizedBox(height: 16),
            const Text('Contenu du contrat', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Container(height: 180, padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFF7F8FA), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300)),
              child: const SingleChildScrollView(child: Text(
                'WAIEB CAR RENT\nCONTRAT DE LOCATION DE VEHICULE\n\nN° Contrat: ___________  Date: 15/04/2026\n\nIDENTITE DU LOCATAIRE\nNom et Prenom: _______________\nPiece d\'identite (CIN): _______________\n\nVEHICULE LOUE\nMarque/Modele: _______________\nImmatriculation: _______________\n\nCONDITIONS\n- Kilometrage limite: 400 km/jour\n- Exces: 0.200 DT/km',
                style: TextStyle(fontSize: 11, fontFamily: 'monospace')))),
          ]))),
          Container(padding: const EdgeInsets.all(16), decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE5E7EB)))),
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), child: const Text('Annuler', style: TextStyle(color: Colors.red))),
              const SizedBox(width: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1f4e79), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                onPressed: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contrat cree avec succes'), backgroundColor: Colors.green)); },
                child: const Text('Creer le contrat', style: TextStyle(color: Colors.white))),
            ])),
        ])))));
  }

  void _showContratPreview(Map<String, dynamic> c) {
    showDialog(context: context, builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(width: double.maxFinite, constraints: const BoxConstraints(maxWidth: 500, maxHeight: 650),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: Color(0xFF1f4e79), borderRadius: BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16))),
            child: Row(children: [
              const Icon(Icons.description, color: Colors.white),
              const SizedBox(width: 8),
              Text('Contrat ${c['id']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white)),
            ])),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(20),
            child: Column(children: [
              const Text('WAIEB CAR RENT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 2)),
              const Text('CONTRAT DE LOCATION DE VEHICULE', style: TextStyle(fontSize: 12)),
              const Divider(height: 24),
              _row('N° Contrat', c['id'] as String),
              _row('Date', c['date_contrat'] as String),
              _row('Client', c['client'] as String),
              _row('Vehicule', c['vehicule'] as String),
              _row('Immatriculation', c['immat'] as String),
              _row('Debut', c['debut'] as String),
              _row('Fin', c['fin'] as String),
              _row('Montant', '${c['montant']} DT'),
              const Divider(height: 24),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(children: [Container(width: 120, height: 1, color: Colors.black45), const SizedBox(height: 4), const Text('Signature Locataire', style: TextStyle(fontSize: 11))]),
                Column(children: [Container(width: 120, height: 1, color: Colors.black45), const SizedBox(height: 4), const Text('Signature & Cachet', style: TextStyle(fontSize: 11))]),
              ]),
            ]))),
          Padding(padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), label: const Text('Fermer'), style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton.icon(
                onPressed: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impression en cours...'), backgroundColor: Colors.green)); },
                icon: const Icon(Icons.print, color: Colors.white), label: const Text('Imprimer', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1f4e79), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
            ])),
        ]))));
  }

  void _showFacturePreview(Map<String, dynamic> c) {
    final ht = (c['montant'] as double) / 1.19;
    final tva = (c['montant'] as double) - ht;
    showDialog(context: context, builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(width: double.maxFinite, constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.green.shade600, borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16))),
            child: Row(children: [
              const Icon(Icons.receipt, color: Colors.white),
              const SizedBox(width: 8),
              Text('Facture ${c['id']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white)),
            ])),
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(20),
            child: Column(children: [
              const Text('WAIEB CAR — FACTURE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Divider(height: 24),
              _row('N° Facture', c['id'] as String),
              _row('Date', c['date_contrat'] as String),
              _row('Client', c['client'] as String),
              _row('Vehicule', '${c['vehicule']} (${c['immat']})'),
              _row('Periode', '${c['debut']} → ${c['fin']}'),
              const Divider(height: 24),
              _row('Montant HT', '${ht.toStringAsFixed(3)} DT'),
              _row('TVA 19%', '${tva.toStringAsFixed(3)} DT'),
              _row('Taxe', '30.000 DT'),
              _row('Timbre', '1.000 DT'),
              const Divider(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('TOTAL TTC', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text('${((c['montant'] as double)+31).toStringAsFixed(3)} DT', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 16)),
              ]),
            ]))),
          Padding(padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), label: const Text('Fermer'), style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton.icon(
                onPressed: () { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Facture imprimee'), backgroundColor: Colors.green)); },
                icon: const Icon(Icons.print, color: Colors.white), label: const Text('Imprimer', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))))),
            ])),
        ]))));
  }

  Widget _row(String l, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [SizedBox(width: 130, child: Text(l, style: const TextStyle(color: Colors.grey, fontSize: 13))), const Text(': '), Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)))]));

  void _confirmerSuppression(Map<String, dynamic> c) {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Supprimer le contrat', style: TextStyle(color: Colors.red)),
      content: Text('Supprimer le contrat ${c['id']} ?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: () { setState(() => _contrats.remove(c)); Navigator.pop(context); }, child: const Text('Supprimer', style: TextStyle(color: Colors.white))),
      ]));
  }
}
