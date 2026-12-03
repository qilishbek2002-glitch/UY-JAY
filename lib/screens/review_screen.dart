import 'package:flutter/material.dart';

import '../l10n.dart';
import '../theme.dart';

class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key, required this.months});
  final int months;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget step(IconData icon, String text, {bool active = false, bool done = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Icon(icon, color: done || active ? scheme.primary : scheme.outline),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active ? scheme.primary : (done ? scheme.onSurface : scheme.onSurfaceVariant),
                  )),
            ),
          ]),
        );
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 60, 28, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(color: Brand.greenSoft, borderRadius: BorderRadius.circular(60)),
                child: const Icon(Icons.schedule, size: 60, color: Brand.green),
              ),
            ),
            const SizedBox(height: 22),
            Text(context.tr('review_title'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(context.tr('review_text'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.55, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 22),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Column(children: [
                  step(Icons.check_circle, context.tr('step_sent'), done: true),
                  step(Icons.radio_button_checked, context.tr('step_review'), active: true),
                  step(Icons.radio_button_off, '${context.tr('step_live')} (${context.tr('months_n', {'n': months})})'),
                ]),
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: Text(context.tr('back_home')),
            ),
          ]),
        ),
      ),
    );
  }
}
