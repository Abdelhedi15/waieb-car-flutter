import 'package:flutter/material.dart';
import '../../models/vehicle.dart';
import '../../services/vehicle_service.dart';
import 'reservation_screen.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kGreen = Color(0xFF16A34A);
const _kAmber = Color(0xFFE8A020);
const _kBg = Color(0xFFF5F7FA);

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
String _getPhoto(Vehicle v) => _kVehiclePhotos[v.immatriculation] ?? v.imageUrl;

class ComparatorScreen extends StatefulWidget {
  const ComparatorScreen({super.key});
  @override
  State<ComparatorScreen> createState() => _ComparatorScreenState();
}

class _ComparatorScreenState extends State<ComparatorScreen> {
  final List<Vehicle?> _sel = [null, null, null];
  late List<Vehicle> _all;
  int _days = 3;

  @override
  void initState() {
    super.initState();
    _all = VehicleService.getVehicles()
        .where((v) => v.statut == 'disponible')
        .toList();
  }

  void _pick(int slot) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => Container(
            height: MediaQuery.of(context).size.height * 0.75,
            decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
            child: Column(children: [
              Center(
                  child: Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 4),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2)))),
              Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(children: [
                    const Text('Choisir un véhicule',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: _kNavy)),
                    const Spacer(),
                    if (_sel[slot] != null)
                      TextButton(
                          onPressed: () {
                            setState(() => _sel[slot] = null);
                            Navigator.pop(context);
                          },
                          child: const Text('Retirer',
                              style: TextStyle(color: Colors.red))),
                  ])),
              const Divider(height: 1),
              Expanded(
                  child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _all.length,
                      itemBuilder: (_, i) {
                        final v = _all[i];
                        final used = _sel.any((s) => s?.id == v.id);
                        return GestureDetector(
                            onTap: used
                                ? null
                                : () {
                                    setState(() => _sel[slot] = v);
                                    Navigator.pop(context);
                                  },
                            child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: used
                                        ? Colors.grey.shade50
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: used
                                            ? Colors.grey.shade200
                                            : const Color(0xFFDDE3ED))),
                                child: Row(children: [
                                  ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(_getPhoto(v),
                                          width: 60,
                                          height: 45,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                                  width: 60,
                                                  height: 45,
                                                  color: Colors.grey.shade200,
                                                  child: const Icon(
                                                      Icons.directions_car)))),
                                  const SizedBox(width: 12),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text('${v.marque} ${v.modele}',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: used
                                                    ? Colors.grey
                                                    : _kNavy)),
                                        Text(
                                            '${v.prixJournalier.toStringAsFixed(0)} DT/j — ${v.carburant} — ${v.places} pl.',
                                            style: TextStyle(
                                                color: used
                                                    ? Colors.grey.shade400
                                                    : Colors.grey,
                                                fontSize: 11)),
                                      ])),
                                  if (used)
                                    const Icon(Icons.check_circle,
                                        color: Colors.grey, size: 18)
                                  else
                                    Icon(Icons.add_circle_outline,
                                        color: _kNavy.withValues(alpha: 0.5),
                                        size: 18),
                                ])));
                      })),
            ])));
  }

  void _reserverVehicule(Vehicle v) {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => ReservationScreen(vehicle: v)));
  }

  @override
  Widget build(BuildContext context) {
    final selected = _sel.where((v) => v != null).cast<Vehicle>().toList();
    final hasAny = selected.isNotEmpty;

    return Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
            backgroundColor: _kNavy,
            foregroundColor: Colors.white,
            title: const Text('Comparateur',
                style: TextStyle(fontWeight: FontWeight.bold)),
            elevation: 0,
            actions: [
              if (hasAny)
                TextButton(
                    onPressed: () => setState(() {
                          _sel[0] = null;
                          _sel[1] = null;
                          _sel[2] = null;
                        }),
                    child: const Text('Effacer',
                        style: TextStyle(color: Colors.white70))),
            ]),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              // ── Sélecteur de jours
              Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8)
                      ]),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_outlined,
                        color: _kNavy, size: 18),
                    const SizedBox(width: 8),
                    Text('Durée : $_days jour${_days > 1 ? 's' : ''}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _kNavy,
                            fontSize: 14)),
                    const Spacer(),
                    GestureDetector(
                        onTap: () {
                          if (_days > 1) setState(() => _days--);
                        },
                        child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                                color: const Color(0xFFEFF4FB),
                                borderRadius: BorderRadius.circular(8)),
                            child: const Icon(Icons.remove,
                                color: _kNavy, size: 16))),
                    const SizedBox(width: 14),
                    Text('$_days',
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _kNavy)),
                    const SizedBox(width: 14),
                    GestureDetector(
                        onTap: () => setState(() => _days++),
                        child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                                color: _kNavy,
                                borderRadius: BorderRadius.circular(8)),
                            child: const Icon(Icons.add,
                                color: Colors.white, size: 16))),
                  ])),
              const SizedBox(height: 14),
              // ── Slots
              Row(
                  children: List.generate(
                      3,
                      (i) => Expanded(
                          child: Padding(
                              padding: EdgeInsets.only(
                                  left: i == 0 ? 0 : 6, right: i == 2 ? 0 : 6),
                              child: GestureDetector(
                                  onTap: () => _pick(i),
                                  child: Container(
                                      height: 130,
                                      decoration: BoxDecoration(
                                          color: _sel[i] != null
                                              ? Colors.white
                                              : const Color(0xFFF8FAFC),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                              color: _sel[i] != null
                                                  ? _kNavy
                                                  : const Color(0xFFDDE3ED),
                                              width: _sel[i] != null ? 2 : 1)),
                                      child: _sel[i] == null
                                          ? Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                  Icon(Icons.add_circle_outline,
                                                      color:
                                                          Colors.grey.shade400,
                                                      size: 30),
                                                  const SizedBox(height: 6),
                                                  Text('Véhicule ${i + 1}',
                                                      style: TextStyle(
                                                          color: Colors
                                                              .grey.shade500,
                                                          fontSize: 10)),
                                                ])
                                          : Column(children: [
                                              Expanded(
                                                  child: ClipRRect(
                                                      borderRadius:
                                                          const BorderRadius.only(
                                                              topLeft:
                                                                  Radius.circular(
                                                                      11),
                                                              topRight:
                                                                  Radius.circular(
                                                                      11)),
                                                      child: Image.network(
                                                          _getPhoto(_sel[i]!),
                                                          fit: BoxFit.cover,
                                                          width: double
                                                              .infinity,
                                                          errorBuilder: (_, __,
                                                                  ___) =>
                                                              Container(
                                                                  color: Colors
                                                                      .grey
                                                                      .shade200,
                                                                  child:
                                                                      const Icon(Icons.directions_car))))),
                                              Padding(
                                                  padding:
                                                      const EdgeInsets.all(5),
                                                  child: Column(children: [
                                                    Text(_sel[i]!.marque,
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 10,
                                                            color: _kNavy),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis),
                                                    Text(_sel[i]!.modele,
                                                        style: const TextStyle(
                                                            fontSize: 9,
                                                            color: Colors.grey),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis),
                                                    Text(
                                                        '${(_sel[i]!.prixJournalier * _days).toStringAsFixed(0)} DT',
                                                        style: const TextStyle(
                                                            color: _kGreen,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 11)),
                                                  ])),
                                            ]))))))),
              const SizedBox(height: 14),
              _buildContent(hasAny),
              const SizedBox(height: 20),
            ])));
  }

  Widget _buildContent(bool hasAny) {
    if (!hasAny) {
      return Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            const Icon(Icons.compare_arrows, size: 50, color: Colors.grey),
            const SizedBox(height: 10),
            Text(
                "Sélectionnez jusqu'à 3 véhicules\npour comparer leurs caractéristiques",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
          ]));
    }
    return Column(children: [
      _buildTable(),
      const SizedBox(height: 14),
      _buildBestChoice(),
      const SizedBox(height: 14),
      _buildReserveButtons(),
    ]);
  }

  Widget _buildTable() {
    final rows = [
      ['Prix/j', (Vehicle v) => '${v.prixJournalier.toStringAsFixed(0)} DT'],
      [
        'Total',
        (Vehicle v) => '${(v.prixJournalier * _days).toStringAsFixed(0)} DT'
      ],
      [
        'Acompte',
        (Vehicle v) =>
            '${(v.prixJournalier * _days * 0.1).toStringAsFixed(0)} DT'
      ],
      ['Carburant', (Vehicle v) => v.carburant],
      ['Places', (Vehicle v) => '${v.places} pl'],
      ['Vitesse', (Vehicle v) => '${v.vitesseMax} km/h'],
      ['Type', (Vehicle v) => v.carrosserie],
    ];
    return Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)
            ]),
        child: Column(children: [
          Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                  color: _kNavy,
                  borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(14),
                      topRight: Radius.circular(14))),
              child: const Row(children: [
                Icon(Icons.compare, color: Colors.white, size: 16),
                SizedBox(width: 8),
                Text('Comparaison détaillée',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ])),
          ...rows.map((row) {
            final label = row[0] as String;
            final fn = row[1] as String Function(Vehicle);
            final isPrice = ['Prix/j', 'Total', 'Acompte'].contains(label);
            return Container(
                decoration: const BoxDecoration(
                    border:
                        Border(bottom: BorderSide(color: Color(0xFFF5F5F5)))),
                child: Row(children: [
                  Container(
                      width: 80,
                      padding: const EdgeInsets.all(10),
                      child: Text(label,
                          style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: _kNavy))),
                  ...List.generate(3, (i) {
                    if (_sel[i] == null) {
                      return Expanded(
                          child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Text('—',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.grey.shade300,
                                      fontSize: 11))));
                    }
                    final val = fn(_sel[i]!);
                    bool best = false;
                    if (isPrice) {
                      final prices = _sel
                          .where((v) => v != null)
                          .map((v) =>
                              double.tryParse(fn(v!).replaceAll(' DT', '')) ??
                              9999)
                          .toList();
                      final my =
                          double.tryParse(val.replaceAll(' DT', '')) ?? 9999;
                      best = prices.isNotEmpty &&
                          my == prices.reduce((a, b) => a < b ? a : b);
                    }
                    return Expanded(
                        child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 10, horizontal: 6),
                            color: best
                                ? const Color(0xFFF0FFF4)
                                : Colors.transparent,
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (best)
                                    const Icon(Icons.star,
                                        color: _kAmber, size: 12),
                                  Text(val,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: best
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color:
                                              best ? _kGreen : Colors.black87)),
                                ])));
                  }),
                ]));
          }).toList(),
        ]));
  }

  Widget _buildBestChoice() {
    final avail = _sel.where((v) => v != null).cast<Vehicle>().toList();
    if (avail.isEmpty) return const SizedBox.shrink();
    final best =
        avail.reduce((a, b) => a.prixJournalier < b.prixJournalier ? a : b);
    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            gradient: LinearGradient(colors: [_kGreen, Colors.green.shade600]),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          const Icon(Icons.emoji_events, color: Colors.white, size: 28),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const Text('Meilleur prix',
                    style: TextStyle(color: Colors.white70, fontSize: 11)),
                Text('${best.marque} ${best.modele}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
                Text(
                    '${(best.prixJournalier * _days).toStringAsFixed(0)} DT / $_days jour${_days > 1 ? 's' : ''}',
                    style: const TextStyle(color: Colors.white, fontSize: 12)),
              ])),
          ElevatedButton(
              onPressed: () => _reserverVehicule(best),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _kGreen,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              child: const Text('Réserver',
                  style: TextStyle(fontWeight: FontWeight.bold))),
        ]));
  }

  Widget _buildReserveButtons() {
    final avail = _sel.where((v) => v != null).cast<Vehicle>().toList();
    if (avail.length <= 1) return const SizedBox.shrink();
    return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)
            ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Réserver un véhicule',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13, color: _kNavy)),
          const SizedBox(height: 4),
          const Text('Choisissez le véhicule qui vous convient',
              style: TextStyle(color: Colors.grey, fontSize: 11)),
          const SizedBox(height: 12),
          ...avail.map((v) {
            final total = (v.prixJournalier * _days).toStringAsFixed(0);
            final isLowest = v.prixJournalier ==
                avail
                    .map((x) => x.prixJournalier)
                    .reduce((a, b) => a < b ? a : b);
            return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: isLowest
                        ? const Color(0xFFF0FFF4)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: isLowest ? _kGreen : const Color(0xFFDDE3ED),
                        width: isLowest ? 1.5 : 1)),
                child: Row(children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(_getPhoto(v),
                          width: 56,
                          height: 42,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                              width: 56,
                              height: 42,
                              color: Colors.grey.shade200,
                              child:
                                  const Icon(Icons.directions_car, size: 20)))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Row(children: [
                          Flexible(
                              child: Text('${v.marque} ${v.modele}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: isLowest ? _kGreen : _kNavy),
                                  overflow: TextOverflow.ellipsis)),
                          if (isLowest) ...[
                            const SizedBox(width: 6),
                            Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                    color: _kGreen,
                                    borderRadius: BorderRadius.circular(6)),
                                child: const Text('Meilleur prix',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold))),
                          ],
                        ]),
                        Text(
                            '$total DT / $_days j — ${v.prixJournalier.toStringAsFixed(0)} DT/j',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 11)),
                      ])),
                  const SizedBox(width: 8),
                  ElevatedButton(
                      onPressed: () => _reserverVehicule(v),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: isLowest ? _kGreen : _kNavy,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8))),
                      child: const Text('Réserver',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold))),
                ]));
          }).toList(),
        ]));
  }
}
