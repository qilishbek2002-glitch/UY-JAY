import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/models.dart';
import 'data/repo.dart';

class AppState extends ChangeNotifier {
  AppState(this.repo);

  final Repo repo;
  int lang = 0;
  bool dark = false;
  bool langChosen = false;
  AppUser? user;
  bool guest = false;
  AppSettings settings = AppSettings.defaults();

  bool get loggedIn => user != null;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    lang = p.getInt('lang') ?? 0;
    dark = p.getBool('dark') ?? false;
    langChosen = p.containsKey('lang');
    guest = p.getBool('guest') ?? false;
    try {
      user = await repo.currentUser();
    } catch (_) {}
    try {
      settings = await repo.settings();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setLang(int v) async {
    lang = v;
    langChosen = true;
    (await SharedPreferences.getInstance()).setInt('lang', v);
    notifyListeners();
  }

  Future<void> setDark(bool v) async {
    dark = v;
    (await SharedPreferences.getInstance()).setBool('dark', v);
    notifyListeners();
  }

  Future<void> continueAsGuest() async {
    guest = true;
    (await SharedPreferences.getInstance()).setBool('guest', true);
    notifyListeners();
  }

  Future<void> signIn() async {
    user = await repo.signInWithGoogle();
    guest = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    await repo.signOut();
    user = null;
    guest = false;
    (await SharedPreferences.getInstance()).setBool('guest', false);
    notifyListeners();
  }

  Future<void> updateName(String name) async {
    await repo.updateName(name);
    user = user?.copyWith(name: name);
    notifyListeners();
  }

  Future<void> refreshSettings() async {
    try {
      settings = await repo.settings();
      notifyListeners();
    } catch (_) {}
  }
}
