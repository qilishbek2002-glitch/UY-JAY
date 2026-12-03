import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/regions.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/listing_card.dart';
import 'create_listing_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _filter = SearchFilter()..kind = 'sale';
  List<Listing>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await context.read<AppState>().repo.feed(_filter);
      if (mounted) setState(() => _items = r);
    } catch (e) {
      if (mounted) {
        setState(() => _items = []);
        toast(context, context.trR('error'));
      }
    }
  }

  Future<void> _sell() async {
    if (!await requireLogin(context) || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreateListingScreen()));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: Brand.green, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.home_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 10),
          Text.rich(TextSpan(children: [
            TextSpan(text: "U'y ", style: TextStyle(color: scheme.onSurface)),
            TextSpan(text: 'JAY', style: TextStyle(color: scheme.primary)),
          ]), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ]),
      ),
      body: _items == null
          ? const Center(child: CircularProgressIndicator())
          : ListingList(
              items: _items!,
              onRefresh: _load,
              showTop: true,
              header: [
                FilledButton.icon(
                  onPressed: _sell,
                  icon: const Icon(Icons.add),
                  label: Text(context.tr('sell_btn')),
                ),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: 'sale', label: Text(context.tr('sale'))),
                    ButtonSegment(value: 'rent', label: Text(context.tr('rent'))),
                  ],
                  selected: {_filter.kind ?? 'sale'},
                  onSelectionChanged: (v) {
                    setState(() => _filter.kind = v.first);
                    _load();
                  },
                ),
                SizedBox(
                  height: 38,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    _chip(context.tr('all'), _filter.district == null, () => _setDistrict(null)),
                    for (final d in kQuickDistricts) _chip(shortDistrict(d), _filter.district == d, () => _setDistrict(d)),
                  ]),
                ),
              ],
            ),
    );
  }

  void _setDistrict(String? d) {
    setState(() => _filter.district = d);
    _load();
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          onSelected: (_) => onTap(),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      );
}
