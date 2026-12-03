import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme.dart';
import '../util/format.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});
  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  List<Conversation>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    if (!s.loggedIn) {
      setState(() => _items = []);
      return;
    }
    try {
      final r = await s.repo.conversations();
      if (mounted) setState(() => _items = r);
    } catch (_) {
      if (mounted) setState(() => _items = []);
    }
  }

  Future<void> _deleteSheet(Conversation c) async {
    final both = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${c.otherName} — ${ctx.tr('delete_chat')}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('delete_me'))),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: Brand.red, side: const BorderSide(color: Brand.red)),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('delete_both')),
            ),
            const SizedBox(height: 4),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('cancel'))),
          ]),
        ),
      ),
    );
    if (both == null || !mounted) return;
    try {
      await context.read<AppState>().repo.deleteConversation(c.id, forBoth: both);
      _load();
    } catch (_) {
      if (mounted) toast(context, context.trR('error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    Widget body;
    if (_items == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_items!.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(color: Brand.greenSoft, borderRadius: BorderRadius.circular(52)),
              child: const Icon(Icons.chat_bubble_outline, size: 48, color: Brand.green),
            ),
            const SizedBox(height: 16),
            Text(context.tr('no_messages'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(context.tr('no_messages_hint'), textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5)),
            if (!s.loggedIn) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  if (await requireLogin(context)) _load();
                },
                child: Text(context.tr('login')),
              ),
            ],
          ]),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          itemCount: _items!.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 80),
          itemBuilder: (_, i) {
            final c = _items![i];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Avatar(name: c.otherName, size: 52),
              title: Text(c.otherName, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (c.listingTitle.isNotEmpty)
                  Text(c.listingTitle, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: scheme.primary)),
                Text(c.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
              trailing: Text(hhmm(c.lastAt), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ChatScreen(conversationId: c.id, otherId: c.otherId, otherName: c.otherName, subtitle: c.listingTitle),
                ));
                _load();
              },
              onLongPress: () => _deleteSheet(c),
            );
          },
        ),
      );
    }
    return Scaffold(appBar: AppBar(title: Text(context.tr('messages'))), body: body);
  }
}
