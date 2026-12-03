import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/comments_sheet.dart';
import '../widgets/common.dart';
import '../widgets/listing_card.dart';
import 'chat_screen.dart';

const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _uaPackage = 'uz.uyjay.app';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({super.key, required this.listing});
  final Listing listing;
  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  int _page = 0;
  Listing get l => widget.listing;

  bool get _mine => context.read<AppState>().user?.id == l.ownerId;

  Future<void> _report() async {
    if (!await requireLogin(context) || !mounted) return;
    final reasons = ["Soxta e'lon", "Noto'g'ri narx yoki ma'lumot", 'Firibgarlik', 'Boshqa'];
    final r = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ctx.tr('report'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          for (final x in reasons) ListTile(title: Text(x), onTap: () => Navigator.pop(ctx, x)),
        ]),
      ),
    );
    if (r == null || !mounted) return;
    try {
      await context.read<AppState>().repo.report(l.id, r);
      if (mounted) toast(context, context.trR('report_sent'));
    } catch (_) {
      if (mounted) toast(context, context.trR('error'));
    }
  }

  Future<void> _chat() async {
    if (!await requireLogin(context) || !mounted) return;
    try {
      final id = await context.read<AppState>().repo.openConversation(l);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ChatScreen(conversationId: id, otherId: l.ownerId, otherName: l.ownerName, subtitle: listingTitle(context, l)),
      ));
    } catch (_) {
      if (mounted) toast(context, context.trR('error'));
    }
  }

  Future<void> _save() async {
    if (!await requireLogin(context) || !mounted) return;
    final v = !l.savedByMe;
    setState(() => l.savedByMe = v);
    try {
      await context.read<AppState>().repo.setSaved(l.id, v);
    } catch (_) {
      if (mounted) setState(() => l.savedByMe = !v);
    }
  }

  void _openMap() {
    if (l.lat == null || l.lng == null) return;
    final p = LatLng(l.lat!, l.lng!);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(l.address)),
        body: FlutterMap(
          options: MapOptions(initialCenter: p, initialZoom: 16),
          children: [
            TileLayer(urlTemplate: _tileUrl, userAgentPackageName: _uaPackage),
            MarkerLayer(markers: [Marker(point: p, width: 44, height: 44, child: const Icon(Icons.location_on, color: Brand.red, size: 44))]),
          ],
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final imgs = l.images.isEmpty ? <String>[''] : l.images;
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 280,
          actions: [
            IconButton(tooltip: 'Ulashish', onPressed: () => shareListing(context, l), icon: const Icon(Icons.send_outlined)),
            PopupMenuButton<String>(
              onSelected: (_) => _report(),
              itemBuilder: (ctx) => [PopupMenuItem(value: 'r', child: Text(ctx.tr('report')))],
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(fit: StackFit.expand, children: [
              PageView.builder(
                itemCount: imgs.length,
                onPageChanged: (p) => setState(() => _page = p),
                itemBuilder: (_, i) => HousePhoto(url: imgs[i]),
              ),
              if (imgs.length > 1)
                Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < imgs.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _page ? Brand.green : Colors.white,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ]),
                ),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          sliver: SliverList.list(children: [
            Text(priceText(context, l), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: scheme.primary)),
            const SizedBox(height: 4),
            Text(listingTitle(context, l), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.location_on_outlined, size: 20, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(child: Text(l.address, style: const TextStyle(fontSize: 14, height: 1.4))),
            ]),
            if (l.lat != null && l.lng != null) ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _openMap,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 150,
                    child: AbsorbPointer(
                      child: FlutterMap(
                        options: MapOptions(initialCenter: LatLng(l.lat!, l.lng!), initialZoom: 15),
                        children: [
                          TileLayer(urlTemplate: _tileUrl, userAgentPackageName: _uaPackage),
                          MarkerLayer(markers: [
                            Marker(point: LatLng(l.lat!, l.lng!), width: 40, height: 40, child: const Icon(Icons.location_on, color: Brand.red, size: 40)),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (l.description.trim().isNotEmpty) ...[
              const SizedBox(height: 18),
              SectionLabel(context.tr('description')),
              Text(l.description, style: const TextStyle(fontSize: 14, height: 1.5)),
            ],
            const SizedBox(height: 18),
            Card(
              child: ListTile(
                leading: Avatar(name: l.ownerName, size: 40),
                title: Text(l.ownerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(l.phone),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.favorite, color: Brand.red, size: 18),
                  const SizedBox(width: 4),
                  Text('${l.likes}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await showComments(context, l);
                if (mounted) setState(() {});
              },
              icon: const Icon(Icons.mode_comment_outlined),
              label: Text('${context.tr('comments')} (${l.comments})'),
            ),
            const SizedBox(height: 12),
            WarningBox(context.tr('warning_deals')),
          ]),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            IconButton.outlined(
              tooltip: context.tr('save'),
              onPressed: _save,
              icon: Icon(l.savedByMe ? Icons.bookmark : Icons.bookmark_border),
              style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: context.tr('call'),
              onPressed: l.phone.isEmpty ? null : () => launchUrl(Uri(scheme: 'tel', path: l.phone.replaceAll(' ', ''))),
              icon: const Icon(Icons.call_outlined),
              style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
            ),
            const SizedBox(width: 8),
            if (!_mine)
              Expanded(
                child: FilledButton.icon(
                  onPressed: _chat,
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: Text(context.tr('write_seller')),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
