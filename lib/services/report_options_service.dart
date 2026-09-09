import 'package:shared_preferences/shared_preferences.dart';

enum ReportOptionType { title, pic }

/// Reusable choices, persisted independently of report creation/cancellation.
class ReportOptionsService {
  static const titles = [
    'Tower A',
    'Tower B',
    'Tower C',
    'Tower D',
    'Tower E',
    'Tower F',
    'Club House',
    'Elektronik (NOC)',
    'Public Area',
    'Public Area Civil',
    'Public Area MEP',
    'Shift Pagi',
    'Shift Siang',
    'Shift Malam',
  ];
  static const pics = [
    'Abdul Ibrahim',
    'Adi Satya',
    'Agus Arifin',
    'Eko Faisal',
    'Gunawan',
    'Hendi Suhendi',
    'Kuswanto',
    'Ridwan Maulana',
    'Ris Amilin',
    'Risnandar',
    'Subaidi',
    'Subkhi',
    'Suwarno',
    'Tarmidi',
  ];

  static String _key(ReportOptionType type) => 'report_options_${type.name}';

  static Future<List<String>> load(ReportOptionType type) async {
    final prefs = await SharedPreferences.getInstance();
    final values = <String>[];
    for (final value in [
      ...(type == ReportOptionType.title ? titles : pics),
      ...?prefs.getStringList(_key(type)),
    ]) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty &&
          !values.any((v) => v.toLowerCase() == trimmed.toLowerCase())) {
        values.add(trimmed);
      }
    }
    return values;
  }

  static Future<String> add(ReportOptionType type, String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) throw ArgumentError('Pilihan tidak boleh kosong');
    final values = await load(type);
    for (final existing in values) {
      if (existing.toLowerCase() == trimmed.toLowerCase()) return existing;
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList(_key(type), [...values, trimmed])) {
      throw StateError('Pilihan gagal disimpan');
    }
    return trimmed;
  }
}
