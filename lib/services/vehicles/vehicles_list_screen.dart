import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/vehicle.dart';
import '../../services/auth_service.dart';
import '../../services/favorites_service.dart';
import '../../services/vehicle_service.dart';
import '../../config/app_theme.dart';
import 'vehicle_detail_screen.dart';

class VehiclesListScreen extends StatefulWidget {
  const VehiclesListScreen({super.key});
  @override
  State<VehiclesListScreen> createState() => _VehiclesListScreenState();
}

class _VehiclesListScreenState extends State<VehiclesListScreen> {
  final _searchCtrl = TextEditingController();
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
        final matchC = _filterCat == 'Tous' || v.carrosserie == _filterCat;
        return matchQ && matchC;
      }).toList();

  int get _disponible =>
      _vehicles.where((v) => v.statut == 'disponible').length;
  int get _loue =>
      _vehicles.where((v) => v.statut == 'loué' || v.statut == 'loue').length;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
      backgroundColor: WaiebColors.bg,
      body: Column(children: [
        // Header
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
              if (auth.isLoggedIn)
                IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white70),
                    onPressed: _load)
              else
                OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white70),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8))),
                    child: const Text('S\'inscrire',
                        style: TextStyle(color: Colors.white, fontSize: 12))),
            ]),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(10)),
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
        // Stat chips
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(children: [
            _chip('${_vehicles.length} total', WaiebColors.navy,
                const Color(0xFFEFF4FB)),
            const SizedBox(width: 8),
            _chip('$_disponible dispo', WaiebColors.green, WaiebColors.greenBg),
            const SizedBox(width: 8),
            _chip('$_loue loués', WaiebColors.amber, WaiebColors.amberBg),
          ]),
        ),
        // Category filters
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
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 7),
                        decoration: BoxDecoration(
                            color: sel ? WaiebColors.navy : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                            border: sel
                                ? null
                                : Border.all(color: WaiebColors.border)),
                        child: Text(c,
                            style: TextStyle(
                                color: sel ? Colors.white : WaiebColors.textMid,
                                fontSize: 13,
                                fontWeight: sel
                                    ? FontWeight.w700
                                    : FontWeight.normal)))),
              );
            }).toList()),
          ),
        ),
        // Count
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          child: Row(children: [
            Text('${_filtered.length} véhicule(s)',
                style:
                    const TextStyle(color: WaiebColors.textMid, fontSize: 13)),
          ]),
        ),
        // Grid
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: WaiebColors.navy))
              : _filtered.isEmpty
                  ? const Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.directions_car_outlined,
                          size: 60, color: WaiebColors.textLight),
                      SizedBox(height: 12),
                      Text('Aucun véhicule trouvé',
                          style: TextStyle(color: WaiebColors.textMid))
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
                          itemBuilder: (_, i) => _card(_filtered[i]))),
        ),
      ]),
    );
  }

  Widget _chip(String label, Color color, Color bg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w700)));

  Widget _card(Vehicle v) {
    final dispo = v.statut == 'disponible';
    final loue = v.statut == 'loué' || v.statut == 'loue';
    final isFav = context.watch<FavoritesService>().isFavorite(v.id);
    return GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => VehicleDetailScreen(vehicle: v))),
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
                    child: Image.network(v.imageUrl,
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
                                              VehicleDetailScreen(vehicle: v))),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: WaiebColors.navy,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 7),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                      elevation: 0),
                                  child: const Text('Voir détails',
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
                              child: Text(
                                  loue ? 'Actuellement loué' : 'En maintenance',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: loue ? WaiebColors.navy : WaiebColors.amber, fontSize: 11, fontWeight: FontWeight.w700))),
                      ])),
            ])));
  }

  Widget _tag(IconData icon, String label) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: WaiebColors.textLight),
        const SizedBox(width: 3),
        Text(label,
            style: const TextStyle(color: WaiebColors.textMid, fontSize: 10))
      ]);
}
