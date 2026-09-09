import 'package:report_tares/models/app_user.dart';
import 'package:report_tares/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  static const workAreas = <String>[
    'Tower A',
    'Tower B',
    'Tower C',
    'Tower D',
    'Tower E',
    'Tower F',
    'Elektronik (NOC)',
    'Public Area Sipil',
    'Public Area MEP-HVAC',
    'Shift',
  ];
  static const allArea = 'All Area';
  static const supervisorArea = 'Supervisor';

  static List<String> reportAreasFor(AppUser? profile) => [
        ...workAreas,
        if (profile?.canViewAllReports == true) supervisorArea,
      ];

  static List<String> get selectableReportAreas =>
      reportAreasFor(currentProfile);

  static List<String> get selectableWorkAreas =>
      currentProfile?.canViewAllReports == true
          ? [...selectableReportAreas, allArea]
          : workAreas;

  static AppUser? _profile;

  static User? get currentAuthUser => SupabaseService.isInitialized
      ? SupabaseService.client.auth.currentUser
      : null;
  static AppUser? get currentProfile => _profile;
  static bool get isSignedIn => currentAuthUser != null;

  static String _emailForName(String name) {
    final normalized = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');
    if (normalized.length < 3) {
      throw const FormatException('Nama pengguna minimal 3 karakter.');
    }
    // Supabase validates email domains and rejects reserved suffixes such as
    // `.local`. This address is only an internal Auth identifier; users still
    // sign in with their username in the UI.
    return '$normalized@report-tares.app';
  }

  static Future<AppUser?> loadProfile() async {
    final user = currentAuthUser;
    if (user == null) {
      _profile = null;
      return null;
    }
    final row = await SupabaseService.client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .single();
    _profile = AppUser.fromJson(row);
    return _profile;
  }

  static Future<AppUser> signIn(String name, String password) async {
    await SupabaseService.client.auth.signInWithPassword(
      email: _emailForName(name),
      password: password,
    );
    final profile = await loadProfile();
    if (profile == null) throw StateError('Profil pengguna tidak ditemukan.');
    return profile;
  }

  static Future<AppUser> signUp({
    required String name,
    required String areaKerja,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanArea = areaKerja.trim();
    if (cleanArea.isEmpty) {
      throw const FormatException('Area kerja wajib diisi.');
    }
    final response = await SupabaseService.client.auth.signUp(
      email: _emailForName(cleanName),
      password: password,
      data: {'display_name': cleanName, 'area_kerja': cleanArea},
    );
    if (response.session == null) {
      throw StateError(
        'Akun dibuat, tetapi konfirmasi email aktif. Nonaktifkan Confirm email di Supabase Auth agar akun nama pengguna dapat langsung masuk.',
      );
    }
    final profile = await loadProfile();
    if (profile == null) throw StateError('Profil pengguna gagal dibuat.');
    return profile;
  }

  static Future<void> signOut() async {
    await SupabaseService.client.auth.signOut();
    _profile = null;
  }

  static Future<void> updatePassword(String newPassword) async {
    if (!isSignedIn) throw StateError('Sesi pengguna sudah berakhir.');
    if (newPassword.length < 6) {
      throw const FormatException('Password minimal 6 karakter.');
    }
    await SupabaseService.client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  static Future<AppUser> updateAreaKerja(String areaKerja) async {
    final user = currentAuthUser;
    if (user == null) throw StateError('Sesi pengguna sudah berakhir.');
    if (!selectableWorkAreas.contains(areaKerja)) {
      throw const FormatException('Area kerja tidak valid.');
    }
    final row = await SupabaseService.client
        .from('profiles')
        .update({'area_kerja': areaKerja})
        .eq('id', user.id)
        .select()
        .single();
    _profile = AppUser.fromJson(row);
    return _profile!;
  }

  static Future<List<String>> getAreaUserNames([String? reportArea]) async {
    final area = reportArea ?? currentProfile?.areaKerja;
    if (!isSignedIn || area == null) return const [];
    final rows = await SupabaseService.client
        .from('profiles')
        .select('display_name')
        .eq('area_kerja', area)
        .order('display_name');
    return (rows as List)
        .map((row) => row['display_name']?.toString().trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
  }
}
