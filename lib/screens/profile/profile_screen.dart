import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';

const _kPrimary = Color(0xFF1B3C53);
const _kSecondary = Color(0xFF456882);
const _kLight = Color(0xFFE3E3E3);
const _kBg = Color(0xFFF5F7FA);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notifGmail = true;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.currentUser;
    if (user == null) {
      return Scaffold(
          backgroundColor: _kBg,
          body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.person_off_outlined, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('Vous n\'etes pas connecte',
                style: TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 20),
            ElevatedButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const LoginScreen())),
                style: ElevatedButton.styleFrom(
                    backgroundColor: _kPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: const Text('Se connecter',
                    style: TextStyle(color: Colors.white))),
          ])));
    }

    final initials = user.fullName.isNotEmpty
        ? user.fullName
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : '?';

    return Scaffold(
        backgroundColor: _kBg,
        body: SingleChildScrollView(
            child: Column(children: [
          // HEADER
          Container(
              color: _kPrimary,
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.of(context).padding.top + 20, 16, 30),
              child: Column(children: [
                Stack(children: [
                  Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [_kSecondary, _kPrimary],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3)),
                      child: Center(
                          child: Text(initials,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 28)))),
                  Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                          onTap: () => _showEditDialog(context, user),
                          child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: _kPrimary, width: 2)),
                              child: const Icon(Icons.edit,
                                  color: _kPrimary, size: 14)))),
                ]),
                const SizedBox(height: 12),
                Text(user.fullName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(user.email,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 4),
                Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(user.role.name.toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600))),
              ])),

          Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                _section('Informations personnelles', Icons.person_outline, [
                  _infoTile(
                      Icons.email_outlined, 'Email', user.email, Colors.blue),
                  _actionTile(Icons.edit_outlined, 'Modifier mes informations',
                      Colors.blue, () => _showEditDialog(context, user)),
                  _actionTile(Icons.lock_outlined, 'Changer le mot de passe',
                      Colors.orange, () => _showChangeMdp(context)),
                ]),
                const SizedBox(height: 14),
                _section('Notifications', Icons.notifications_outlined, [
                  _switchTile(
                      Icons.email_outlined,
                      'Notifications par Gmail',
                      user.email,
                      Colors.red,
                      _notifGmail,
                      (v) => setState(() => _notifGmail = v)),
                ]),
                const SizedBox(height: 14),
                _section('Support', Icons.support_outlined, [
                  _actionTile(Icons.help_outline, 'Aide & FAQ', Colors.blue,
                      () => _showFaq(context)),
                  _actionTile(Icons.gavel_outlined, 'Conditions generales',
                      Colors.purple, () => _showConditions(context)),
                ]),
                const SizedBox(height: 14),
                SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                        onPressed: () => _confirmerDeconnexion(context, auth),
                        style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12))),
                        icon: const Icon(Icons.logout, color: Colors.red),
                        label: const Text('Se deconnecter',
                            style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 15)))),
                const SizedBox(height: 20),
              ])),
        ])));
  }

  Widget _section(String title, IconData icon, List<Widget> children) =>
      Container(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)
              ]),
          child: Column(children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Row(children: [
                  Icon(icon, color: _kPrimary, size: 18),
                  const SizedBox(width: 8),
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _kPrimary))
                ])),
            Divider(color: _kLight, height: 1),
            ...children,
          ]));

  Widget _infoTile(IconData icon, String label, String value, Color color) =>
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 18)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(label,
                      style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                ])),
          ]));

  Widget _actionTile(
          IconData icon, String label, Color color, VoidCallback onTap) =>
      InkWell(
          onTap: onTap,
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: color, size: 18)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(label,
                        style: const TextStyle(
                            fontWeight: FontWeight.w500, fontSize: 13))),
                const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
              ])));

  Widget _switchTile(IconData icon, String label, String sub, Color color,
          bool value, ValueChanged<bool> onChanged) =>
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 18)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w500, fontSize: 13)),
                  if (sub.isNotEmpty)
                    Text(sub,
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 11)),
                ])),
            Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: _kPrimary),
          ]));

  void _showEditDialog(BuildContext context, dynamic user) {
    final nomCtrl = TextEditingController(text: user.nom);
    final prenomCtrl = TextEditingController(text: user.prenom);
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Row(children: [
                  Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: _kPrimary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.edit_outlined,
                          color: _kPrimary, size: 20)),
                  const SizedBox(width: 10),
                  const Text('Modifier mes infos',
                      style: TextStyle(fontSize: 16))
                ]),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  _dialogField(prenomCtrl, 'Prenom', Icons.person_outline),
                  const SizedBox(height: 12),
                  _dialogField(nomCtrl, 'Nom', Icons.person_outline),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Annuler',
                          style: TextStyle(color: Colors.red))),
                  ElevatedButton(
                      onPressed: () async {
                        final auth = context.read<AuthService>();
                        await auth.updateProfile(
                            nom: nomCtrl.text.trim(),
                            prenom: prenomCtrl.text.trim());
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Informations mises a jour !'),
                                backgroundColor: Colors.green));
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: _kPrimary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                      child: const Text('Sauvegarder',
                          style: TextStyle(color: Colors.white))),
                ]));
  }

  void _showChangeMdp(BuildContext context) {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confCtrl = TextEditingController();
    bool o1 = true, o2 = true, o3 = true;
    bool loading = false;
    showDialog(
        context: context,
        builder: (_) => StatefulBuilder(
            builder: (ctx, setS) => AlertDialog(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    title: Row(children: [
                      Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.lock_outlined,
                              color: Colors.orange, size: 20)),
                      const SizedBox(width: 10),
                      const Text('Changer le MDP',
                          style: TextStyle(fontSize: 16))
                    ]),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      _mdpField(oldCtrl, 'Ancien mot de passe', o1,
                          () => setS(() => o1 = !o1)),
                      const SizedBox(height: 12),
                      _mdpField(newCtrl, 'Nouveau mot de passe', o2,
                          () => setS(() => o2 = !o2)),
                      const SizedBox(height: 12),
                      _mdpField(confCtrl, 'Confirmer', o3,
                          () => setS(() => o3 = !o3)),
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Annuler',
                              style: TextStyle(color: Colors.red))),
                      ElevatedButton(
                          onPressed: loading
                              ? null
                              : () async {
                                  if (newCtrl.text.trim().isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Entrez un nouveau mot de passe'),
                                            backgroundColor: Colors.red));
                                    return;
                                  }
                                  if (newCtrl.text != confCtrl.text) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Les mots de passe ne correspondent pas'),
                                            backgroundColor: Colors.red));
                                    return;
                                  }
                                  if (newCtrl.text.length < 6) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content:
                                                Text('Minimum 6 caracteres'),
                                            backgroundColor: Colors.red));
                                    return;
                                  }
                                  setS(() => loading = true);
                                  final auth = context.read<AuthService>();
                                  final ok = await auth.changePassword(
                                      oldCtrl.text.trim(), newCtrl.text.trim());
                                  setS(() => loading = false);
                                  if (ok) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Mot de passe change avec succes !'),
                                            backgroundColor: Colors.green));
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Ancien mot de passe incorrect'),
                                            backgroundColor: Colors.red));
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10))),
                          child: loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : const Text('Modifier',
                                  style: TextStyle(color: Colors.white))),
                    ])));
  }

  void _showFaq(BuildContext context) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20))),
        builder: (_) => DraggableScrollableSheet(
            initialChildSize: 0.75,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            expand: false,
            builder: (_, ctrl) => SingleChildScrollView(
                controller: ctrl,
                padding: const EdgeInsets.all(20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                          child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(2)))),
                      const SizedBox(height: 16),
                      const Text('Aide & FAQ',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _kPrimary)),
                      const SizedBox(height: 16),
                      ...[
                        (
                          'Comment reserver un vehicule ?',
                          'Parcourez la liste des vehicules disponibles, selectionnez vos dates, puis confirmez. Un acompte est calcule automatiquement.'
                        ),
                        (
                          'Comment est calcule l\'acompte ?',
                          'L\'acompte varie selon la duree :\n• 1-3 jours → 20%\n• 4-7 jours → 30%\n• 8-14 jours → 40%\n• 15+ jours → 50%\n\nExemple : Golf 2j x 85 DT = 170 DT → acompte 34 DT (20%)'
                        ),
                        (
                          'Les prix changent-ils selon la saison ?',
                          'Oui :\n• Juin / Septembre : +25% (haute saison)\n• Juillet / Aout : +50% (tres haute saison)\n• Le reste de l\'annee : prix normal\n\nLe prix affiché sur chaque véhicule est le prix de base hors saison.'
                        ),
                        (
                          'Quels documents sont necessaires ?',
                          'CIN valide, permis de conduire (minimum 2 ans), caution remboursable a la restitution.'
                        ),
                        (
                          'Comment annuler une reservation ?',
                          'Contactez-nous au moins 48h avant. Annulation > 48h : remboursement 100%. Annulation < 48h : acompte perdu.'
                        ),
                        (
                          'Comment fonctionne le RDV especes ?',
                          'Selectionnez "Paiement en agence", choisissez un creneau pour payer l\'acompte au bureau. Lun-Sam 8h-19h.'
                        ),
                        (
                          'Puis-je modifier ma reservation ?',
                          'Oui, contactez-nous par telephone ou via le support. Modifications possibles sous reserve de disponibilite.'
                        ),
                      ].map((faq) => ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: Text(faq.$1,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: _kPrimary)),
                              children: [
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(faq.$2,
                                        style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 13,
                                            height: 1.6)))
                              ])),
                    ]))));
  }

  void _showConditions(BuildContext context) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20))),
        builder: (_) => DraggableScrollableSheet(
            initialChildSize: 0.75,
            maxChildSize: 0.95,
            minChildSize: 0.5,
            expand: false,
            builder: (_, ctrl) => SingleChildScrollView(
                controller: ctrl,
                padding: const EdgeInsets.all(20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                          child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(2)))),
                      const SizedBox(height: 16),
                      const Text('Conditions Generales',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _kPrimary)),
                      const SizedBox(height: 4),
                      const Text('Waieb Car Rent — Sfax, Tunisie',
                          style: TextStyle(color: Colors.grey, fontSize: 13)),
                      const SizedBox(height: 16),
                      _condSection('1. Conditions de location',
                          'Age minimum 21 ans. Permis valide depuis 2 ans. CIN ou passeport obligatoire.'),
                      _condSection('2. Acompte dynamique',
                          '• 1-3 jours : 20%\n• 4-7 jours : 30%\n• 8-14 jours : 40%\n• 15+ jours : 50%\nObligatoire pour confirmer la reservation.'),
                      _condSection('3. Prix saisonniers',
                          '• Juin / Septembre : +25%\n• Juillet / Aout : +50%\nLe prix de base est applique hors saison.'),
                      _condSection('4. Caution',
                          'Exigee a la prise en charge. Restituee apres verification a la restitution.'),
                      _condSection('5. Annulation',
                          '> 48h : remboursement integral.\n< 48h : acompte non rembourse.'),
                      _condSection('6. Etat du vehicule',
                          'Restituer dans le meme etat. Tout dommage prelevé sur la caution.'),
                      _condSection('7. Carburant',
                          'Vehicule remis plein. Restitution plein obligatoire.'),
                    ]))));
  }

  Widget _condSection(String title, String content) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 14, color: _kPrimary)),
        const SizedBox(height: 6),
        Text(content,
            style:
                const TextStyle(color: Colors.grey, fontSize: 13, height: 1.6)),
      ]));

  void _confirmerDeconnexion(BuildContext context, AuthService auth) {
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: const Text('Se deconnecter ?'),
                content: const Text('Voulez-vous vraiment vous deconnecter ?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Annuler')),
                  ElevatedButton(
                      onPressed: () {
                        auth.logout();
                        Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                            (_) => false);
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10))),
                      child: const Text('Deconnecter',
                          style: TextStyle(color: Colors.white))),
                ]));
  }

  Widget _dialogField(TextEditingController c, String label, IconData icon,
          {TextInputType type = TextInputType.text}) =>
      TextField(
          controller: c,
          keyboardType: type,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
              labelText: label,
              labelStyle: const TextStyle(color: _kSecondary, fontSize: 12),
              prefixIcon: Icon(icon, color: _kSecondary, size: 18),
              filled: true,
              fillColor: const Color(0xFFF5F7FA),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: _kLight)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: _kLight)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12)));

  Widget _mdpField(TextEditingController c, String label, bool obscure,
          VoidCallback toggle) =>
      TextField(
          controller: c,
          obscureText: obscure,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
              labelText: label,
              labelStyle: const TextStyle(color: _kSecondary, fontSize: 12),
              prefixIcon:
                  const Icon(Icons.lock_outlined, color: _kSecondary, size: 18),
              suffixIcon: IconButton(
                  icon: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: Colors.grey,
                      size: 18),
                  onPressed: toggle),
              filled: true,
              fillColor: const Color(0xFFF5F7FA),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: _kLight)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12)));
}
