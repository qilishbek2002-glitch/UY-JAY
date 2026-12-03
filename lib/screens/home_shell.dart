import 'package:flutter/material.dart';

import '../l10n.dart';
import 'chat_list_screen.dart';
import 'feed_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';
import 'search_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;
  // Har safar bo'lim ochilganda yangilanishi uchun kalitlar.
  final _keys = List.generate(5, (_) => UniqueKey());

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedScreen(key: _keys[0]),
      SearchScreen(key: _keys[1]),
      ChatListScreen(key: _keys[2]),
      SavedScreen(key: _keys[3]),
      ProfileScreen(key: _keys[4]),
    ];
    return Scaffold(
      body: IndexedStack(index: _i, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (v) => setState(() {
          if (v != 0 && v != 1) _keys[v] = UniqueKey();
          _i = v;
        }),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: context.tr('nav_home')),
          NavigationDestination(icon: const Icon(Icons.search), label: context.tr('nav_search')),
          NavigationDestination(icon: const Icon(Icons.chat_bubble_outline), selectedIcon: const Icon(Icons.chat_bubble), label: context.tr('nav_chat')),
          NavigationDestination(icon: const Icon(Icons.bookmark_border), selectedIcon: const Icon(Icons.bookmark), label: context.tr('nav_saved')),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: context.tr('nav_profile')),
        ],
      ),
    );
  }
}
