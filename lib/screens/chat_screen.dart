import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme.dart';
import '../util/bad_words.dart';
import '../util/format.dart';
import '../widgets/common.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversationId, required this.otherId, required this.otherName, this.subtitle = ''});
  final String conversationId;
  final String otherId;
  final String otherName;
  final String subtitle;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  late final Stream<List<Message>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.read<AppState>().repo.messages(widget.conversationId);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    if (containsBadWords(t)) {
      toast(context, context.trR('name_bad'));
      return;
    }
    _ctrl.clear();
    try {
      await context.read<AppState>().repo.sendMessage(widget.conversationId, t);
    } catch (_) {
      if (mounted) toast(context, context.trR('error'));
    }
  }

  Future<void> _menu(String v) async {
    final repo = context.read<AppState>().repo;
    try {
      if (v == 'block') {
        await repo.blockUser(widget.otherId);
        if (mounted) toast(context, context.trR('blocked'));
      } else if (v == 'me' || v == 'both') {
        await repo.deleteConversation(widget.conversationId, forBoth: v == 'both');
        if (mounted) Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) toast(context, context.trR('error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<AppState>().repo.myId;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          Avatar(name: widget.otherName, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.otherName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              if (widget.subtitle.isNotEmpty)
                Text(widget.subtitle, style: TextStyle(fontSize: 12, color: scheme.primary, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
        actions: [
          PopupMenuButton<String>(
            onSelected: _menu,
            itemBuilder: (ctx) => [
              PopupMenuItem(value: 'block', child: Text(ctx.tr('block'))),
              PopupMenuItem(value: 'me', child: Text(ctx.tr('delete_me'))),
              PopupMenuItem(value: 'both', child: Text(ctx.tr('delete_both'), style: const TextStyle(color: Brand.red))),
            ],
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<List<Message>>(
            stream: _stream,
            builder: (ctx, snap) {
              final msgs = snap.data ?? const <Message>[];
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(14),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final m = msgs[msgs.length - 1 - i];
                  final mine = m.senderId == me;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(ctx).size.width * 0.75),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.fromLTRB(13, 9, 13, 7),
                      decoration: BoxDecoration(
                        color: mine ? Brand.green : scheme.surface,
                        border: mine ? null : Border.all(color: scheme.outlineVariant),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(mine ? 16 : 4),
                          bottomRight: Radius.circular(mine ? 4 : 16),
                        ),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(m.text, style: TextStyle(color: mine ? Colors.white : scheme.onSurface, fontSize: 14, height: 1.4)),
                        const SizedBox(height: 2),
                        Text(hhmm(m.createdAt),
                            style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : scheme.onSurfaceVariant)),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: context.tr('type_message'),
                    counterText: '',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                    fillColor: scheme.surfaceContainerHighest,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(onPressed: _send, icon: const Icon(Icons.send_rounded)),
            ]),
          ),
        ),
      ]),
    );
  }
}
