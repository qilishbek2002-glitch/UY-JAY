import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../config.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../theme.dart';
import '../util/format.dart';
import '../widgets/common.dart';
import 'review_screen.dart';

Future<void> openTelegramBot() async {
  final bot = AppConfig.telegramBot.replaceAll('@', '');
  final uri = Uri.parse(bot.isEmpty ? 'https://t.me' : 'https://t.me/$bot');
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

class TariffScreen extends StatefulWidget {
  const TariffScreen({super.key, required this.draft});
  final ListingDraft draft;
  @override
  State<TariffScreen> createState() => _TariffScreenState();
}

class _TariffScreenState extends State<TariffScreen> {
  int _months = 1;
  bool _agree = false;
  bool _busy = false;
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<AppState>().refreshSettings();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = context.read<AppState>();
    final free = s.settings.freeMode;
    if (!_agree) {
      toast(context, context.trR('need_agree'));
      return;
    }
    final code = _code.text.trim();
    if (!free && code.isEmpty) {
      toast(context, context.trR('need_code'));
      return;
    }
    setState(() => _busy = true);
    try {
      await s.repo.createListing(widget.draft, _months, free ? null : code);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => ReviewScreen(months: _months)),
        (r) => r.isFirst,
      );
    } catch (e) {
      if (mounted) toast(context, e.toString() == 'code_invalid' ? context.trR('code_invalid') : '${context.trR('error')} ($e)');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final kind = widget.draft.kind;
    final prices = s.settings.prices[kind] ?? const {1: 0};
    final base = prices[1] ?? 0;
    final free = s.settings.freeMode;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('tariff_title'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (free) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Brand.green, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              const Icon(Icons.card_giftcard, color: Colors.white, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr('free_banner'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                  Text(context.tr('free_banner_sub'), style: const TextStyle(color: Colors.white, fontSize: 12)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
        ],
        SectionLabel(context.tr(kind == 'rent' ? 'choose_period_rent' : 'choose_period_sale')),
        for (final e in prices.entries) ...[
          _TariffTile(
            months: e.key,
            price: e.value,
            saving: base * e.key - e.value,
            selected: _months == e.key,
            free: free,
            onTap: () => setState(() => _months = e.key),
          ),
          const SizedBox(height: 8),
        ],
        if (!free) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(context.tr('how_pay'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 6),
                Text(context.tr('how_pay_steps'), style: TextStyle(fontSize: 13, height: 1.5, color: scheme.onSurfaceVariant)),
                const SizedBox(height: 10),
                OutlinedButton.icon(onPressed: openTelegramBot, icon: const Icon(Icons.send), label: Text(context.tr('open_bot'))),
                const SizedBox(height: 10),
                TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(labelText: context.tr('pay_code'), hintText: 'UJ-0000'),
                ),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 12),
        CheckboxListTile(
          value: _agree,
          onChanged: (v) => setState(() => _agree = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('agree_text'), style: const TextStyle(fontSize: 12, height: 1.45)),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Text(context.tr('submit_listing')),
          ),
        ),
      ),
    );
  }
}

class _TariffTile extends StatelessWidget {
  const _TariffTile({required this.months, required this.price, required this.saving, required this.selected, required this.free, required this.onTap});
  final int months;
  final int price;
  final int saving;
  final bool selected;
  final bool free;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF173326) : Brand.greenSoft) : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? scheme.primary : scheme.outline),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('months_n', {'n': months}), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                if (saving > 0 && !free)
                  Text(context.tr('you_save', {'x': formatPrice(saving)}),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: scheme.primary)),
              ]),
            ),
            Text(
              '${formatPrice(price)} ${context.tr('som')}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                decoration: free ? TextDecoration.lineThrough : null,
                color: selected ? scheme.primary : scheme.onSurface,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
