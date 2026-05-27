import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../services/reservation_service.dart';
import '../models/user.dart';
import '../config/app_theme.dart';
import 'vehicles/vehicles_list_screen.dart';
import 'reservations/my_reservations_screen.dart';
import 'profile/profile_screen.dart';
import 'wallet_screen.dart';
import 'loyalty_screen.dart';
import 'gps_screen.dart';
import 'favorites_screen.dart';
import 'chat_support_screen.dart';
import 'comparator_screen.dart';
import 'admin/admin_dashboard_screen.dart';
import 'employee/staff_dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final svc = context.read<ReservationService>();
      context.read<LocationService>().startTrackingIfConfirmed(svc);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final role = auth.currentUser?.role;

    if (role == UserRole.admin) return const AdminDashboardScreen();
    if (role == UserRole.employee) return const StaffDashboardScreen();

    final screens = [
      const VehiclesListScreen(),
      const GpsScreen(),
      const MyReservationsScreen(),
      const FavoritesScreen(),
      const WalletScreen(),
      const LoyaltyScreen(),
      const ComparatorScreen(),
      const ChatSupportScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: WaiebColors.border, width: 1)),
          boxShadow: [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, -2))
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          selectedItemColor: WaiebColors.navy,
          unselectedItemColor: WaiebColors.textLight,
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 10,
          unselectedFontSize: 10,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.directions_car_outlined),
                activeIcon: Icon(Icons.directions_car),
                label: 'Véhicules'),
            BottomNavigationBarItem(
                icon: Icon(Icons.gps_fixed_outlined),
                activeIcon: Icon(Icons.gps_fixed),
                label: 'GPS'),
            BottomNavigationBarItem(
                icon: Icon(Icons.calendar_today_outlined),
                activeIcon: Icon(Icons.calendar_today),
                label: 'Réservations'),
            BottomNavigationBarItem(
                icon: Icon(Icons.favorite_outline),
                activeIcon: Icon(Icons.favorite),
                label: 'Favoris'),
            BottomNavigationBarItem(
                icon: Icon(Icons.account_balance_wallet_outlined),
                activeIcon: Icon(Icons.account_balance_wallet),
                label: 'Wallet'),
            BottomNavigationBarItem(
                icon: Icon(Icons.stars_outlined),
                activeIcon: Icon(Icons.stars),
                label: 'Fidélité'),
            BottomNavigationBarItem(
                icon: Icon(Icons.compare_arrows), label: 'Comparateur'),
            BottomNavigationBarItem(
                icon: Icon(Icons.chat_outlined),
                activeIcon: Icon(Icons.chat),
                label: 'Support'),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                activeIcon: Icon(Icons.person),
                label: 'Profil'),
          ],
        ),
      ),
    );
  }
}
