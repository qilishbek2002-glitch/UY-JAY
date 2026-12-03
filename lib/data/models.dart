class AppUser {
  final String id;
  final String name;
  final String? avatarUrl;
  const AppUser({required this.id, required this.name, this.avatarUrl});

  AppUser copyWith({String? name}) =>
      AppUser(id: id, name: name ?? this.name, avatarUrl: avatarUrl);

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}

class Listing {
  final String id;
  final String ownerId;
  final String ownerName;
  final String kind; // 'sale' | 'rent'
  final int rooms;
  final int price;
  final String phone;
  final String district;
  final String mpy;
  final String street;
  final String houseNo;
  final double? lat;
  final double? lng;
  final String description;
  final List<String> images;
  final String status; // pending | active | rejected | expired
  final int tariffMonths;
  final DateTime? expiresAt;
  final DateTime createdAt;
  int likes;
  int comments;
  bool likedByMe;
  bool savedByMe;

  Listing({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.kind,
    required this.rooms,
    required this.price,
    required this.phone,
    required this.district,
    required this.mpy,
    required this.street,
    required this.houseNo,
    this.lat,
    this.lng,
    required this.description,
    required this.images,
    required this.status,
    required this.tariffMonths,
    this.expiresAt,
    required this.createdAt,
    this.likes = 0,
    this.comments = 0,
    this.likedByMe = false,
    this.savedByMe = false,
  });

  String get address {
    final parts = <String>[district, mpy, street];
    if (houseNo.isNotEmpty) parts.add(houseNo);
    return parts.where((e) => e.trim().isNotEmpty).join(', ');
  }

  int get daysLeft {
    if (expiresAt == null) return 0;
    final d = expiresAt!.difference(DateTime.now()).inHours / 24;
    return d < 0 ? 0 : d.ceil();
  }

  factory Listing.fromMap(Map<String, dynamic> m, {String? myId, Set<String>? liked, Set<String>? saved}) {
    final id = m['id'] as String;
    final owner = m['profiles'];
    return Listing(
      id: id,
      ownerId: m['owner_id'] as String,
      ownerName: owner is Map ? (owner['full_name'] as String? ?? '') : '',
      kind: m['kind'] as String? ?? 'sale',
      rooms: (m['rooms'] as num?)?.toInt() ?? 1,
      price: (m['price'] as num?)?.toInt() ?? 0,
      phone: m['phone'] as String? ?? '',
      district: m['district'] as String? ?? '',
      mpy: m['mpy'] as String? ?? '',
      street: m['street'] as String? ?? '',
      houseNo: m['house_no'] as String? ?? '',
      lat: (m['lat'] as num?)?.toDouble(),
      lng: (m['lng'] as num?)?.toDouble(),
      description: m['description'] as String? ?? '',
      images: ((m['images'] as List?) ?? const []).map((e) => e.toString()).toList(),
      status: m['status'] as String? ?? 'pending',
      tariffMonths: (m['tariff_months'] as num?)?.toInt() ?? 1,
      expiresAt: m['expires_at'] == null ? null : DateTime.tryParse(m['expires_at'] as String),
      createdAt: DateTime.tryParse(m['created_at'] as String? ?? '') ?? DateTime.now(),
      likes: (m['likes_count'] as num?)?.toInt() ?? 0,
      comments: (m['comments_count'] as num?)?.toInt() ?? 0,
      likedByMe: liked?.contains(id) ?? false,
      savedByMe: saved?.contains(id) ?? false,
    );
  }
}

class ListingDraft {
  String kind = 'sale';
  int rooms = 2;
  int price = 0;
  String phone = '';
  String district = '';
  String mpy = '';
  String street = '';
  String houseNo = '';
  double? lat;
  double? lng;
  String description = '';
  List<String> imagePaths = [];

  Map<String, dynamic> toMap(List<String> imageUrls) => {
        'kind': kind,
        'rooms': rooms,
        'price': price,
        'phone': phone,
        'district': district,
        'mpy': mpy,
        'street': street,
        'house_no': houseNo,
        'lat': lat,
        'lng': lng,
        'description': description,
        'images': imageUrls,
      };
}

class Comment {
  final String id;
  final String userName;
  final String text;
  final DateTime createdAt;
  const Comment({required this.id, required this.userName, required this.text, required this.createdAt});
}

class Conversation {
  final String id;
  final String otherId;
  final String otherName;
  final String listingTitle;
  final String lastMessage;
  final DateTime lastAt;
  const Conversation({
    required this.id,
    required this.otherId,
    required this.otherName,
    required this.listingTitle,
    required this.lastMessage,
    required this.lastAt,
  });
}

class Message {
  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;
  const Message({required this.id, required this.senderId, required this.text, required this.createdAt});
}

class SearchFilter {
  String? kind;
  String? district;
  Set<int> rooms = {};
  int? minPrice;
  int? maxPrice;
  String query = '';

  bool get isEmpty =>
      kind == null && district == null && rooms.isEmpty && minPrice == null && maxPrice == null && query.trim().isEmpty;
}

class AppSettings {
  final bool freeMode;
  final Map<String, Map<int, int>> prices; // kind -> months -> price
  final Map<String, int> extendPrice; // kind -> price for 1 month extension

  const AppSettings({required this.freeMode, required this.prices, required this.extendPrice});

  factory AppSettings.defaults() => const AppSettings(
        freeMode: true,
        prices: {
          'sale': {1: 300000, 2: 500000, 3: 700000},
          'rent': {1: 59000, 2: 99000, 3: 139000},
        },
        extendPrice: {'sale': 200000, 'rent': 59000},
      );
}
