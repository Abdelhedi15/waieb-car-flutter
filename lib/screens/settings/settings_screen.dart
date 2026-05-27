import 'package:flutter/material.dart';
import '../map_screen.dart';

const _kPrimary = Color(0xFF1B3C53);
const _kBg = Color(0xFFF5F7FA);
const _kLight = Color(0xFFE3E3E3);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = false;
  String _langue = 'fr';
  bool _notifPush = true;
  bool _notifEmail = true;
  bool _notifSms = false;
  bool _notifRdv = true;
  bool _notifPromo = true;
  bool _gpsEnabled = true;

  final Map<String, String> _langues = {
    'fr': '🇫🇷 Francais',
    'ar': '🇹🇳 العربية',
    'en': '🇬🇧 English',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: Column(children: [
        Container(
            color: _kPrimary,
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 12, 16, 20),
            child: const Row(children: [
              Icon(Icons.settings, color: Colors.white, size: 24),
              SizedBox(width: 10),
              Text('Parametres',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
            ])),
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  // APPARENCE
                  _sec('Apparence', Icons.palette_outlined, [
                    _sw(
                        Icons.dark_mode,
                        Colors.indigo,
                        'Mode sombre',
                        _darkMode ? 'Theme sombre actif' : 'Theme clair actif',
                        _darkMode,
                        (v) => setState(() => _darkMode = v)),
                  ]),
                  const SizedBox(height: 14),

                  // LANGUE
                  _sec('Langue / Language / اللغة', Icons.language, [
                    ...['fr', 'ar', 'en'].map((l) => GestureDetector(
                        onTap: () => setState(() => _langue = l),
                        child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: _langue == l
                                    ? _kPrimary.withValues(alpha: 0.05)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: _langue == l
                                        ? _kPrimary
                                        : Colors.transparent,
                                    width: _langue == l ? 1.5 : 0)),
                            child: Row(children: [
                              Text(_langues[l]!,
                                  style: const TextStyle(fontSize: 15)),
                              const Spacer(),
                              if (_langue == l)
                                const Icon(Icons.check_circle,
                                    color: _kPrimary, size: 20),
                            ])))),
                  ]),
                  const SizedBox(height: 14),

                  // GPS
                  _sec('GPS & Localisation', Icons.gps_fixed, [
                    _sw(
                        Icons.gps_fixed,
                        Colors.green,
                        'GPS active',
                        _gpsEnabled
                            ? 'Localisation activee'
                            : 'Localisation desactivee',
                        _gpsEnabled,
                        (v) => setState(() => _gpsEnabled = v)),
                    _nav(
                        Icons.map_outlined,
                        Colors.blue,
                        'Voir l\'agence sur la carte',
                        () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const MapScreen()))),
                    _nav(
                        Icons.navigation_outlined,
                        Colors.orange,
                        'Itineraire vers l\'agence',
                        () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const MapScreen()))),
                    _nav(
                        Icons.share_location_outlined,
                        Colors.purple,
                        'Partager ma position',
                        () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const MapScreen()))),
                  ]),
                  const SizedBox(height: 14),

                  // NOTIFICATIONS
                  _sec('Notifications', Icons.notifications_outlined, [
                    _sw(
                        Icons.notifications_active,
                        Colors.orange,
                        'Notifications push',
                        'Alertes en temps reel',
                        _notifPush,
                        (v) => setState(() => _notifPush = v)),
                    _sw(
                        Icons.email_outlined,
                        Colors.blue,
                        'Notifications email',
                        'Confirmations par email',
                        _notifEmail,
                        (v) => setState(() => _notifEmail = v)),
                    _sw(
                        Icons.sms_outlined,
                        Colors.green,
                        'Notifications SMS',
                        'Alertes par SMS',
                        _notifSms,
                        (v) => setState(() => _notifSms = v)),
                    _sw(
                        Icons.event,
                        Colors.teal,
                        'Rappels RDV',
                        'Rappel 24h avant votre RDV',
                        _notifRdv,
                        (v) => setState(() => _notifRdv = v)),
                    _sw(
                        Icons.local_offer,
                        Colors.purple,
                        'Promotions',
                        'Offres speciales',
                        _notifPromo,
                        (v) => setState(() => _notifPromo = v)),
                  ]),
                  const SizedBox(height: 14),

                  // SECURITE
                  _sec('Securite', Icons.security, [
                    _nav(Icons.lock_outlined, Colors.red,
                        'Changer le mot de passe', () => _pwDialog()),
                    _nav(Icons.privacy_tip_outlined, Colors.teal,
                        'Politique de confidentialite', () => _showPolitique()),
                    _nav(Icons.description_outlined, Colors.blue,
                        'Conditions d\'utilisation', () => _showConditions()),
                  ]),
                  const SizedBox(height: 14),

                  // A PROPOS
                  _sec('A propos', Icons.info_outline, [
                    _info(Icons.directions_car, Colors.indigo, 'Application',
                        'Waieb Car v1.0.0'),
                    _info(Icons.location_on_outlined, Colors.orange, 'Adresse',
                        'Rue Taher Sfar, Sfax'),
                    _info(Icons.phone_outlined, Colors.green, 'Telephone',
                        '+216 71 000 001'),
                    _info(Icons.email_outlined, Colors.blue, 'Email',
                        'contact@waieb-car.tn'),
                  ]),
                  const SizedBox(height: 14),

                  // SUPPRIMER COMPTE
                  Container(
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _kLight)),
                      child: ListTile(
                          leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.delete_forever,
                                  color: Colors.red, size: 20)),
                          title: const Text('Supprimer mon compte',
                              style: TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w600)),
                          subtitle: const Text('Cette action est irreversible',
                              style: TextStyle(fontSize: 11)),
                          trailing: const Icon(Icons.chevron_right,
                              color: Colors.red),
                          onTap: () => showDialog(
                              context: context,
                              builder: (_) => AlertDialog(
                                      title: const Text('Supprimer ?',
                                          style: TextStyle(color: Colors.red)),
                                      content: const Text(
                                          'Cette action est irreversible.'),
                                      actions: [
                                        TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text('Annuler')),
                                        ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.red),
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text('Supprimer',
                                                style: TextStyle(
                                                    color: Colors.white)))
                                      ])))),

                  const SizedBox(height: 30),
                ]))),
      ]),
    );
  }

  Widget _sec(String t, IconData i, List<Widget> c) => Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kLight)),
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(children: [
              Icon(i, color: _kPrimary, size: 18),
              const SizedBox(width: 8),
              Text(t,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: _kPrimary))
            ])),
        Divider(color: _kLight, height: 1),
        ...c
      ]));

  Widget _sw(IconData i, Color c, String t, String s, bool v,
          ValueChanged<bool> f) =>
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(i, color: c, size: 18)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(t,
                      style: const TextStyle(
                          fontWeight: FontWeight.w500, fontSize: 13)),
                  Text(s,
                      style: const TextStyle(color: Colors.grey, fontSize: 11))
                ])),
            Switch(value: v, onChanged: f, activeThumbColor: _kPrimary)
          ]));

  Widget _nav(IconData i, Color c, String t, VoidCallback f) => ListTile(
      leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: c.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(i, color: c, size: 18)),
      title: Text(t,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
      onTap: f);

  Widget _info(IconData i, Color c, String l, String v) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: c.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(i, color: c, size: 18)),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, style: const TextStyle(color: Colors.grey, fontSize: 11)),
          Text(v,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13))
        ])
      ]));

  void _pwDialog() => showDialog(
      context: context,
      builder: (_) => AlertDialog(
              title: const Text('Changer le mot de passe'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                const TextField(
                    obscureText: true,
                    decoration: InputDecoration(
                        labelText: 'Ancien mot de passe',
                        prefixIcon: Icon(Icons.lock_outline))),
                const SizedBox(height: 12),
                const TextField(
                    obscureText: true,
                    decoration: InputDecoration(
                        labelText: 'Nouveau mot de passe',
                        prefixIcon: Icon(Icons.lock_outline))),
                const SizedBox(height: 12),
                const TextField(
                    obscureText: true,
                    decoration: InputDecoration(
                        labelText: 'Confirmer',
                        prefixIcon: Icon(Icons.lock_outline))),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler')),
                ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: _kPrimary),
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Mot de passe change !'),
                          backgroundColor: Colors.green));
                    },
                    child: const Text('Confirmer',
                        style: TextStyle(color: Colors.white))),
              ]));

  void _showPolitique() => showDialog(
      context: context,
      builder: (_) => AlertDialog(
              title: const Text('Politique de confidentialite',
                  style: TextStyle(color: _kPrimary)),
              content: const SingleChildScrollView(
                  child: Text(
                      'Waieb Car respecte votre vie privee. Vos donnees personnelles sont collectees uniquement pour gerer vos reservations et ameliorer nos services. Elles ne sont jamais vendues a des tiers.\n\nNous utilisons votre localisation GPS uniquement avec votre consentement pour calculer la distance jusqu\'a notre agence et vous proposer un itineraire.\n\nVos donnees sont securisees et stockees conformement a la legislation tunisienne en vigueur.',
                      style: TextStyle(fontSize: 13, height: 1.5))),
              actions: [
                ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(backgroundColor: _kPrimary),
                    child: const Text('Fermer',
                        style: TextStyle(color: Colors.white)))
              ]));

  void _showConditions() => showDialog(
      context: context,
      builder: (_) => AlertDialog(
              title: const Text('Conditions d\'utilisation',
                  style: TextStyle(color: _kPrimary)),
              content: const SingleChildScrollView(
                  child: Text(
                      'En utilisant l\'application Waieb Car, vous acceptez les conditions suivantes :\n\n1. L\'age minimum pour louer est de 21 ans.\n2. Un permis de conduire valide est obligatoire.\n3. Un acompte de 10% est requis pour confirmer toute reservation.\n4. Toute annulation doit etre effectuee 48h avant la date de prise en charge.\n5. Le vehicule doit etre restitue propre et avec un plein de carburant.\n6. Waieb Car se reserve le droit de refuser une reservation.',
                      style: TextStyle(fontSize: 13, height: 1.5))),
              actions: [
                ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(backgroundColor: _kPrimary),
                    child: const Text('Fermer',
                        style: TextStyle(color: Colors.white)))
              ]));
}
