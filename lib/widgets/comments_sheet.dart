import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../util/bad_words.dart';
import '../util/format.dart';
import 'common.dart';

Future<void> showComments(BuildContext context, Listing listing) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _CommentsSheet(listing: listing),
    );

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({required this.listing});
  final Listing listing;
  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _ctrl = TextEditingController();
  List<Comment>? _items;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final c = await context.read<AppState>().repo.comments(widget.listing.id);
      if (mounted) setState(() => _items = c);
    } catch (_) {
      if (mounted) setState(() => _items = []);
    }
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    if (containsBadWords(text)) {
      toast(context, context.trR('name_bad'));
      return;
    }
    if (!await requireLogin(context) || !mounted) return;
    setState(() => _sending = true);
    try {
      await context.read<AppState>().repo.addComment(widget.listing.id, text);
      widget.listing.comments++;
      _ctrl.clear();
      await _load();
    } catch (e) {
      if (mounted) toast(context, context.trR('error'));
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AppState>().lang;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(children: [
          Text(context.tr('comments'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Expanded(
            child: _items == null
                ? const Center(child: CircularProgressIndicator())
                : _items!.isEmpty
                    ? Center(child: Text('—', style: TextStyle(color: scheme.onSurfaceVariant)))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: _items!.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (_, i) {
                          final c = _items![i];
                          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Avatar(name: c.userName, size: 32),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text.rich(TextSpan(children: [
                                  TextSpan(text: '${c.userName}  ', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  TextSpan(text: timeAgo(lang, c.createdAt), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                                ])),
                                const SizedBox(height: 2),
                                Text(c.text, style: const TextStyle(height: 1.4)),
                              ]),
                            ),
                          ]);
                        },
                      ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  maxLength: 500,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(hintText: context.tr('write_comment'), counterText: ''),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_rounded),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
