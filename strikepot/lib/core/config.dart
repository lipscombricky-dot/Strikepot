class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  // Publishable keys are intended for client applications. The anon name is
  // retained as a fallback for existing build commands.
  static const supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static String get supabaseKey => supabasePublishableKey.isNotEmpty
      ? supabasePublishableKey
      : supabaseAnonKey;

  static bool get supabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
}
