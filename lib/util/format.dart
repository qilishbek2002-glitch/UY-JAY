import '../l10n.dart';

/// 450000000 -> "450 000 000"
String formatPrice(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return (v < 0 ? '-' : '') + b.toString();
}

String timeAgo(int lang, DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return trWith(lang, 'just_now');
  if (d.inHours < 1) return trWith(lang, 'min_ago', {'n': d.inMinutes});
  if (d.inDays < 1) return trWith(lang, 'hour_ago', {'n': d.inHours});
  return trWith(lang, 'day_ago', {'n': d.inDays});
}

String hhmm(DateTime t) {
  final l = t.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}
