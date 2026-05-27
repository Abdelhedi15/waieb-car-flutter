import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/chat_service.dart';

const _kNavy = Color(0xFF1B3A6B);
const _kBg = Color(0xFFF5F7FA);

class ChatSupportScreen extends StatefulWidget {
  const ChatSupportScreen({super.key});
  @override
  State<ChatSupportScreen> createState() => _ChatSupportScreenState();
}

class _ChatSupportScreenState extends State<ChatSupportScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatService>().loadMessages();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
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
    await context.read<ChatService>().sendMessage(text);
    setState(() => _sending = false);
    _scrollBottom();
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatService>();
    final msgs = chat.messages;
    final showWelcome = msgs.isEmpty;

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
                  color: Colors.green.shade400,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2)),
              child: const Icon(Icons.support_agent,
                  color: Colors.white, size: 20)),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Support Waieb Car',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            Text('Assistant IA • Répond rapidement',
                style: TextStyle(fontSize: 10, color: Colors.white70)),
          ]),
        ]),
        // ✅ Email contact dans le header au lieu du numéro statique
        actions: [
          IconButton(
              icon: const Icon(Icons.email_outlined,
                  color: Colors.white70, size: 20),
              tooltip: 'waiebcarrent2026@gmail.com',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('📧 waiebcarrent2026@gmail.com'),
                    backgroundColor: _kNavy,
                    duration: Duration(seconds: 3)));
              }),
        ],
      ),
      body: Column(children: [
        // ✅ Bannière contact email (remplace le numéro statique)
        Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(children: [
              Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: _kNavy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.email_outlined,
                      color: _kNavy, size: 18)),
              const SizedBox(width: 10),
              const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Contact direct',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: _kNavy)),
                    Text('waiebcarrent2026@gmail.com',
                        style: TextStyle(color: Colors.grey, fontSize: 11)),
                  ])),
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                            color: Colors.green, shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    const Text('En ligne',
                        style: TextStyle(
                            color: Colors.green,
                            fontSize: 10,
                            fontWeight: FontWeight.w600)),
                  ])),
            ])),
        const Divider(height: 1),

        Expanded(
            child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.all(14),
          children: [
            if (showWelcome)
              _buildBotMsg(
                  'Bonjour ! Je suis l\'assistant Waieb Car. Comment puis-je vous aider ?'),
            if (showWelcome) const SizedBox(height: 8),
            if (showWelcome) _buildQuickReplies(),
            ...msgs.map((m) => _buildMsg(m)),
            if (_sending) _buildTyping(),
          ],
        )),
        _buildInput(),
      ]),
    );
  }

  Widget _buildMsg(ChatMessage m) {
    final isMe = m.isMe;
    final isEmployee = m.sender == 'employee';
    return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
            mainAxisAlignment:
                isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isMe)
                Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                        color: isEmployee ? Colors.orange : _kNavy,
                        shape: BoxShape.circle),
                    child: Icon(isEmployee ? Icons.person : Icons.support_agent,
                        color: Colors.white, size: 16)),
              Flexible(
                  child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.72),
                      decoration: BoxDecoration(
                          color: isMe ? _kNavy : Colors.white,
                          borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(isMe ? 16 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 16)),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4)
                          ]),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isMe && isEmployee)
                              Text('Employé',
                                  style: TextStyle(
                                      color: Colors.orange.shade700,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            Text(m.message,
                                style: TextStyle(
                                    color: isMe ? Colors.white : Colors.black87,
                                    fontSize: 13,
                                    height: 1.4)),
                            const SizedBox(height: 4),
                            Text(
                                '${m.createdAt.hour.toString().padLeft(2, '0')}:${m.createdAt.minute.toString().padLeft(2, '0')}',
                                style: TextStyle(
                                    color: isMe ? Colors.white54 : Colors.grey,
                                    fontSize: 10)),
                          ]))),
              if (isMe)
                Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(left: 6),
                    decoration: BoxDecoration(
                        color: _kNavy.withValues(alpha: 0.2),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.person_outline,
                        color: _kNavy, size: 16)),
            ]));
  }

  Widget _buildBotMsg(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 6),
            decoration:
                const BoxDecoration(color: _kNavy, shape: BoxShape.circle),
            child:
                const Icon(Icons.support_agent, color: Colors.white, size: 16)),
        Flexible(
            child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 4)
                    ]),
                child: Text(text,
                    style: const TextStyle(fontSize: 13, height: 1.4)))),
      ]));

  Widget _buildQuickReplies() => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        'Faire une reservation',
        'Trouver l\'agence',
        'Nos vehicules',
        'Documents requis'
      ]
          .map((opt) => GestureDetector(
              onTap: () {
                _ctrl.text = opt;
                _send();
              },
              child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kNavy.withValues(alpha: 0.3)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 4)
                      ]),
                  child: Text(opt,
                      style: const TextStyle(
                          color: _kNavy,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)))))
          .toList());

  Widget _buildTyping() => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(right: 6),
            decoration:
                const BoxDecoration(color: _kNavy, shape: BoxShape.circle),
            child:
                const Icon(Icons.support_agent, color: Colors.white, size: 16)),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: const SizedBox(
                width: 40,
                height: 16,
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _Dot(delay: 0),
                  SizedBox(width: 4),
                  _Dot(delay: 200),
                  SizedBox(width: 4),
                  _Dot(delay: 400),
                ]))),
      ]));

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
                    style: const TextStyle(fontSize: 13),
                    decoration: const InputDecoration(
                        hintText: 'Posez votre question...',
                        hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10))))),
        const SizedBox(width: 8),
        GestureDetector(
            onTap: _send,
            child: Container(
                width: 44,
                height: 44,
                decoration:
                    const BoxDecoration(color: _kNavy, shape: BoxShape.circle),
                child: _sending
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send, color: Colors.white, size: 20))),
      ]));
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
    _a = Tween<double>(begin: 0.3, end: 1.0).animate(_c);
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _a,
      builder: (_, __) => Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: _a.value),
              shape: BoxShape.circle)));
}
