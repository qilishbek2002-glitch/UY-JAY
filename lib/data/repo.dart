import 'models.dart';

/// Ilova ma'lumotlar bilan faqat shu interfeys orqali ishlaydi.
/// SupaRepo — haqiqiy server, DemoRepo — server ulanmaganda namuna ma'lumotlar.
abstract class Repo {
  bool get isDemo;

  Future<AppUser?> currentUser();
  Future<AppUser> signInWithGoogle();
  Future<void> signOut();
  Future<void> updateName(String name);

  Future<AppSettings> settings();

  Future<List<Listing>> feed(SearchFilter filter);
  Future<List<Listing>> saved();
  Future<List<Listing>> myListings();
  Future<Listing?> listing(String id);

  Future<void> setLike(String listingId, bool value);
  Future<void> setSaved(String listingId, bool value);

  Future<List<Comment>> comments(String listingId);
  Future<void> addComment(String listingId, String text);

  /// Rasmlarni yuklaydi va e'lonni "tekshiruvda" holatida yaratadi.
  /// [code] — to'lov kodi (bepul rejimda null).
  Future<void> createListing(ListingDraft draft, int months, String? code);
  Future<void> updateListing(String id, {required int price, required String phone, required String description});
  Future<void> deleteListing(String id);
  Future<void> extendListing(String id, String? code);

  Future<void> report(String listingId, String reason);

  Future<List<Conversation>> conversations();
  Future<String> openConversation(Listing listing);
  Stream<List<Message>> messages(String conversationId);
  Future<void> sendMessage(String conversationId, String text);
  Future<void> deleteConversation(String conversationId, {required bool forBoth});
  Future<void> blockUser(String userId);

  String? get myId;
}

class RepoException implements Exception {
  final String code;
  RepoException(this.code);
  @override
  String toString() => code;
}
