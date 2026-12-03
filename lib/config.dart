/// Server sozlamalari GitHub Actions orqali (--dart-define) beriladi.
/// Bo'sh bo'lsa, ilova "Demo rejim"da ishlaydi (namuna ma'lumotlar bilan).
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const telegramBot = String.fromEnvironment('TELEGRAM_BOT', defaultValue: '');

  static bool get hasServer => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
