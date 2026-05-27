import 'package:flutter/material.dart';

const _kPrimary   = Color(0xFF1B3C53);
const _kSecondary = Color(0xFF456882);
const _kLight     = Color(0xFFE3E3E3);

class AddVehicleScreen extends StatefulWidget {
  final Map<String, dynamic>? vehicle;
  const AddVehicleScreen({super.key, this.vehicle});
  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  // Infos de base
  final _immatCtrl  = TextEditingController();
  final _modeleCtrl = TextEditingController();
  final _anneeCtrl  = TextEditingController();
  final _couleurCtrl= TextEditingController();
  final _prixCtrl   = TextEditingController();
  final _placesCtrl = TextEditingController(text: '5');
  final _kmCtrl     = TextEditingController(text: '0');
  String _marque = '';
  String _statut = 'disponible';

  // Technique
  String _carrosserie = 'Citadine';
  String _carburant   = 'Essence';
  final _vitesseCtrl  = TextEditingController();
  final _descCtrl     = TextEditingController();
  int _sinistres = 0, _impacts = 0, _rayures = 0;

  // Assurance
  final _numAssurCtrl   = TextEditingController();
  final _expirationCtrl = TextEditingController();

  // Photo
  final _photoCtrl = TextEditingController();

  final List<String> _marques = ['Volkswagen','Renault','Peugeot','Citroen','Ford','Toyota',
    'Honda','Mazda','BMW','Mercedes','Audi','Hyundai','Kia','Nissan','Fiat','Seat','Opel','Skoda','Dacia','Jeep'];
  final List<String> _carrosseries = ['Citadine','Berline','SUV','Cabriolet','Utilitaire','Break'];
  final List<String> _carburants   = ['Essence','Diesel','Hybride','Electrique','GPL'];

  String get _ageInfo {
    final annee = int.tryParse(_anneeCtrl.text);
    if (annee == null) return '';
    final age = DateTime.now().year - annee + (DateTime.now().month / 12);
    if (age > 3.6) return 'Ce vehicule depasse 3.6 ans — eligible pour la vente';
    return 'Age: ${age.toStringAsFixed(1)} ans — OK pour location';
  }

