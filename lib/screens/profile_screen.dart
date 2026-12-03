import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme.dart';
import '../util/bad_words.dart';
import '../util/format.dart';
import '../widgets/common.dart';
import '../widgets/listing_card.dart';
import 'listing_detail_screen.dart';
import 'tariff_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Listing>? _mine;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    if (!s.loggedIn) {
      setState(() => _mine = []);
      return;
    }
    try {
      final r = await s.repo.myListings();
      if (mounted) setState(() => _mine = r);
    } catch (_) {
      if (mounted) setState(() => _mine = []);
    }
  }

  Future<void> _editName() async {
    final s = context.read<AppState>();
    final ctrl = TextEditingController(text: s.user?.name ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('full_name')),
        content: TextField(controller: ctrl, autofocus: true, maxLength: 40),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: Text(ctx.tr('save'))),
        ],
      ),
    );
    if (name == null || !mounted) return;
    if (!isValidName(name)) {
      toast(context, context.trR('name_bad'));
      return;
    }
    try {
      await s.updateName(name);
      if (mounted) toast(context, context.trR('saved_ok'));
    } catch (_) {
      if (mounted) toast(context, context.trR('error'));
    }
  }

  Future<void> _delete(Listing l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(ctx.tr('delete_listing_q')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Brand.red, minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('delete')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AppState>().repo.deleteListing(l.id);
      if (mounted) toast(context, context.trR('listing_deleted'));
      _load();
    } catch (_) {
      if (mounted) toast(context, context.trR('error'));
    }
  }

  Future<void> _edit(Listing l) async {
    final price = TextEditingController(text: '${l.price}');
    final phone = TextEditingController(text: l.phone);
    final desc = TextEditingController(text: l.description);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(ctx.tr('edit'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          TextField(
            controller: price,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: ctx.tr('price_som')),
          ),
          const SizedBox(height: 10),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: ctx.tr('phone'))),
          const SizedBox(height: 10),
          TextField(controller: desc, minLines: 3, maxLines: 6, decoration: InputDecoration(labelText: ctx.tr('description'))),
          const SizedBox(height: 14),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('save'))),
        ]),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AppState>().repo.updateListing(
            l.id,
            price: int.tryParse(price.text) ?? l.price,
            phone: phone.text.trim(),
            description: desc.text.trim(),
          );
      if (mounted) toast(context, context.trR('saved_ok'));
      _load();
    } catch (_) {
      if (mounted) toast(context, context.trR('error'));
    }
  }

  Future<void> _extend(Listing l) async {
    final s = context.read<AppState>();
    final free = s.settings.freeMode;
    final code = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${ctx.tr('extend')}: ${ctx.tr('months_n', {'n': 1})} — ${formatPrice(s.settings.extendPrice[l.kind] ?? 0)} ${ctx.tr('som')}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          if (!free) ...[
            Text(ctx.tr('how_pay_steps'), style: const TextStyle(fontSize: 13, height: 1.5)),
            const SizedBox(height: 10),
            OutlinedButton.icon(onPressed: openTelegramBot, icon: const Icon(Icons.send), label: Text(ctx.tr('open_bot'))),
            const SizedBox(height: 10),
            TextField(controller: code, decoration: InputDecoration(labelText: ctx.tr('pay_code'))),
            const SizedBox(height: 14),
          ],
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('extend'))),
        ]),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await s.repo.extendListing(l.id, free ? null : code.text.trim());
      if (mounted) toast(context, context.trR('saved_ok'));
      _load();
    } catch (e) {
      if (mounted) toast(context, e.toString() == 'code_invalid' ? context.trR('code_invalid') : context.trR('error'));
    }
  }

  void _support() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(ctx.tr('help_admin'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(ctx.tr('support_text'), style: const TextStyle(height: 1.5)),
            const SizedBox(height: 14),
            FilledButton.icon(onPressed: openTelegramBot, icon: const Icon(Icons.send), label: Text(ctx.tr('open_bot'))),
          ]),
        ),
      ),
    );
  }

  Future<void> _chooseLang() async {
    final s = context.read<AppState>();
    final v = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            ListTile(
              title: Text(kLangNames[i]),
              trailing: s.lang == i ? const Icon(Icons.check, color: Brand.green) : null,
              onTap: () => Navigator.pop(ctx, i),
            ),
        ]),
      ),
    );
    if (v != null) s.setLang(v);
  }

  String _status(Listing l) {
    switch (l.status) {
      case 'active':
        return l.daysLeft > 0 ? context.tr('status_active', {'n': l.daysLeft}) : context.tr('status_expired');
      case 'rejected':
        return context.tr('status_rejected');
      case 'expired':
        return context.tr('status_expired');
      default:
        return context.tr('status_pending');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav_profile'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (s.loggedIn)
            InkWell(
              onTap: _editName,
              borderRadius: BorderRadius.circular(12),
              child: Row(children: [
                Avatar(name: s.user!.name, size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.user!.name.isEmpty ? '—' : s.user!.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    Text(context.tr('edit'), style: TextStyle(fontSize: 13, color: scheme.primary, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
            )
          else
            FilledButton(
              onPressed: () async {
                if (await requireLogin(context)) _load();
              },
              child: Text(context.tr('google_login')),
            ),
          if (s.loggedIn) ...[
            const SizedBox(height: 20),
            SectionLabel(context.tr('my_listings')),
            if (_mine == null)
              const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
            else if (_mine!.isEmpty)
              Text(context.tr('no_listings'), style: TextStyle(color: scheme.onSurfaceVariant))
            else
              for (final l in _mine!) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(children: [
                      InkWell(
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l))),
                        child: Row(children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(width: 56, height: 56, child: HousePhoto(url: l.images.isEmpty ? null : l.images.first)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(listingTitle(context, l), style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('♥ ${l.likes} · ${l.comments} ${context.tr('comments').toLowerCase()}',
                                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                            ]),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: l.status == 'active' ? Brand.greenSoft : const Color(0xFFFFF1D6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(_status(l),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: l.status == 'active' ? Brand.green : const Color(0xFF8A5A00),
                                )),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: OutlinedButton(onPressed: () => _edit(l), child: Text(context.tr('edit')))),
                        const SizedBox(width: 6),
                        Expanded(child: OutlinedButton(onPressed: () => _extend(l), child: Text(context.tr('extend')))),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(foregroundColor: Brand.red),
                            onPressed: () => _delete(l),
                            child: Text(context.tr('delete')),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            WarningBox(context.tr('extend_note', {
              's': formatPrice(s.settings.extendPrice['sale'] ?? 0),
              'r': formatPrice(s.settings.extendPrice['rent'] ?? 0),
            })),
          ],
          const SizedBox(height: 20),
          SectionLabel(context.tr('settings')),
          Card(
            child: Column(children: [
              SwitchListTile(value: s.dark, onChanged: s.setDark, title: Text(context.tr('dark_mode'))),
              const Divider(height: 1),
              ListTile(
                title: Text(context.tr('language')),
                trailing: Text('${kLangNames[s.lang]} ›', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700)),
                onTap: _chooseLang,
              ),
              const Divider(height: 1),
              ListTile(
                title: Text(context.tr('help_admin')),
                trailing: const Icon(Icons.support_agent),
                onTap: _support,
              ),
            ]),
          ),
          if (s.loggedIn) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: s.signOut,
              style: TextButton.styleFrom(foregroundColor: Brand.red),
              child: Text(context.tr('logout')),
            ),
          ],
          if (s.repo.isDemo) ...[
            const SizedBox(height: 12),
            WarningBox(context.tr('demo_mode')),
          ],
        ]),
      ),
    );
  }
}
