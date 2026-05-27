import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/vehicle.dart';
import '../../services/auth_service.dart';
import '../../services/favorites_service.dart';
import '../../services/vehicle_service.dart';
import '../../config/app_theme.dart';
import '../reservation_screen.dart';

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

class VehiclesListScreen extends StatefulWidget {
  const VehiclesListScreen({super.key});
  @override
  State<VehiclesListScreen> createState() => _VehiclesListScreenState();
}

class _VehiclesListScreenState extends State<VehiclesListScreen> {
  final _searchCtrl = TextEditingController();
  String _filterStatus = 'Tous';
  String _filterCat = 'Tous';
  List<Vehicle> _vehicles = [];
  bool _loading = true;

  final List<String> _cats = [
    'Tous',
    'Citadine',
    'Berline',
    'SUV',
    'Cabriolet',
    'Utilitaire'
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await VehicleService.getVehiclesAsync();
    if (mounted)
      setState(() {
        _vehicles = list;
        _loading = false;
      });
  }

  List<Vehicle> get _filtered => _vehicles.where((v) {
        final q = _searchCtrl.text.toLowerCase();
        final matchQ = q.isEmpty ||
            '${v.marque} ${v.modele} ${v.immatriculation}'
                .toLowerCase()
                .contains(q);

        // ✅ Fix filtre catégorie : comparaison case-insensitive
        final matchC = _filterCat == 'Tous' ||
            v.carrosserie.toLowerCase() == _filterCat.toLowerCase();

        // ✅ Fix filtre statut : gère "loué" et "loue"
        final matchS = _filterStatus == 'Tous' ||
            (_filterStatus == 'loue' &&
                (v.statut == 'loué' || v.statut == 'loue')) ||
            v.statut == _filterStatus;

        return matchQ && matchC && matchS;
      }).toList();

