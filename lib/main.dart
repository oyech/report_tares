import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logging/logging.dart';
import 'package:report_tares/screens/auth_gate.dart';
import 'package:report_tares/services/supabase_service.dart';
import 'package:report_tares/services/sync_service.dart';
import 'package:report_tares/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize logging
  Logger.root.level = Level.ALL;
  Logger.root.onRecord.listen((record) {
    if (kDebugMode) {
      print(
          '${record.level.name}: ${record.time}: ${record.loggerName}: ${record.message}');
      if (record.error != null) {
        print('Error: ${record.error}');
      }
      if (record.stackTrace != null) {
        print('Stack trace: ${record.stackTrace}');
      }
    }
  });

  final logger = Logger('Main');

  logger.info('Starting app...');
  logger.info('Platform: ${kDebugMode ? "Debug" : "Release"}');

  try {
    await initializeDateFormatting('id_ID', null);
    logger.info('Date formatting initialized');
  } catch (e) {
    logger.warning('Date formatting initialization failed: $e');
  }

  try {
    await SupabaseService.initialize();
    logger.info('Supabase initialized successfully');
  } catch (e) {
    logger.warning('Supabase initialization failed: $e');
    logger.info('App will use local storage as fallback');
  }

  try {
    // Initialize SyncService to listen for connectivity changes
    SyncService.initialize();
    logger.info('SyncService initialized');
  } catch (e) {
    logger.warning('SyncService initialization failed: $e');
  }

  logger.info('Starting Flutter app...');
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static const _themePreferenceKey = 'theme_mode';
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_themePreferenceKey);
    if (!mounted || savedTheme == null) return;
    setState(() {
      _themeMode = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    });
  }

  Future<void> _toggleTheme() async {
    final systemIsDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    final isDark = _themeMode == ThemeMode.dark ||
        (_themeMode == ThemeMode.system && systemIsDark);
    final nextMode = isDark ? ThemeMode.light : ThemeMode.dark;
    setState(() => _themeMode = nextMode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _themePreferenceKey, nextMode == ThemeMode.dark ? 'dark' : 'light');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Report & TengGo',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: _themeMode,
      home: AuthGate(onToggleTheme: _toggleTheme),
    );
  }
}
