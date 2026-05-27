import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/chat_service.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kGreen = Color(0xFF16A34A);
const _kAmber = Color(0xFFE8A020);
const _kBg = Color(0xFFF5F7FA);

class AdminChatScreen extends StatefulWidget {
  const AdminChatScreen({super.key});
  @override
  State<AdminChatScreen> createState() => _AdminChatScreenState();
}

class _AdminChatScreenState extends State<AdminChatScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatService>().loadClientChats();
    });
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) context.read<ChatService>().loadClientChats();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatService>();
    final clients = chat.clientChats;

    return Scaffold(
        backgroundColor: _kBg,
        body: Column(children: [
          // ── Header
          Container(
              color: _kNavy,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(children: [
                Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.chat_bubble_outline,
                        color: Colors.white, size: 20)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Row(children: [
                        const Text('Messages Clients',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        if (chat.totalUnread > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(12)),
                              child: Text('${chat.totalUnread}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold))),
                        ],
                      ]),
                      Text(
                          '${clients.length} conversation${clients.length != 1 ? 's' : ''}  •  Actualisation auto 10s',
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 11)),
                    ])),
                // Refresh indicator
                chat.loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : IconButton(
                        icon: const Icon(Icons.refresh,
                            color: Colors.white70, size: 20),
                        onPressed: () =>
                            context.read<ChatService>().loadClientChats()),
              ])),

          // ── Liste clients
          Expanded(
              child: chat.loading && clients.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: _kNavy))
                  : clients.isEmpty
                      ? Center(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.chat_bubble_outline,
                              size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          const Text('Aucun message client',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 15)),
                          const SizedBox(height: 8),
                          const Text(
                              'Les messages des clients apparaîtront ici',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 12)),
                        ]))
                      : RefreshIndicator(
                          onRefresh: () =>
                              context.read<ChatService>().loadClientChats(),
                          child: ListView.separated(
                              padding: const EdgeInsets.all(12),
                              itemCount: clients.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, i) {
                                final c = clients[i];
                                return _ClientTile(
                                    chat: c,
                                    onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) => _ChatDetailScreen(
                                                clientId: c.clientId,
                                                clientName: c.clientName,
                                                isAdmin: true))));
                              }))),
        ]));
  }
}

// ══════════════════════════════════════════
// TILE CLIENT
// ══════════════════════════════════════════
class _ClientTile extends StatelessWidget {
  final ClientChat chat;
  final VoidCallback onTap;
  const _ClientTile({required this.chat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasUnread = chat.unreadCount > 0;
    return GestureDetector(
        onTap: onTap,
        child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: hasUnread
                        ? _kNavy.withValues(alpha: 0.3)
                        : const Color(0xFFE5E7EB),
                    width: hasUnread ? 1.5 : 1),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8)
                ]),
            child: Row(children: [
              // Avatar
              Stack(children: [
                Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                        color: hasUnread ? _kNavy : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(24)),
                    child: Center(
                        child: Text(
                            chat.clientName.isNotEmpty
                                ? chat.clientName[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                                color: hasUnread
                                    ? Colors.white
                                    : Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                                fontSize: 18)))),
                // Online indicator
                Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                            color: _kGreen,
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.white, width: 2)))),
              ]),
              const SizedBox(width: 12),
              // Info
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Expanded(
                          child: Text(chat.clientName,
                              style: TextStyle(
                                  fontWeight: hasUnread
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  fontSize: 14,
                                  color: _kNavy))),
                      if (hasUnread)
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(12)),
                            child: Text('${chat.unreadCount}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold))),
                    ]),
                    const SizedBox(height: 4),
                    Text(chat.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: hasUnread ? Colors.black87 : Colors.grey,
                            fontSize: 12,
                            fontWeight: hasUnread
                                ? FontWeight.w500
                                : FontWeight.normal)),
                    if (chat.telephone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(children: [
                        const Icon(Icons.phone_outlined,
                            size: 11, color: Colors.grey),
                        const SizedBox(width: 3),
                        Text(chat.telephone,
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 11)),
                      ]),
                    ],
                  ])),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ])));
  }
}

