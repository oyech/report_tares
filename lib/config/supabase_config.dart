class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://hgdaqniceqhmijjyyeij.supabase.co',
  );

  static const anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhnZGFxbmljZXFobWlqanl5ZWlqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODcyODgwMzMsImV4cCI6MjEwMjg2NDAzM30.v39UoUgDhLMRbRHaK9sSGYiRzpSljwSpksjj9vdowh8',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
