import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class ChatMessage {
  final int id;
  final String sender; // 'client', 'bot', 'employee'
  final String message;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.sender,
    required this.message,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] ?? 0,
        sender: j['sender'] ?? 'bot',
        message: j['message'] ?? '',
        createdAt: DateTime.tryParse(j['created_at'] ?? '') ?? DateTime.now(),
      );

  bool get isMe => sender == 'client';
}

class ClientChat {
  final int clientId;
  final String clientName;
  final String telephone;
  final String lastMessage;
  final int unreadCount;

  ClientChat({
    required this.clientId,
    required this.clientName,
    required this.telephone,
    required this.lastMessage,
    required this.unreadCount,
  });

  factory ClientChat.fromJson(Map<String, dynamic> j) => ClientChat(
        clientId: j['client_id'] ?? 0,
        clientName: j['client_name'] ?? '',
        telephone: j['telephone'] ?? '',
        lastMessage: j['last_message'] ?? '',
        unreadCount: j['unread_count'] ?? 0,
      );
}

// ══════════════════════════════════════════
// WAIEB CAR — Prompt système pour Claude
// ══════════════════════════════════════════
const String _kSystemPrompt = '''
Tu es l'assistant virtuel de Waieb Car, une agence de location de véhicules en Tunisie.
Tu t'appelles "Waieb Assistant" et tu réponds toujours en français, de façon professionnelle, chaleureuse et concise.

Informations sur l'agence :
- Nom : Waieb Car
- Service : Location de véhicules courte et longue durée
- Contact : waiebcar@gmail.com
- Application mobile disponible sur Android
- Paiement : carte bancaire en ligne (acompte 10%) ou espèces au bureau (RDV requis)
- Réservation : via l'application mobile, onglet Réservations
- Annulation : possible depuis l'application, onglet "Mes réservations"
- Véhicules disponibles : citadines, berlines, SUV, cabriolets
- GPS intégré disponible pour localiser les véhicules

Ce que tu peux faire :
- Expliquer comment faire une réservation
- Informer sur les modes de paiement
- Donner des infos sur les véhicules disponibles
- Expliquer comment annuler ou modifier une réservation
- Répondre aux questions générales sur l'agence
- Orienter vers le support par email si nécessaire

Ce que tu NE dois PAS faire :
- Inventer des prix spécifiques (dis que ça dépend du véhicule et de la durée)
- Confirmer ou annuler une réservation toi-même
- Donner des informations personnelles sur les clients

Si tu ne sais pas répondre, dis poliment :
"Je ne dispose pas de cette information. Contactez-nous par email : waiebcar@gmail.com"

Réponds toujours de façon courte (2-3 phrases maximum sauf si on demande plus de détails).
''';

class ChatService extends ChangeNotifier {
  List<ChatMessage> _messages = [];
  List<ClientChat> _clientChats = [];
  bool _loading = false;

  List<ChatMessage> get messages => _messages;
  List<ClientChat> get clientChats => _clientChats;
  bool get loading => _loading;
  int get totalUnread => _clientChats.fold(0, (s, c) => s + c.unreadCount);

