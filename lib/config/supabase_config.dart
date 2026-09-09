class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://dwjlkmvcttfokbfjjnfw.supabase.co',
  );

  static const anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImR3amxrbXZjdHRmb2tiZmpqbmZ3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODg1MDI0OTIsImV4cCI6MjEwNDA3ODQ5Mn0.0ESQG7X4TWoGDJLwSdI3Ucv3uC4OP86NSFfXWxGA45w',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
