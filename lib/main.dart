import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'services/reservation_service.dart';
import 'services/theme_service.dart';
import 'services/notification_service.dart';
import 'services/chat_service.dart';
import 'services/favorites_service.dart';
import 'services/location_service.dart';
import 'screens/splash_screen.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'config/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  runApp(MultiProvider(providers: [
    ChangeNotifierProvider(create: (_) => AuthService()),
    ChangeNotifierProvider(create: (_) => ReservationService()),
    ChangeNotifierProvider(create: (_) => ThemeService()),
    ChangeNotifierProvider(create: (_) => NotificationService()),
    ChangeNotifierProvider(create: (_) => ChatService()),
    ChangeNotifierProvider(create: (_) => FavoritesService()),
    ChangeNotifierProvider(create: (_) => LocationService()),
  ], child: const WaiebCarApp()));
}

class WaiebCarApp extends StatelessWidget {
  const WaiebCarApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>();
    final isAr = theme.language == 'ar';
    return MaterialApp(
      title: 'Waieb Car',
      debugShowCheckedModeBanner: false,
      theme: WaiebTheme.lightTheme,
      darkTheme: WaiebTheme.darkTheme,
      themeMode: theme.themeMode,
      locale: Locale(theme.language),
      builder: (ctx, child) => Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: const SplashScreen(),
    );
  }
}
