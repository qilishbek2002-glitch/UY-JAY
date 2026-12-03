import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';
import 'config.dart';
import 'data/demo_repo.dart';
import 'data/repo.dart';
import 'data/supa_repo.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Repo repo;
  if (AppConfig.hasServer) {
    await Supabase.initialize(url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
    repo = SupaRepo();
  } else {
    repo = DemoRepo();
  }
  final state = AppState(repo);
  await state.load();
  runApp(ChangeNotifierProvider.value(value: state, child: const UyJayApp()));
}

class UyJayApp extends StatelessWidget {
  const UyJayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final showLogin = !s.langChosen || (!s.loggedIn && !s.guest);
    return MaterialApp(
      title: "U'y JAY",
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
      home: showLogin ? const LoginScreen() : const HomeShell(),
    );
  }
}
