import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import 'models.dart';
import 'repo.dart';

class SupaRepo implements Repo {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  bool get isDemo => false;

  @override
  String? get myId => _db.auth.currentUser?.id;

  String _requireMe() {
    final id = myId;
    if (id == null) throw RepoException('login_required');
    return id;
  }

  // ---------- Kirish ----------

  Future<AppUser?> _profile(String id) async {
    final row = await _db.from('profiles').select('id, full_name, avatar_url').eq('id', id).maybeSingle();
    if (row == null) return AppUser(id: id, name: '');
    return AppUser(id: id, name: row['full_name'] as String? ?? '', avatarUrl: row['avatar_url'] as String?);
  }

  @override
  Future<AppUser?> currentUser() async {
    final u = _db.auth.currentUser;
    if (u == null) return null;
    return _profile(u.id);
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    final google = GoogleSignIn(
      serverClientId: AppConfig.googleWebClientId.isEmpty ? null : AppConfig.googleWebClientId,
      scopes: const ['email', 'profile'],
    );
    final account = await google.signIn();
    if (account == null) throw RepoException('cancelled');
    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null) throw RepoException('no_id_token');
    final res = await _db.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: auth.accessToken,
    );
    final user = res.user;
    if (user == null) throw RepoException('login_failed');
    return (await _profile(user.id))!;
  }

  @override
  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _db.auth.signOut();
  }

  @override
  Future<void> updateName(String name) async {
    await _db.from('profiles').update({'full_name': name}).eq('id', _requireMe());
  }

  // ---------- Sozlamalar ----------

  @override
  Future<AppSettings> settings() async {
    final rows = await _db.from('app_settings').select('key, value');
    final d = AppSettings.defaults();
    var free = d.freeMode;
    var prices = d.prices;
    var ext = d.extendPrice;
    for (final r in rows) {
      final v = r['value'];
      switch (r['key']) {
        case 'free_mode':
          free = v == true;
          break;
        case 'prices':
          if (v is Map) {
            prices = v.map<String, Map<int, int>>((k, m) => MapEntry(
                  k.toString(),
                  (m as Map).map<int, int>((mk, mv) => MapEntry(int.parse(mk.toString()), (mv as num).toInt())),
                ));
          }
          break;
        case 'extend_price':
          if (v is Map) ext = v.map<String, int>((k, p) => MapEntry(k.toString(), (p as num).toInt()));
          break;
      }
    }
    return AppSettings(freeMode: free, prices: prices, extendPrice: ext);
  }

  // ---------- E'lonlar ----------

  static const _cols = '*, profiles(full_name)';

  Future<(Set<String>, Set<String>)> _mine() async {
    final me = myId;
    if (me == null) return (<String>{}, <String>{});
    final likes = await _db.from('likes').select('listing_id').eq('user_id', me);
    final saves = await _db.from('saves').select('listing_id').eq('user_id', me);
    return (
      likes.map((e) => e['listing_id'] as String).toSet(),
      saves.map((e) => e['listing_id'] as String).toSet(),
    );
  }

  List<Listing> _map(List<Map<String, dynamic>> rows, (Set<String>, Set<String>) mine) =>
      rows.map((r) => Listing.fromMap(r, myId: myId, liked: mine.$1, saved: mine.$2)).toList();

  @override
  Future<List<Listing>> feed(SearchFilter f) async {
    var q = _db
        .from('listings')
        .select(_cols)
        .eq('status', 'active')
        .gt('expires_at', DateTime.now().toUtc().toIso8601String());
    if (f.kind != null) q = q.eq('kind', f.kind!);
    if (f.district != null) q = q.eq('district', f.district!);
    if (f.minPrice != null) q = q.gte('price', f.minPrice!);
    if (f.maxPrice != null) q = q.lte('price', f.maxPrice!);
    final text = f.query.replaceAll(RegExp(r'[,()%*]'), ' ').trim();
    if (text.isNotEmpty) {
      q = q.or('district.ilike.%$text%,mpy.ilike.%$text%,street.ilike.%$text%');
    }
    final rows = await q.order('score', ascending: false).order('created_at', ascending: false).limit(200);
    var list = _map(rows, await _mine());
    if (f.rooms.isNotEmpty) {
      list = list.where((e) => f.rooms.contains(e.rooms >= 5 ? 5 : e.rooms)).toList();
    }
    return list;
  }

  @override
  Future<List<Listing>> saved() async {
    final me = myId;
    if (me == null) return [];
    final mine = await _mine();
    if (mine.$2.isEmpty) return [];
    final rows = await _db.from('listings').select(_cols).inFilter('id', mine.$2.toList()).eq('status', 'active');
    return _map(rows, mine);
  }

  @override
  Future<List<Listing>> myListings() async {
    final me = myId;
    if (me == null) return [];
    final rows = await _db
        .from('listings')
        .select(_cols)
        .eq('owner_id', me)
        .neq('status', 'deleted')
        .order('created_at', ascending: false);
    return _map(rows, await _mine());
  }

  @override
  Future<Listing?> listing(String id) async {
    final row = await _db.from('listings').select(_cols).eq('id', id).maybeSingle();
    if (row == null) return null;
    final mine = await _mine();
    return Listing.fromMap(row, myId: myId, liked: mine.$1, saved: mine.$2);
  }

  @override
  Future<void> setLike(String id, bool v) async {
    final me = _requireMe();
    if (v) {
      await _db.from('likes').upsert({'listing_id': id, 'user_id': me}, ignoreDuplicates: true);
    } else {
      await _db.from('likes').delete().eq('listing_id', id).eq('user_id', me);
    }
  }

  @override
  Future<void> setSaved(String id, bool v) async {
    final me = _requireMe();
    if (v) {
      await _db.from('saves').upsert({'listing_id': id, 'user_id': me}, ignoreDuplicates: true);
    } else {
      await _db.from('saves').delete().eq('listing_id', id).eq('user_id', me);
    }
  }

  @override
  Future<List<Comment>> comments(String id) async {
    final rows = await _db
        .from('comments')
        .select('id, text, created_at, profiles(full_name)')
        .eq('listing_id', id)
        .order('created_at', ascending: true)
        .limit(300);
    return rows.map((r) {
      final p = r['profiles'];
      return Comment(
        id: r['id'] as String,
        userName: p is Map ? (p['full_name'] as String? ?? '') : '',
        text: r['text'] as String? ?? '',
        createdAt: DateTime.tryParse(r['created_at'] as String? ?? '') ?? DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> addComment(String id, String text) async {
    await _db.from('comments').insert({'listing_id': id, 'user_id': _requireMe(), 'text': text});
  }

  @override
  Future<void> createListing(ListingDraft d, int months, String? code) async {
    final me = _requireMe();
    final urls = <String>[];
    final stamp = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < d.imagePaths.length; i++) {
      final bytes = await File(d.imagePaths[i]).readAsBytes();
      final path = '$me/${stamp}_$i.jpg';
      await _db.storage.from('listings').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
          );
      urls.add(_db.storage.from('listings').getPublicUrl(path));
    }
    try {
      await _db.rpc('create_listing', params: {
        'p_data': d.toMap(urls),
        'p_months': months,
        'p_code': code,
      });
    } on PostgrestException catch (e) {
      if (e.message.contains('code_invalid')) throw RepoException('code_invalid');
      rethrow;
    }
  }

  @override
  Future<void> updateListing(String id, {required int price, required String phone, required String description}) async {
    await _db.from('listings').update({'price': price, 'phone': phone, 'description': description}).eq('id', id);
  }

  @override
  Future<void> deleteListing(String id) async {
    await _db.from('listings').update({'status': 'deleted'}).eq('id', id);
  }

  @override
  Future<void> extendListing(String id, String? code) async {
    try {
      await _db.rpc('extend_listing', params: {'p_listing': id, 'p_code': code});
    } on PostgrestException catch (e) {
      if (e.message.contains('code_invalid')) throw RepoException('code_invalid');
      rethrow;
    }
  }

  @override
  Future<void> report(String id, String reason) async {
    await _db.from('reports').insert({'listing_id': id, 'reporter_id': _requireMe(), 'reason': reason});
  }

  // ---------- Chat ----------

  @override
  Future<List<Conversation>> conversations() async {
    final me = _requireMe();
    final rows = await _db
        .from('conversations')
        .select('*, buyer:profiles!conversations_buyer_id_fkey(full_name), '
            'seller:profiles!conversations_seller_id_fkey(full_name), listings(rooms, district)')
        .or('buyer_id.eq.$me,seller_id.eq.$me')
        .order('last_at', ascending: false);
    final out = <Conversation>[];
    for (final r in rows) {
      final iAmBuyer = r['buyer_id'] == me;
      final cleared = r[iAmBuyer ? 'buyer_cleared_at' : 'seller_cleared_at'] as String?;
      final lastAt = DateTime.tryParse(r['last_at'] as String? ?? '') ?? DateTime.now();
      if (cleared != null) {
        final c = DateTime.tryParse(cleared);
        if (c != null && !lastAt.isAfter(c)) continue;
      }
      if ((r['last_message'] as String? ?? '').isEmpty) continue;
      final other = r[iAmBuyer ? 'seller' : 'buyer'];
      final l = r['listings'];
      out.add(Conversation(
        id: r['id'] as String,
        otherId: r[iAmBuyer ? 'seller_id' : 'buyer_id'] as String,
        otherName: other is Map ? (other['full_name'] as String? ?? '') : '',
        listingTitle: l is Map ? '${l['rooms']} · ${l['district']}' : '',
        lastMessage: r['last_message'] as String? ?? '',
        lastAt: lastAt,
      ));
    }
    return out;
  }

  @override
  Future<String> openConversation(Listing listing) async {
    _requireMe();
    final id = await _db.rpc('open_conversation', params: {'p_listing': listing.id});
    return id as String;
  }

  @override
  Stream<List<Message>> messages(String conversationId) async* {
    final me = _requireMe();
    final conv = await _db.from('conversations').select().eq('id', conversationId).maybeSingle();
    DateTime? cleared;
    if (conv != null) {
      final key = conv['buyer_id'] == me ? 'buyer_cleared_at' : 'seller_cleared_at';
      final c = conv[key] as String?;
      if (c != null) cleared = DateTime.tryParse(c);
    }
    yield* _db
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map((rows) => rows
            .map((r) => Message(
                  id: r['id'] as String,
                  senderId: r['sender_id'] as String,
                  text: r['text'] as String? ?? '',
                  createdAt: DateTime.tryParse(r['created_at'] as String? ?? '') ?? DateTime.now(),
                ))
            .where((m) => cleared == null || m.createdAt.isAfter(cleared))
            .toList());
  }

  @override
  Future<void> sendMessage(String conversationId, String text) async {
    await _db.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': _requireMe(),
      'text': text,
    });
  }

  @override
  Future<void> deleteConversation(String conversationId, {required bool forBoth}) async {
    await _db.rpc('delete_conversation', params: {'p_conv': conversationId, 'p_both': forBoth});
  }

  @override
  Future<void> blockUser(String userId) async {
    await _db.from('blocks').upsert({'blocker_id': _requireMe(), 'blocked_id': userId}, ignoreDuplicates: true);
  }
}