  int get _disponible =>
      _vehicles.where((v) => v.statut == 'disponible').length;
  int get _loue =>
      _vehicles.where((v) => v.statut == 'loué' || v.statut == 'loue').length;
  int get _maint => _vehicles.where((v) => v.statut == 'maintenance').length;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
        backgroundColor: WaiebColors.bg,
        body: Column(children: [
          // ── Header
          Container(
            color: WaiebColors.navy,
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 10, 16, 14),
            child: Column(children: [
              Row(children: [
                Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.directions_car,
                        color: Colors.white, size: 20)),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Text('Waieb Car',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                      Text(
                          auth.isLoggedIn
                              ? 'Bonjour, ${auth.currentUser?.prenom ?? ''}!'
                              : 'Location de véhicules',
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 11)),
                    ])),
                IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white70),
                    onPressed: _load),
              ]),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10)),
                child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        hintText: 'Rechercher marque, modèle...',
                        hintStyle: TextStyle(color: WaiebColors.textLight),
                        prefixIcon:
                            Icon(Icons.search, color: WaiebColors.textMid),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12))),
              ),
            ]),
          ),

          // ── Stats pills (filtre statut)
          Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _statPill('Tous (${_vehicles.length})', 'Tous',
                        WaiebColors.navy, const Color(0xFFEFF4FB)),
                    const SizedBox(width: 8),
                    _statPill('✅ Dispo ($_disponible)', 'disponible',
                        WaiebColors.green, WaiebColors.greenBg),
                    const SizedBox(width: 8),
                    _statPill('🚗 Loués ($_loue)', 'loue', WaiebColors.amber,
                        WaiebColors.amberBg),
                    const SizedBox(width: 8),
                    _statPill('🔧 Maint. ($_maint)', 'maintenance',
                        Colors.orange.shade700, Colors.orange.shade50),
                  ]))),

          // ── Filtre catégorie
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                    children: _cats.map((c) {
                  final sel = _filterCat == c;
                  return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                          onTap: () => setState(() => _filterCat = c),
                          child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 7),
                              decoration: BoxDecoration(
                                  color: sel
                                      ? WaiebColors.navy
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: sel
                                          ? WaiebColors.navy
                                          : WaiebColors.border)),
                              child: Text(c,
                                  style: TextStyle(
                                      color: sel
                                          ? Colors.white
                                          : WaiebColors.textMid,
                                      fontSize: 13,
                                      fontWeight: sel
                                          ? FontWeight.w700
                                          : FontWeight.normal)))));
                }).toList())),
          ),

          // ── Compteur résultats
          Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
              child: Row(children: [
                Text('${_filtered.length} véhicule(s)',
                    style: const TextStyle(
                        color: WaiebColors.textMid, fontSize: 13)),
                // ✅ Debug info : affiche les catégories disponibles
                if (_filterCat != 'Tous') ...[
                  const Spacer(),
                  GestureDetector(
                      onTap: () => setState(() => _filterCat = 'Tous'),
                      child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: WaiebColors.navy.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.close,
                                size: 12, color: WaiebColors.navy),
                            const SizedBox(width: 4),
                            Text('Effacer filtre',
                                style: const TextStyle(
                                    color: WaiebColors.navy,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ]))),
                ],
              ])),

          // ── Grille véhicules
          Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: WaiebColors.navy))
                  : _filtered.isEmpty
                      ? Center(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.directions_car_outlined,
                              size: 60, color: WaiebColors.textLight),
                          const SizedBox(height: 12),
                          const Text('Aucun véhicule trouvé',
                              style: TextStyle(color: WaiebColors.textMid)),
                          if (_filterCat != 'Tous') ...[
                            const SizedBox(height: 8),
                            // ✅ Affiche les catégories réelles disponibles
                            Text(
                                'Catégories dispo: ${_vehicles.map((v) => v.carrosserie).toSet().join(', ')}',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 11)),
                            const SizedBox(height: 12),
                            GestureDetector(
                                onTap: () =>
                                    setState(() => _filterCat = 'Tous'),
                                child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                        color: WaiebColors.navy,
                                        borderRadius:
                                            BorderRadius.circular(20)),
                                    child: const Text('Voir tous les véhicules',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12)))),
                          ]
                        ]))
                      : RefreshIndicator(
                          color: WaiebColors.navy,
                          onRefresh: _load,
                          child: GridView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      childAspectRatio: 0.68,
                                      mainAxisSpacing: 12,
                                      crossAxisSpacing: 12),
                              itemCount: _filtered.length,
                              itemBuilder: (_, i) => _card(_filtered[i])))),
        ]));
  }

  Widget _statPill(String label, String val, Color color, Color bg) {
    final sel = _filterStatus == val;
    return GestureDetector(
        onTap: () => setState(() => _filterStatus = val),
        child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: sel ? color : bg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: sel ? color : Colors.transparent, width: 1.5)),
            child: Text(label,
                style: TextStyle(
                    color: sel ? Colors.white : color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700))));
  }

  Widget _card(Vehicle v) {
    final dispo = v.statut == 'disponible';
    final loue = v.statut == 'loué' || v.statut == 'loue';
    final isFav = context.watch<FavoritesService>().isFavorite(v.id);
    final photo = _getPhoto(v);

    return GestureDetector(
        onTap: dispo
            ? () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ReservationScreen(vehicle: v)))
            : null,
        child: Container(
            decoration: BoxDecoration(
                color: WaiebColors.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: loue ? const Color(0xFFBFDBFE) : WaiebColors.border,
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ]),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stack(children: [
                ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
                    child: Image.network(photo,
                        height: 110,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                            height: 110,
                            color: const Color(0xFFF0F2F5),
                            child: const Center(
                                child: Icon(Icons.directions_car,
                                    size: 48, color: WaiebColors.textLight))))),
                Positioned(top: 8, left: 8, child: StatutChip(v.statut)),
                Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                        onTap: () =>
                            context.read<FavoritesService>().toggle(v.id),
                        child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.9),
                                shape: BoxShape.circle),
                            child: Icon(
                                isFav ? Icons.favorite : Icons.favorite_border,
                                color: isFav
                                    ? WaiebColors.red
                                    : WaiebColors.textLight,
                                size: 16)))),
              ]),
              Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${v.marque} ${v.modele}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: WaiebColors.textDark),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(v.immatriculation,
                            style: const TextStyle(
                                color: WaiebColors.navy,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('${v.prixJournalier.toStringAsFixed(0)} DT/j',
                            style: const TextStyle(
                                color: WaiebColors.green,
                                fontWeight: FontWeight.w800,
                                fontSize: 13)),
                        const SizedBox(height: 6),
                        Row(children: [
                          _tag(Icons.local_gas_station_outlined, v.carburant),
                          const SizedBox(width: 6),
                          _tag(Icons.people_outline, '${v.places} pl'),
                        ]),
                        const SizedBox(height: 8),
                        if (dispo)
                          SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              ReservationScreen(vehicle: v))),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: WaiebColors.navy,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 7),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                      elevation: 0),
                                  child: const Text('Réserver',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700))))
                        else
                          Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              decoration: BoxDecoration(
                                  color: loue
                                      ? const Color(0xFFDBEAFE)
                                      : WaiebColors.amberBg,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Text(loue ? 'Actuellement loué' : 'En maintenance',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: loue ? WaiebColors.navy : WaiebColors.amber,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700))),
                      ])),
            ])));
  }

  Widget _tag(IconData icon, String label) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: WaiebColors.textLight),
        const SizedBox(width: 3),
        Text(label,
            style: const TextStyle(color: WaiebColors.textMid, fontSize: 10)),
      ]);
}
