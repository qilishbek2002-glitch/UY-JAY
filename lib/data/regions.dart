/// Qoraqalpog'iston Respublikasi shahar va tumanlari.
/// Keyinchalik butun O'zbekistonga kengaytirish uchun shu ro'yxatga qo'shiladi.
const List<String> kDistricts = [
  'Nukus shahri',
  'Taxiatosh shahri',
  'Amudaryo tumani',
  'Beruniy tumani',
  "Bo'zatov tumani",
  'Chimboy tumani',
  "Ellikqal'a tumani",
  'Kegeyli tumani',
  "Mo'ynoq tumani",
  'Nukus tumani',
  "Qanliko'l tumani",
  "Qo'ng'irot tumani",
  "Qorao'zak tumani",
  'Shumanay tumani',
  "Taxtako'pir tumani",
  "To'rtko'l tumani",
  "Xo'jayli tumani",
];

/// Lentadagi tezkor filtr tugmalari uchun qisqa nomlar.
const List<String> kQuickDistricts = [
  'Nukus shahri',
  "Qo'ng'irot tumani",
  "Xo'jayli tumani",
  "To'rtko'l tumani",
  'Beruniy tumani',
  'Chimboy tumani',
];

String shortDistrict(String d) => d.replaceAll(' tumani', '').replaceAll(' shahri', '');
