import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../screens/listing_detail_screen.dart';
import '../theme.dart';
import '../util/format.dart';
import 'comments_sheet.dart';
import 'common.dart';

String listingTitle(BuildContext context, Listing l) =>
    '${context.tr('rooms_n', {'n': l.rooms})} · ${context.tr(l.kind == 'rent' ? 'rent' : 'sale')}';

String priceText(BuildContext context, Listing l) => '${formatPrice(l.price)} ${context.tr('som')}';

Future<void> shareListing(BuildContext context, Listing l) async {
  final text = "U'y JAY: ${listingTitle(context, l)}\n${priceText(context, l)}\n${l.address}\n${l.phone}";
  await Share.share(text);
}

class ListingCard extends StatefulWidget {
  const ListingCard({super.key, required this.listing, this.top = false, this.onChanged});
  final Listing listing;
  final bool top;
  final VoidCallback? onChanged;

  @override
  State<ListingCard> createState() => _ListingCardState();
}

class _ListingCardState extends State<ListingCard> {
  int _page = 0;

  Listing get l => widget.listing;

  Future<void> _like() async {
    if (!await requireLogin(context) || !mounted) return;
    final v = !l.likedByMe;
    setState(() {
      l.likedByMe = v;
      l.likes += v ? 1 : -1;
    });
    try {
      await context.read<AppState>().repo.setLike(l.id, v);
    } catch (_) {
      if (mounted) {
        setState(() {
          l.likedByMe = !v;
          l.likes += v ? -1 : 1;
        });
      }
    }
  }

  Future<void> _save() async {
    if (!await requireLogin(context) || !mounted) return;
    final v = !l.savedByMe;
    setState(() => l.savedByMe = v);
    try {
      await context.read<AppState>().repo.setSaved(l.id, v);
      widget.onChanged?.call();
    } catch (_) {
      if (mounted) setState(() => l.savedByMe = !v);
    }
  }

  void _open() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l)))
      .then((_) {
        if (mounted) setState(() {});
      });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lang = context.watch<AppState>().lang;
    final imgs = l.images.isEmpty ? <String>[''] : l.images;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(children: [
            Avatar(name: l.ownerName, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.ownerName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                Text(timeAgo(lang, l.createdAt), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              ]),
            ),
            if (widget.top)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(color: Brand.greenSoft, borderRadius: BorderRadius.circular(8)),
                child: Text(context.tr('top'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Brand.green)),
              ),
          ]),
        ),
        GestureDetector(
          onTap: _open,
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(fit: StackFit.expand, children: [
              PageView.builder(
                itemCount: imgs.length,
                onPageChanged: (p) => setState(() => _page = p),
                itemBuilder: (_, i) => HousePhoto(url: imgs[i]),
              ),
              if (imgs.length > 1)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(10)),
                    child: Text('${_page + 1}/${imgs.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(children: [
            TextButton.icon(
              onPressed: _like,
              style: TextButton.styleFrom(foregroundColor: l.likedByMe ? Brand.red : scheme.onSurface),
              icon: Icon(l.likedByMe ? Icons.favorite : Icons.favorite_border, size: 24),
              label: Text('${l.likes}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            ),
            TextButton.icon(
              onPressed: () async {
                await showComments(context, l);
                if (mounted) setState(() {});
              },
              style: TextButton.styleFrom(foregroundColor: scheme.onSurface),
              icon: const Icon(Icons.mode_comment_outlined, size: 23),
              label: Text('${l.comments}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            ),
            IconButton(
              tooltip: 'Ulashish',
              onPressed: () => shareListing(context, l),
              icon: const Icon(Icons.send_outlined),
            ),
            const Spacer(),
            IconButton(
              tooltip: context.tr('save'),
              onPressed: _save,
              icon: Icon(l.savedByMe ? Icons.bookmark : Icons.bookmark_border, color: l.savedByMe ? Brand.green : null),
            ),
          ]),
        ),
        InkWell(
          onTap: _open,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(priceText(context, l),
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: scheme.primary)),
              const SizedBox(height: 4),
              Text(listingTitle(context, l), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(Icons.location_on_outlined, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(l.address,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// E'lonlar ro'yxati (lenta, qidiruv natijalari, saqlanganlar uchun umumiy).
class ListingList extends StatelessWidget {
  const ListingList({super.key, required this.items, required this.onRefresh, this.header, this.empty, this.showTop = false, this.onChanged});
  final List<Listing> items;
  final Future<void> Function() onRefresh;
  final List<Widget>? header;
  final String? empty;
  final bool showTop;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final head = header ?? const <Widget>[];
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        itemCount: head.length + (items.isEmpty ? 1 : items.length),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (ctx, i) {
          if (i < head.length) return head[i];
          if (items.isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 60),
              child: Column(children: [
                Icon(Icons.home_work_outlined, size: 56, color: Theme.of(ctx).colorScheme.outline),
                const SizedBox(height: 10),
                Text(empty ?? ctx.tr('no_listings'), textAlign: TextAlign.center),
              ]),
            );
          }
          final idx = i - head.length;
          return ListingCard(listing: items[idx], top: showTop && idx < 3 && items[idx].likes > 0, onChanged: onChanged);
        },
      ),
    );
  }
}