  // ══════════════════════════════════════════
  // CLIENT: charger historique
  // ══════════════════════════════════════════
  Future<void> loadMessages() async {
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.api}/chat/'),
              headers: AuthService.authHeaders)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        _messages = data.map((j) => ChatMessage.fromJson(j)).toList();
        notifyListeners();
      }
    } catch (e) {
      print('[chat] load error: $e');
    }
  }

  // ══════════════════════════════════════════
  // CLIENT: envoyer message → réponse Claude IA
  // ══════════════════════════════════════════
  Future<ChatMessage?> sendMessage(String text) async {
    // Ajout optimiste du message client
    final clientMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch,
      sender: 'client',
      message: text,
      createdAt: DateTime.now(),
    );
    _messages.add(clientMsg);
    notifyListeners();

    // 1. Essayer d'abord l'API Django Railway
    try {
      final res = await http
          .post(
            Uri.parse('${ApiConfig.api}/chat/'),
            headers: AuthService.authHeaders,
            body: jsonEncode({'message': text}),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        final botMsg = ChatMessage.fromJson(data);
        _messages.add(botMsg);
        notifyListeners();
        return botMsg;
      }
    } catch (_) {}

    // 2. Fallback : Claude via Anthropic API directement
    return await _askClaude(text);
  }

  // ══════════════════════════════════════════
  // CLAUDE IA — Anthropic API directe
  // ══════════════════════════════════════════
  Future<ChatMessage?> _askClaude(String userText) async {
    try {
      // Construire l'historique de conversation pour Claude
      final List<Map<String, String>> history = [];
      for (final m in _messages) {
        if (m.sender == 'client') {
          history.add({'role': 'user', 'content': m.message});
        } else if (m.sender == 'bot') {
          history.add({'role': 'assistant', 'content': m.message});
        }
      }
      // Le dernier message client est déjà dans history
      // S'assurer que le dernier message est bien le userText
      if (history.isEmpty || history.last['content'] != userText) {
        history.add({'role': 'user', 'content': userText});
      }

      final res = await http
          .post(
            Uri.parse('https://api.anthropic.com/v1/messages'),
            headers: {
              'Content-Type': 'application/json',
              'anthropic-version': '2023-06-01',
            },
            body: jsonEncode({
              'model': 'claude-haiku-4-5-20251001',
              'max_tokens': 300,
              'system': _kSystemPrompt,
              'messages': history,
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        final reply = data['content'][0]['text'] as String;
        final botMsg = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch + 1,
          sender: 'bot',
          message: reply,
          createdAt: DateTime.now(),
        );
        _messages.add(botMsg);
        notifyListeners();
        return botMsg;
      } else {
        throw Exception('Claude API error: ${res.statusCode}');
      }
    } catch (e) {
      print('[chat] Claude error: $e');
      // Fallback final si Claude aussi échoue
      final fallback = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch + 2,
        sender: 'bot',
        message: 'Désolé, notre assistant est temporairement indisponible. '
            'Pour toute demande, contactez-nous par email : waiebcar@gmail.com',
        createdAt: DateTime.now(),
      );
      _messages.add(fallback);
      notifyListeners();
      return fallback;
    }
  }

  // ══════════════════════════════════════════
  // EMPLOYEE: charger toutes les conversations
  // ══════════════════════════════════════════
  Future<void> loadClientChats() async {
    _loading = true;
    notifyListeners();
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.api}/chat/employee/'),
              headers: AuthService.authHeaders)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        _clientChats = data.map((j) => ClientChat.fromJson(j)).toList();
      }
    } catch (e) {
      print('[chat] loadClientChats error: $e');
    }
    _loading = false;
    notifyListeners();
  }

  // EMPLOYEE: charger messages d'un client
  Future<List<ChatMessage>> loadClientMessages(int clientId) async {
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.api}/chat/employee/$clientId/'),
              headers: AuthService.authHeaders)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final List data = jsonDecode(utf8.decode(res.bodyBytes));
        return data.map((j) => ChatMessage.fromJson(j)).toList();
      }
    } catch (e) {
      print('[chat] loadClientMessages error: $e');
    }
    return [];
  }

  // EMPLOYEE: répondre à un client
  Future<bool> replyToClient(int clientId, String message) async {
    try {
      final res = await http
          .post(
            Uri.parse('${ApiConfig.api}/chat/employee/'),
            headers: AuthService.authHeaders,
            body: jsonEncode({'client_id': clientId, 'message': message}),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        await loadClientChats();
        return true;
      }
    } catch (e) {
      print('[chat] reply error: $e');
    }
    return false;
  }

  void clearMessages() {
    _messages = [];
    notifyListeners();
  }
}