// ══════════════════════════════════════════
// ÉCRAN DÉTAIL CONVERSATION
// ══════════════════════════════════════════
class _ChatDetailScreen extends StatefulWidget {
  final int clientId;
  final String clientName;
  final bool isAdmin;
  const _ChatDetailScreen(
      {required this.clientId,
      required this.clientName,
      required this.isAdmin});
  @override
  State<_ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<_ChatDetailScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  List<ChatMessage> _msgs = [];
  bool _sending = false;
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    // Auto-refresh every 5s for real-time feel
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    final msgs =
        await context.read<ChatService>().loadClientMessages(widget.clientId);
    if (mounted) {
      final wasAtBottom = _scroll.hasClients &&
          _scroll.position.pixels >= _scroll.position.maxScrollExtent - 50;
      setState(() {
        _msgs = msgs;
        _loading = false;
      });
      if (wasAtBottom || !silent) _scrollBottom();
    }
  }

  void _scrollBottom() {
    Future.delayed(const Duration(milliseconds: 200), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    _ctrl.clear();
    setState(() => _sending = true);
    final ok =
        await context.read<ChatService>().replyToClient(widget.clientId, text);
    if (ok) await _load(silent: true);
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
            backgroundColor: _kNavy,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Row(children: [
              Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle),
                  child: Center(
                      child: Text(
                          widget.clientName.isNotEmpty
                              ? widget.clientName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)))),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(widget.clientName,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                    Row(children: [
                      Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                              color: _kGreen, shape: BoxShape.circle)),
                      const SizedBox(width: 4),
                      const Text('En ligne',
                          style:
                              TextStyle(fontSize: 10, color: Colors.white70)),
                    ]),
                  ])),
            ]),
            actions: [
              IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: () => _load()),
            ]),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: _kNavy))
            : Column(children: [
                // Messages count bar
                Container(
                    color: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(children: [
                      const Icon(Icons.info_outline,
                          size: 13, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                          '${_msgs.length} message${_msgs.length != 1 ? 's' : ''} dans cette conversation',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 11)),
                    ])),
                // Messages
                Expanded(
                    child: _msgs.isEmpty
                        ? Center(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                Icon(Icons.chat_bubble_outline,
                                    size: 48, color: Colors.grey.shade300),
                                const SizedBox(height: 12),
                                const Text('Aucun message',
                                    style: TextStyle(color: Colors.grey)),
                                const SizedBox(height: 4),
                                const Text('Démarrez la conversation',
                                    style: TextStyle(
                                        color: Colors.grey, fontSize: 12)),
                              ]))
                        : ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                            itemCount: _msgs.length,
                            itemBuilder: (_, i) {
                              final showDate = i == 0 ||
                                  _msgs[i].createdAt.day !=
                                      _msgs[i - 1].createdAt.day;
                              return Column(children: [
                                if (showDate)
                                  _DateDivider(date: _msgs[i].createdAt),
                                _MsgBubble(msg: _msgs[i]),
                              ]);
                            })),
                // Input
                _buildInput(),
              ]));
  }

  Widget _buildInput() => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)
      ]),
      child: Row(children: [
        Expanded(
            child: Container(
                decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFE3E3E3))),
                child: TextField(
                    controller: _ctrl,
                    onSubmitted: (_) => _send(),
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                        hintText: 'Répondre à ${widget.clientName}...',
                        hintStyle:
                            const TextStyle(color: Colors.grey, fontSize: 13),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10))))),
        const SizedBox(width: 8),
        GestureDetector(
            onTap: _send,
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: _sending ? Colors.grey : _kNavy,
                    shape: BoxShape.circle),
                child: _sending
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send, color: Colors.white, size: 20))),
      ]));
}

// ══════════════════════════════════════════
// MESSAGE BUBBLE
// ══════════════════════════════════════════
class _MsgBubble extends StatelessWidget {
  final ChatMessage msg;
  const _MsgBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final isClient = msg.sender == 'client';
    final isEmployee = msg.sender == 'employee';
    final isBot = msg.sender == 'bot';
    final isFromMe = !isClient; // admin/employee side

    Color avatarColor = isClient
        ? Colors.grey.shade400
        : isEmployee
            ? _kAmber
            : _kNavy;
    IconData avatarIcon = isClient
        ? Icons.person
        : isEmployee
            ? Icons.badge
            : Icons.support_agent;

    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
            mainAxisAlignment:
                isFromMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isFromMe) ...[
                Container(
                    width: 30,
                    height: 30,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                        color: avatarColor, shape: BoxShape.circle),
                    child: Icon(avatarIcon, color: Colors.white, size: 16)),
              ],
              Flexible(
                  child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.7),
                      decoration: BoxDecoration(
                          color: isFromMe ? _kNavy : Colors.white,
                          borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(isFromMe ? 16 : 4),
                              bottomRight: Radius.circular(isFromMe ? 4 : 16)),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4)
                          ]),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isFromMe) ...[
                              Text(
                                  isClient
                                      ? 'Client'
                                      : isEmployee
                                          ? 'Employé'
                                          : 'Assistant IA',
                                  style: TextStyle(
                                      color: isClient
                                          ? Colors.grey.shade600
                                          : isEmployee
                                              ? _kAmber
                                              : _kNavy,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 3),
                            ],
                            Text(msg.message,
                                style: TextStyle(
                                    color: isFromMe
                                        ? Colors.white
                                        : Colors.black87,
                                    fontSize: 13,
                                    height: 1.4)),
                            const SizedBox(height: 4),
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(
                                  '${msg.createdAt.hour.toString().padLeft(2, '0')}:${msg.createdAt.minute.toString().padLeft(2, '0')}',
                                  style: TextStyle(
                                      color: isFromMe
                                          ? Colors.white54
                                          : Colors.grey.shade400,
                                      fontSize: 10)),
                              if (isFromMe) ...[
                                const SizedBox(width: 4),
                                Icon(Icons.done_all,
                                    size: 12, color: Colors.white54),
                              ],
                            ]),
                          ]))),
              if (isFromMe) ...[
                Container(
                    width: 30,
                    height: 30,
                    margin: const EdgeInsets.only(left: 6),
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.support_agent,
                        color: _kNavy, size: 16)),
              ],
            ]));
  }
}

// ── Date divider
class _DateDivider extends StatelessWidget {
  final DateTime date;
  const _DateDivider({required this.date});

  String _label() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) return "Aujourd'hui";
    if (d == today.subtract(const Duration(days: 1))) return "Hier";
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Expanded(child: Divider(color: Colors.grey.shade300)),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(_label(),
                style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 11,
                    fontWeight: FontWeight.w500))),
        Expanded(child: Divider(color: Colors.grey.shade300)),
      ]));
}
