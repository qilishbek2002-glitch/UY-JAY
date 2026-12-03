import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../l10n.dart';
import '../screens/login_screen.dart';
import '../theme.dart';

/// Uy rasmi yoki rasm bo'lmasa — yashil fonli belgi.
class HousePhoto extends StatelessWidget {
  const HousePhoto({super.key, this.url, this.fit = BoxFit.cover});
  final String? url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final ph = Container(
      color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1C2A23) : Brand.photo,
      alignment: Alignment.center,
      child: const Icon(Icons.home_outlined, size: 48, color: Color(0xFF4C7A61)),
    );
    if (url == null || url!.isEmpty) return ph;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      placeholder: (_, __) => ph,
      errorWidget: (_, __, ___) => ph,
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.size = 36});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    final ini = parts.isEmpty
        ? '?'
        : parts.length == 1
            ? parts[0][0].toUpperCase()
            : (parts[0][0] + parts[1][0]).toUpperCase();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: Brand.greenSoft,
      child: Text(ini, style: TextStyle(color: Brand.green, fontWeight: FontWeight.w800, fontSize: size * 0.36)),
    );
  }
}

/// Kirish talab qilinadigan amallar uchun: kirmagan bo'lsa — taklif oynasi.
Future<bool> requireLogin(BuildContext context) async {
  final s = context.read<AppState>();
  if (s.loggedIn) return true;
  final go = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(ctx.tr('login_required'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('google_login'))),
      ]),
    ),
  );
  if (go != true || !context.mounted) return false;
  return signInFlow(context);
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
}

class WarningBox extends StatelessWidget {
  const WarningBox(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2B2416) : Brand.warnBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12, height: 1.45)),
      );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );
}
