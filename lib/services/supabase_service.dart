import 'package:logging/logging.dart';
import 'package:report_tares/config/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static bool _initialized = false;
  static final _logger = Logger('SupabaseService');

  static bool get isConfigured => SupabaseConfig.isConfigured;

  static bool get isInitialized => _initialized;

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    _logger.info('Initializing Supabase...');
    _logger.info('Supabase URL: ${SupabaseConfig.url}');
    _logger.info('Supabase configured: ${SupabaseConfig.isConfigured}');
    
    if (!isConfigured) {
      _logger.warning('Supabase is not configured, skipping initialization');
      return;
    }

    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );
      _initialized = true;
      _logger.info('Supabase initialized successfully');
    } catch (e) {
      _logger.severe('Failed to initialize Supabase: $e');
      _initialized = false;
    }
  }
}
