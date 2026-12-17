class AppConfig {
  // The Supabase project URL and publishable key are safe for client apps.
  // They are public identifiers; database access is protected by Auth and RLS.
  // Build-time defines can override these defaults for other environments.
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://bjpzbgteeatwjtzugavv.supabase.co',
  );

  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_ylpQmFEq4jj5nP8LFKp2JA_x8sz6Vjs',
  );
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static String get supabaseKey => supabasePublishableKey.isNotEmpty
      ? supabasePublishableKey
      : supabaseAnonKey;

  static bool get supabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
}
