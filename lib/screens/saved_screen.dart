import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../l10n.dart';
import '../widgets/listing_card.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});
  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  List<Listing>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await context.read<AppState>().repo.saved();
      if (mounted) setState(() => _items = r);
    } catch (_) {
      if (mounted) setState(() => _items = []);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('nav_saved'))),
        body: _items == null
            ? const Center(child: CircularProgressIndicator())
            : ListingList(items: _items!, onRefresh: _load, empty: context.tr('saved_empty'), onChanged: _load),
      );
}
