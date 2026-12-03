import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/regions.dart';
import '../l10n.dart';
import '../widgets/common.dart';
import '../widgets/listing_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _f = SearchFilter()..kind = 'sale';
  final _q = TextEditingController();
  final _min = TextEditingController();
  final _max = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _search() {
    _f.query = _q.text;
    _f.minPrice = int.tryParse(_min.text.replaceAll(RegExp(r'\D'), ''));
    _f.maxPrice = int.tryParse(_max.text.replaceAll(RegExp(r'\D'), ''));
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => _ResultsScreen(filter: _f)));
  }

  void _reset() => setState(() {
        _f
          ..kind = 'sale'
          ..district = null
          ..rooms = {};
        _q.clear();
        _min.clear();
        _max.clear();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('nav_search')),
        actions: [TextButton(onPressed: _reset, child: Text(context.tr('reset')))],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _q,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.tr('search_hint')),
        ),
        const SizedBox(height: 18),
        SectionLabel(context.tr('type')),
        Wrap(spacing: 8, children: [
          for (final k in ['sale', 'rent'])
            ChoiceChip(
              label: Text(context.tr(k)),
              selected: _f.kind == k,
              showCheckmark: false,
              onSelected: (_) => setState(() => _f.kind = k),
            ),
        ]),
        const SizedBox(height: 18),
        SectionLabel(context.tr('rooms')),
        Row(children: [
          for (var n = 1; n <= 5; n++) ...[
            if (n > 1) const SizedBox(width: 6),
            Expanded(
              child: FilterChip(
                label: SizedBox(width: double.infinity, child: Text(n == 5 ? '5+' : '$n', textAlign: TextAlign.center)),
                selected: _f.rooms.contains(n),
                showCheckmark: false,
                onSelected: (v) => setState(() => v ? _f.rooms.add(n) : _f.rooms.remove(n)),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 18),
        SectionLabel(context.tr('price_som')),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _min,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(hintText: context.tr('price_from')),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _max,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(hintText: context.tr('price_to')),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        SectionLabel(context.tr('district')),
        Card(
          child: Column(children: [
            RadioListTile<String?>(
              value: null,
              groupValue: _f.district,
              onChanged: (v) => setState(() => _f.district = v),
              title: Text(context.tr('all')),
            ),
            for (final d in kDistricts)
              RadioListTile<String?>(
                value: d,
                groupValue: _f.district,
                onChanged: (v) => setState(() => _f.district = v),
                title: Text(d),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _search, child: Text(context.tr('show_results'))),
      ]),
    );
  }
}

class _ResultsScreen extends StatefulWidget {
  const _ResultsScreen({required this.filter});
  final SearchFilter filter;
  @override
  State<_ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<_ResultsScreen> {
  List<Listing>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await context.read<AppState>().repo.feed(widget.filter);
      if (mounted) setState(() => _items = r);
    } catch (_) {
      if (mounted) setState(() => _items = []);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('show_results'))),
        body: _items == null
            ? const Center(child: CircularProgressIndicator())
            : ListingList(items: _items!, onRefresh: _load),
      );
}
