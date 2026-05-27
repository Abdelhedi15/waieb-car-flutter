import 'package:flutter/material.dart';
class ThemeService extends ChangeNotifier {
  bool _isDark = false;
  String _language = 'fr';
  bool get isDark => _isDark;
  String get language => _language;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;
  void toggleDark() { _isDark = !_isDark; notifyListeners(); }
  void setLanguage(String lang) { _language = lang; notifyListeners(); }
  static const Map<String, Map<String, String>> _tr = {
    'fr': {'vehicles':'Vehicules','reservations':'Reservations','notifications':'Notifications','settings':'Parametres','profile':'Mon Profil','favorites':'Favoris','comparator':'Comparateur','loyalty':'Fidelite','wallet':'Portefeuille','support':'Support','gps':'GPS','dark_mode':'Mode sombre','language':'Langue','logout':'Deconnexion','search':'Rechercher...','book':'Reserver','see_details':'Voir details','welcome':'Bienvenue','app_name':'Waieb Car'},
    'ar': {'vehicles':'السيارات','reservations':'الحجوزات','notifications':'الاشعارات','settings':'الاعدادات','profile':'ملفي','favorites':'المفضلة','comparator':'المقارنة','loyalty':'الولاء','wallet':'المحفظة','support':'الدعم','gps':'GPS','dark_mode':'الوضع المظلم','language':'اللغة','logout':'تسجيل الخروج','search':'بحث...','book':'احجز','see_details':'عرض التفاصيل','welcome':'مرحبا','app_name':'وايب كار'},
    'en': {'vehicles':'Vehicles','reservations':'Reservations','notifications':'Notifications','settings':'Settings','profile':'My Profile','favorites':'Favorites','comparator':'Comparator','loyalty':'Loyalty','wallet':'Wallet','support':'Support','gps':'GPS','dark_mode':'Dark mode','language':'Language','logout':'Logout','search':'Search...','book':'Book','see_details':'See details','welcome':'Welcome','app_name':'Waieb Car'},
  };
  String t(String key) => _tr[_language]?[key] ?? _tr['fr']![key] ?? key;
  ThemeData get lightTheme => ThemeData(useMaterial3: true, brightness: Brightness.light, primaryColor: const Color(0xFF1B3C53), scaffoldBackgroundColor: const Color(0xFFF5F7FA), colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B3C53), brightness: Brightness.light), appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF1B3C53), foregroundColor: Colors.white, elevation: 0), cardTheme: CardThemeData(color: Colors.white, elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
  ThemeData get darkTheme => ThemeData(useMaterial3: true, brightness: Brightness.dark, primaryColor: const Color(0xFF1B3C53), scaffoldBackgroundColor: const Color(0xFF121212), colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B3C53), brightness: Brightness.dark), appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF1A2332), foregroundColor: Colors.white, elevation: 0), cardTheme: CardThemeData(color: const Color(0xFF1E1E1E), elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))));
}





