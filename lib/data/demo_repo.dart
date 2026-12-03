import 'dart:async';

import 'models.dart';
import 'repo.dart';

/// Server ulanmaganda ishlaydigan namuna ma'lumotlar (faqat xotirada).
class DemoRepo implements Repo {
  DemoRepo() {
    final now = DateTime.now();
    _listings.addAll([
      Listing(
        id: 'd1', ownerId: 'u2', ownerName: 'Azamat S.', kind: 'sale', rooms: 4, price: 450000000,
        phone: '+998 90 000 00 00', district: 'Nukus shahri', mpy: 'Namuna MPY', street: 'Namuna ko\'chasi',
        houseNo: '24', lat: 42.4600, lng: 59.6100,
        description: 'Namuna e\'lon. Haqiqiy e\'lonlar server ulangandan keyin chiqadi.',
        images: const [], status: 'active', tariffMonths: 1,
        expiresAt: now.add(const Duration(days: 20)), createdAt: now.subtract(const Duration(hours: 2)),
        likes: 24, comments: 2,
      ),
      Listing(
        id: 'd2', ownerId: 'u3', ownerName: 'Gulnara B.', kind: 'rent', rooms: 2, price: 2500000,
        phone: '+998 90 000 00 01', district: 'Qo\'ng\'irot tumani', mpy: 'Namuna APY', street: 'Namuna ko\'chasi',
        houseNo: '', description: 'Namuna ijara e\'loni.', images: const [], status: 'active', tariffMonths: 1,
        expiresAt: now.add(const Duration(days: 9)), createdAt: now.subtract(const Duration(days: 1)),
        likes: 9, comments: 0,
      ),
    ]);
    _comments['d1'] = [
      Comment(id: 'c1', userName: 'Bekzod', text: 'Narxi kelishiladimi?', createdAt: now),
      Comment(id: 'c2', userName: 'Dilnoza', text: 'Maktab yaqinmi?', createdAt: now),
    ];
  }

  final List<Listing> _listings = [];
  final Map<String, List<Comment>> _comments = {};
  final Map<String, List<Message>> _msgs = {};
  final Map<String, StreamController<List<Message>>> _ctrls = {};
  final List<Conversation> _convs = [];
  AppUser? _user;

  @override
  bool get isDemo => true;
  @override
  String? get myId => _user?.id;

  @override
  Future<AppUser?> currentUser() async => _user;

  @override
  Future<AppUser> signInWithGoogle() async {
    _user = const AppUser(id: 'me', name: 'Demo Foydalanuvchi');
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  Future<void> updateName(String name) async {
    _user = _user?.copyWith(name: name);
  }

  @override
  Future<AppSettings> settings() async => AppSettings.defaults();

  @override
  Future<List<Listing>> feed(SearchFilter f) async {
    var l = _listings.where((e) => e.status == 'active').toList();
    if (f.kind != null) l = l.where((e) => e.kind == f.kind).toList();
    if (f.district != null) l = l.where((e) => e.district == f.district).toList();
    if (f.rooms.isNotEmpty) l = l.where((e) => f.rooms.contains(e.rooms > 5 ? 5 : e.rooms)).toList();
    if (f.minPrice != null) l = l.where((e) => e.price >= f.minPrice!).toList();
    if (f.maxPrice != null) l = l.where((e) => e.price <= f.maxPrice!).toList();
    final q = f.query.trim().toLowerCase();
    if (q.isNotEmpty) l = l.where((e) => e.address.toLowerCase().contains(q)).toList();
    l.sort((a, b) => (b.likes + b.comments).compareTo(a.likes + a.comments));
    return l;
  }

  @override
  Future<List<Listing>> saved() async => _listings.where((e) => e.savedByMe).toList();

  @override
  Future<List<Listing>> myListings() async => _listings.where((e) => e.ownerId == myId).toList();

  @override
  Future<Listing?> listing(String id) async {
    for (final l in _listings) {
      if (l.id == id) return l;
    }
    return null;
  }

  @override
  Future<void> setLike(String id, bool v) async {
    final l = await listing(id);
    if (l == null || l.likedByMe == v) return;
    l.likedByMe = v;
    l.likes += v ? 1 : -1;
  }

  @override
  Future<void> setSaved(String id, bool v) async {
    final l = await listing(id);
    if (l != null) l.savedByMe = v;
  }

  @override
  Future<List<Comment>> comments(String id) async => List.of(_comments[id] ?? const []);

  @override
  Future<void> addComment(String id, String text) async {
    (_comments[id] ??= []).add(Comment(id: '${DateTime.now().microsecondsSinceEpoch}', userName: _user?.name ?? '', text: text, createdAt: DateTime.now()));
    final l = await listing(id);
    if (l != null) l.comments++;
  }

  @override
  Future<void> createListing(ListingDraft d, int months, String? code) async {
    _listings.add(Listing(
      id: 'n${DateTime.now().microsecondsSinceEpoch}', ownerId: myId ?? 'me', ownerName: _user?.name ?? '',
      kind: d.kind, rooms: d.rooms, price: d.price, phone: d.phone, district: d.district, mpy: d.mpy,
      street: d.street, houseNo: d.houseNo, lat: d.lat, lng: d.lng, description: d.description,
      images: const [], status: 'pending', tariffMonths: months, createdAt: DateTime.now(),
    ));
  }

  @override
  Future<void> updateListing(String id, {required int price, required String phone, required String description}) async {}

  @override
  Future<void> deleteListing(String id) async => _listings.removeWhere((e) => e.id == id);

  @override
  Future<void> extendListing(String id, String? code) async {}

  @override
  Future<void> report(String id, String reason) async {}

  @override
  Future<List<Conversation>> conversations() async => List.of(_convs);

  @override
  Future<String> openConversation(Listing l) async {
    for (final c in _convs) {
      if (c.otherId == l.ownerId) return c.id;
    }
    final c = Conversation(
      id: 'cv${_convs.length + 1}', otherId: l.ownerId, otherName: l.ownerName,
      listingTitle: '${l.rooms} · ${l.district}', lastMessage: '', lastAt: DateTime.now(),
    );
    _convs.add(c);
    return c.id;
  }

  StreamController<List<Message>> _ctrl(String id) =>
      _ctrls[id] ??= StreamController<List<Message>>.broadcast();

  @override
  Stream<List<Message>> messages(String id) async* {
    yield List.of(_msgs[id] ?? const []);
    yield* _ctrl(id).stream;
  }

  @override
  Future<void> sendMessage(String id, String text) async {
    (_msgs[id] ??= []).add(Message(id: '${DateTime.now().microsecondsSinceEpoch}', senderId: myId ?? 'me', text: text, createdAt: DateTime.now()));
    _ctrl(id).add(List.of(_msgs[id]!));
  }

  @override
  Future<void> deleteConversation(String id, {required bool forBoth}) async {
    _convs.removeWhere((c) => c.id == id);
    _msgs.remove(id);
  }

  @override
  Future<void> blockUser(String userId) async {}
}
