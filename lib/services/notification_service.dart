import 'package:flutter/material.dart';
class AppNotification {
  final int id;
  final String title;
  final String body;
  final String type;
  final DateTime createdAt;
  bool isRead;
  AppNotification({required this.id, required this.title, required this.body, required this.type, required this.createdAt, this.isRead = false});
}
class NotificationService extends ChangeNotifier {
  final List<AppNotification> _notifications = [
    AppNotification(id:1, title:'Reservation confirmee', body:'Votre reservation pour Volkswagen Polo du 28/04 au 30/04 a ete confirmee.', type:'reservation', createdAt: DateTime.now().subtract(const Duration(minutes: 5))),
    AppNotification(id:2, title:'Offre speciale -20%', body:'Profitez de 20% de reduction sur toutes les berlines ce weekend !', type:'promo', createdAt: DateTime.now().subtract(const Duration(hours: 2))),
    AppNotification(id:3, title:'Points fidelite', body:'Vous avez gagne 150 points fidelite. Total: 850 points.', type:'loyalty', createdAt: DateTime.now().subtract(const Duration(hours: 5))),
    AppNotification(id:4, title:'RDV demain', body:'Rappel: votre rendez-vous est demain a 9h00 a l agence Waieb Car Sfax.', type:'system', createdAt: DateTime.now().subtract(const Duration(days: 1))),
    AppNotification(id:5, title:'Facture disponible', body:'Votre facture pour la reservation numero 1042 est disponible.', type:'reservation', createdAt: DateTime.now().subtract(const Duration(days: 2))),
  ];
  List<AppNotification> get all => List.unmodifiable(_notifications);
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  void markRead(int id) { final idx = _notifications.indexWhere((n) => n.id == id); if (idx != -1) { _notifications[idx].isRead = true; notifyListeners(); } }
  void markAllRead() { for (final n in _notifications) { n.isRead = true; } notifyListeners(); }
  void addNotification({required String title, required String body, required String type}) { _notifications.insert(0, AppNotification(id: _notifications.length + 1, title: title, body: body, type: type, createdAt: DateTime.now())); notifyListeners(); }
  void deleteNotification(int id) { _notifications.removeWhere((n) => n.id == id); notifyListeners(); }
  IconData iconForType(String type) { switch (type) { case 'reservation': return Icons.calendar_today; case 'promo': return Icons.local_offer; case 'loyalty': return Icons.star; default: return Icons.notifications; } }
  Color colorForType(String type) { switch (type) { case 'reservation': return const Color(0xFF1B3C53); case 'promo': return Colors.orange; case 'loyalty': return Colors.amber; default: return Colors.blue; } }
}
