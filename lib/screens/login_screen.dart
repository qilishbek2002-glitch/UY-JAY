import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Google orqali kirish. Muvaffaqiyatli bo'lsa true qaytaradi.
Future<bool> signInFlow(BuildContext context) async {
  final s = context.read<AppState>();
  try {
    await s.signIn();
    return true;
  } catch (e) {
    if (context.mounted && e.toString() != 'cancelled') {
      toast(context, '${context.trR('error')} ($e)');
    }
    return false;
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - 56),
              child: IntrinsicHeight(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SizedBox(height: 24),
                  Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(color: Brand.green, borderRadius: BorderRadius.circular(28)),
                      child: const Icon(Icons.home_rounded, color: Colors.white, size: 58),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: "U'y ", style: TextStyle(color: scheme.onSurface)),
                      const TextSpan(text: 'JAY', style: TextStyle(color: Brand.green)),
                    ]), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1)),
                  ),
                  const SizedBox(height: 8),
                  Text(context.tr('app_tagline'),
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant, height: 1.5)),
                  const SizedBox(height: 32),
                  SectionLabel(context.tr('choose_lang')),
                  Row(children: [
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _LangButton(
                          label: kLangNames[i],
                          selected: s.lang == i && s.langChosen,
                          onTap: () => s.setLang(i),
                        ),
                      ),
                    ],
                  ]),
                  const Spacer(),
                  const SizedBox(height: 24),
                  if (s.repo.isDemo) ...[
                    WarningBox(context.tr('demo_mode')),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    onPressed: _busy
                        ? null
                        : () async {
                            if (!s.langChosen) await s.setLang(s.lang);
                            setState(() => _busy = true);
                            if (context.mounted) await signInFlow(context);
                            if (mounted) setState(() => _busy = false);
                          },
                    icon: _busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('G', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF4285F4))),
                    label: Text(context.tr('google_login')),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () async {
                      if (!s.langChosen) await s.setLang(s.lang);
                      await s.continueAsGuest();
                    },
                    child: Text(context.tr('guest')),
                  ),
                  const SizedBox(height: 12),
                  Text(context.tr('login_note'),
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.5, color: scheme.onSurfaceVariant)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LangButton extends StatelessWidget {
  const _LangButton({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          backgroundColor: selected ? Brand.greenSoft : null,
          foregroundColor: selected ? Brand.green : scheme.onSurface,
          side: BorderSide(color: selected ? Brand.green : scheme.outlineVariant, width: selected ? 2 : 1),
        ),
        onPressed: onTap,
        child: FittedBox(child: Text(label)),
      ),
    );
  }
}
