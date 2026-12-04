/// Configuration constants for Supabase Auth, PostgreSQL DB, and Storage.
///
/// Note: In production, [supabaseUrl] and [supabaseAnonKey] should be loaded
/// via environment variables or compile-time definitions (--dart-define).
class SupabaseConfig {
  SupabaseConfig._();

  /// Default public Supabase project URL (demo / placeholder).
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://demo-medinotes.supabase.co',
  );

  /// Default public Supabase anon (publishable) key.
  ///
  /// CRITICAL SECURITY RULE: NEVER hardcode or place the Supabase service-role key
  /// in client code. Only the public anon key combined with user JWTs and
  /// PostgreSQL Row-Level Security (RLS) policies should be used.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRlbW8iLCJyb2xlIjoiYW5vbiIsImlhdCI6MTYwMDAwMDAwMCwiZXhwIjoyMDAwMDAwMDAwfQ.demo_anon_key_signature',
  );

  /// Secure storage keys for token and session persistence.
  static const String keyUserRole = 'medinotes_user_role';
  static const String keyAuthToken = 'medinotes_auth_token';
  static const String keyUserEmail = 'medinotes_user_email';

  /// Storage Bucket Names
  static const String bucketMedicalDocuments = 'medical-documents';
}
