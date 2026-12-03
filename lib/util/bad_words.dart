/// Ism va fikrlarda nojo'ya so'zlarni tekshirish (oddiy ro'yxat).
/// Ro'yxatni kengaytirish mumkin; admin panel orqali ham nazorat qilinadi.
const List<String> _bad = [
  'jalab', 'qanjiq', 'skotina', 'haromi', 'itvachcha', "og'zingga", 'sikay', 'sikish', 'qotaq', 'amcha',
  'suka', 'blyad', 'blya', 'xuy', 'huy', 'pizd', 'ebat', 'yebat', 'mudak', 'gandon', 'pidor', 'dolbayob',
  'fuck', 'shit', 'bitch', 'dick',
];

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r"[`'ʻʼ‘’]"), '')
    .replaceAll('0', 'o')
    .replaceAll('1', 'i')
    .replaceAll('3', 'e')
    .replaceAll('@', 'a')
    .replaceAll(RegExp(r'[^a-zа-яёқғўҳ]'), '');

bool containsBadWords(String text) {
  final n = _norm(text);
  for (final w in _bad) {
    if (n.contains(_norm(w))) return true;
  }
  return false;
}

/// Ism uchun: 2–40 belgi, nojo'ya so'zsiz.
bool isValidName(String name) {
  final t = name.trim();
  return t.length >= 2 && t.length <= 40 && !containsBadWords(t);
}