  Color get _ageColor {
    final annee = int.tryParse(_anneeCtrl.text);
    if (annee == null) return Colors.grey;
    final age = DateTime.now().year - annee + (DateTime.now().month / 12);
    return age > 3.6 ? Colors.red : age > 3.0 ? Colors.orange : Colors.green;
  }

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    if (widget.vehicle != null) {
      _immatCtrl.text  = widget.vehicle!['immatriculation'] ?? '';
      _marque          = widget.vehicle!['marque'] ?? '';
      _modeleCtrl.text = widget.vehicle!['modele'] ?? '';
      _anneeCtrl.text  = widget.vehicle!['annee']?.toString() ?? '';
      _couleurCtrl.text= widget.vehicle!['couleur'] ?? '';
      _prixCtrl.text   = widget.vehicle!['prix_journalier']?.toString() ?? '';
      _placesCtrl.text = widget.vehicle!['places']?.toString() ?? '5';
      _statut          = widget.vehicle!['statut'] ?? 'disponible';
    }
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  InputDecoration _deco(String hint, {IconData? icon, String? label}) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: _kSecondary, fontSize: 13),
    hintText: hint,
    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
    prefixIcon: icon != null ? Icon(icon, color: _kSecondary, size: 18) : null,
    filled: true, fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _kLight)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _kLight)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12));

  InputDecoration _dropDeco() => InputDecoration(
    filled: true, fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _kLight)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: _kLight)),
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10));

  Widget _lbl(String t, {bool req = false}) => Padding(
    padding: EdgeInsets.only(bottom: 6),
    child: Row(children: [
      Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _kPrimary)),
      if (req) const Text(' *', style: TextStyle(color: Colors.red)),
    ]));

  Widget _field(String label, TextEditingController c, String hint, {TextInputType? type, IconData? icon, bool req = false, int lines = 1}) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _lbl(label, req: req),
      TextField(controller: c, keyboardType: type, maxLines: lines, onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 13), decoration: _deco(hint, icon: icon)),
    ]);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: EdgeInsets.all(16),
      child: Container(
        width: double.maxFinite,
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 700),
        child: Column(children: [
          // ── Header dialog (identique web)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB)))),
            child: Row(children: [
              Container(padding: EdgeInsets.all(6),
                decoration: BoxDecoration(color: _kPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.add, color: _kPrimary, size: 18)),
              SizedBox(width: 10),
              Text(widget.vehicle != null ? 'Modifier un Vehicule' : 'Ajouter un Vehicule',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kPrimary)),
              const Spacer(),
              GestureDetector(onTap: () => Navigator.pop(context),
                child: Container(padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                  child: Icon(Icons.close, size: 18, color: Colors.grey))),
            ])),

          // ── Tabs (identique web)
          Container(
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB)))),
            child: TabBar(
              controller: _tab,
              labelColor: _kPrimary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: _kPrimary,
              indicatorWeight: 2,
              labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              tabs: const [
                Tab(icon: Icon(Icons.info_outline, size: 15), text: 'Infos de base'),
                Tab(icon: Icon(Icons.build_outlined, size: 15), text: 'Technique'),
                Tab(icon: Icon(Icons.security_outlined, size: 15), text: 'Assurance'),
                Tab(icon: Icon(Icons.photo_outlined, size: 15), text: 'Photo'),
              ])),

          // ── Contenu
          Expanded(child: TabBarView(controller: _tab, children: [
            _tab1(), _tab2(), _tab3(), _tab4(),
          ])),

          // ── Footer boutons
          Container(
            padding: EdgeInsets.all(16),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE5E7EB)))),
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                child: const Text('Annuler', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600))),
              SizedBox(width: 12),
              ElevatedButton(
                onPressed: _sauvegarder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary,
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                child: const Text('Ajouter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
            ])),
        ])));
  }

  Widget _tab1() => SingleChildScrollView(padding: EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: _field('Immatriculation', _immatCtrl, 'ex: 123 TN 456789', req: true)),
        SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _lbl('Marque', req: true),
          DropdownButtonFormField<String>(
            initialValue: _marque.isEmpty ? null : _marque,
            hint: const Text('Selectionner', style: TextStyle(fontSize: 13, color: Colors.grey)),
            decoration: _dropDeco(),
            items: _marques.map((m) => DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 13)))).toList(),
            onChanged: (v) => setState(() => _marque = v ?? '')),
        ])),
      ]),
      SizedBox(height: 14),
      Row(children: [
        Expanded(child: _field('Modele', _modeleCtrl, 'ex: Clio', req: true)),
        SizedBox(width: 14),
        Expanded(child: _field('Annee', _anneeCtrl, 'ex: 2022', type: TextInputType.number, icon: Icons.calendar_today_outlined)),
      ]),
      // Info age
      if (_anneeCtrl.text.isNotEmpty) ...[
        SizedBox(height: 8),
        Container(padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: _ageColor.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8), border: Border.all(color: _ageColor.withValues(alpha: 0.3))),
          child: Row(children: [Icon(Icons.info_outline, color: _ageColor, size: 15), SizedBox(width: 8), Expanded(child: Text(_ageInfo, style: TextStyle(color: _ageColor, fontSize: 12, fontWeight: FontWeight.w500)))])),
      ],
      SizedBox(height: 14),
      Row(children: [
        Expanded(child: _field('Couleur', _couleurCtrl, 'ex: Blanc', icon: Icons.color_lens_outlined)),
        SizedBox(width: 14),
        Expanded(child: _field('Prix par jour (DT)', _prixCtrl, 'ex: 90', type: TextInputType.number, req: true)),
      ]),
      SizedBox(height: 14),
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _lbl('Statut'),
          DropdownButtonFormField<String>(
            initialValue: _statut,
            decoration: _dropDeco(),
            items: [
              DropdownMenuItem(value: 'disponible', child: Row(children: [Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)), SizedBox(width: 8), const Text('Disponible', style: TextStyle(fontSize: 13))])),
              DropdownMenuItem(value: 'loue', child: Row(children: [Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle)), SizedBox(width: 8), const Text('Loue', style: TextStyle(fontSize: 13))])),
              DropdownMenuItem(value: 'maintenance', child: Row(children: [Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)), SizedBox(width: 8), const Text('Maintenance', style: TextStyle(fontSize: 13))])),
            ],
            onChanged: (v) => setState(() => _statut = v ?? 'disponible')),
        ])),
        SizedBox(width: 14),
        Expanded(child: _field('Nombre de places', _placesCtrl, '5', type: TextInputType.number, icon: Icons.people_outline)),
      ]),
      SizedBox(height: 14),
      _field('Kilometrage (km)', _kmCtrl, 'ex: 0', type: TextInputType.number, icon: Icons.speed_outlined),
    ]));

  Widget _tab2() => SingleChildScrollView(padding: EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _lbl('Carrosserie'),
          DropdownButtonFormField<String>(initialValue: _carrosserie, decoration: _dropDeco(),
            items: _carrosseries.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
            onChanged: (v) => setState(() => _carrosserie = v ?? 'Citadine')),
        ])),
        SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _lbl('Carburant'),
          DropdownButtonFormField<String>(initialValue: _carburant, decoration: _dropDeco(),
            items: _carburants.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
            onChanged: (v) => setState(() => _carburant = v ?? 'Essence')),
        ])),
      ]),
      SizedBox(height: 14),
      _field('Vitesse max (km/h)', _vitesseCtrl, 'ex: 180', type: TextInputType.number),
      SizedBox(height: 14),
      _field('Description', _descCtrl, 'Description du vehicule...', lines: 3),
      SizedBox(height: 16),

      // Etat carrosserie (identique web)
      _lbl('Etat carrosserie'),
      SizedBox(height: 8),
      Container(padding: EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: _kLight)),
        child: Column(children: [
          // Badge etat global
          Container(width: double.infinity, padding: EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: (_sinistres+_impacts+_rayures) == 0 ? Colors.green.shade50 : (_sinistres+_impacts+_rayures) <= 2 ? Colors.orange.shade50 : Colors.red.shade50,
              borderRadius: BorderRadius.circular(6)),
            child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon((_sinistres+_impacts+_rayures) == 0 ? Icons.check : Icons.warning_amber, size: 14,
                color: (_sinistres+_impacts+_rayures) == 0 ? Colors.green : (_sinistres+_impacts+_rayures) <= 2 ? Colors.orange : Colors.red),
              SizedBox(width: 6),
              Text(
                (_sinistres+_impacts+_rayures) == 0 ? 'Excellent etat' : (_sinistres+_impacts+_rayures) <= 2 ? 'Defauts mineurs' : 'Attention requise',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12,
                  color: (_sinistres+_impacts+_rayures) == 0 ? Colors.green : (_sinistres+_impacts+_rayures) <= 2 ? Colors.orange : Colors.red)),
            ]))),
          SizedBox(height: 14),
          Row(children: [
            Expanded(child: _etatWidget('Sinistres', _sinistres, Colors.red, Icons.warning_outlined, (v) => setState(() => _sinistres=v))),
            SizedBox(width: 8),
            Expanded(child: _etatWidget('Impacts', _impacts, Colors.orange, Icons.circle_outlined, (v) => setState(() => _impacts=v))),
            SizedBox(width: 8),
            Expanded(child: _etatWidget('Rayures', _rayures, Colors.amber.shade700, Icons.linear_scale, (v) => setState(() => _rayures=v))),
          ]),
        ])),
    ]));

  Widget _etatWidget(String l, int count, Color c, IconData i, Function(int) f) =>
    Container(padding: EdgeInsets.all(10),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(8), border: Border.all(color: c.withValues(alpha: 0.2))),
      child: Column(children: [
        Icon(i, color: c, size: 20),
        Text('$count', style: TextStyle(color: c, fontSize: 22, fontWeight: FontWeight.bold)),
        Text(l, style: TextStyle(color: c, fontSize: 11)),
        SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          GestureDetector(onTap: () { if (count > 0) f(count-1); },
            child: Container(padding: EdgeInsets.all(4), decoration: BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
              child: Icon(Icons.remove, color: c, size: 14))),
          SizedBox(width: 8),
          GestureDetector(onTap: () => f(count+1),
            child: Container(padding: EdgeInsets.all(4), decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)),
              child: Icon(Icons.add, color: Colors.white, size: 14))),
        ]),
      ]));

  Widget _tab3() => SingleChildScrollView(padding: EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _lbl('Numero d\'assurance'),
      SizedBox(height: 6),
      TextField(controller: _numAssurCtrl, style: const TextStyle(fontSize: 13),
        decoration: _deco('ex: ASS-2024-001234', icon: Icons.security_outlined)),
      SizedBox(height: 14),
      _lbl('Date d\'expiration assurance'),
      SizedBox(height: 6),
      TextField(controller: _expirationCtrl, style: const TextStyle(fontSize: 13),
        decoration: _deco('jj/mm/aaaa', icon: Icons.calendar_today_outlined)),
      SizedBox(height: 16),
      Container(padding: EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.orange.shade200)),
        child: Row(children: [
          Icon(Icons.notifications_outlined, color: Colors.orange.shade700, size: 16),
          SizedBox(width: 8),
          const Expanded(child: const Text('Rappel email 4 jours avant expiration\nRappel SMS 1 jour avant expiration', style: TextStyle(fontSize: 12))),
        ])),
    ]));

  Widget _tab4() => SingleChildScrollView(padding: EdgeInsets.all(16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _lbl('URL de la photo'),
      SizedBox(height: 6),
      TextField(controller: _photoCtrl, onChanged: (_) => setState(() {}), style: const TextStyle(fontSize: 13),
        decoration: _deco('https://...', icon: Icons.link)),
      SizedBox(height: 14),

      // Preview photo
      if (_photoCtrl.text.isNotEmpty) ...[
        ClipRRect(borderRadius: BorderRadius.circular(10),
          child: Image.network(_photoCtrl.text, height: 160, width: double.infinity, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(height: 100, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
              child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.broken_image, color: Colors.grey), SizedBox(height: 4), const Text('URL invalide', style: TextStyle(color: Colors.grey, fontSize: 12))])))),
        SizedBox(height: 14),
      ],

      // Zone upload (identique web)
      GestureDetector(onTap: () {},
        child: Container(
          height: 130,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.photo_camera_outlined, size: 36, color: _kSecondary),
            SizedBox(height: 8),
            const Text('Choisir une photo', style: TextStyle(color: _kPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
            SizedBox(height: 4),
            Text('PNG, JPG jusqu\'a 5MB', style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
          ]))),
    ]));

  void _sauvegarder() {
    if (_immatCtrl.text.isEmpty || _marque.isEmpty || _modeleCtrl.text.isEmpty || _prixCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Remplissez les champs obligatoires (*)'), backgroundColor: Colors.red));
      return;
    }
    final annee = int.tryParse(_anneeCtrl.text);
    if (annee != null && (DateTime.now().year - annee + DateTime.now().month/12) > 3.6) {
      showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('Vehicule trop ancien', style: TextStyle(color: Colors.orange)),
        content: const Text('Ce vehicule depasse 3.6 ans. Eligible pour la vente. Continuer quand meme ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: _kPrimary),
            onPressed: () { Navigator.pop(context); _confirmer(); },
            child: const Text('Ajouter quand meme', style: TextStyle(color: Colors.white))),
        ]));
      return;
    }
    _confirmer();
  }

  void _confirmer() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vehicule ajoute avec succes !'), backgroundColor: Colors.green));
  }
}