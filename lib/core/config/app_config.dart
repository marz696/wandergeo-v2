
class AppConfig {
  AppConfig._();


  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://udsfmshektndrepbhthn.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_moAAVGPh3cBCD5LQBGimgA_qWtxATP5',
  );

  static const bool useMock = bool.fromEnvironment('USE_MOCK');

  static const bool isConfigured =
      supabaseUrl != '' && supabaseAnonKey != '';
}