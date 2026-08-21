import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:report_tares/screens/home_page.dart';
import 'package:report_tares/services/supabase_service.dart';
import 'package:report_tares/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeDateFormatting('id_ID', null);
  } catch (_) {
    // Fallback gracefully if already initialized or default locale used
  }

  try {
    await SupabaseService.initialize();
  } catch (_) {
    // App falls back to local storage when Supabase is unavailable
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily Report',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}
