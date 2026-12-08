/// Supabase connection settings for the MKC Admission Management System.
/// Can be overridden at build/run time via `--dart-define`.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://yrdrnjoultiribfioool.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_I3VJfYzW5bQU_BeXptLQdg_fQXeNP_2',
  );
}
