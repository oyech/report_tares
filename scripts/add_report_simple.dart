import 'dart:io';
import 'dart:convert';

void main() {
  // User info from the logs
  final userId = '901ae0d5-20d4-4004-ad89-8a8436fb5ecd';
  final areaKerja = 'Elektronik (NOC)';
  final storageScope = '${userId}_$areaKerja';
  final dailyReportsKey = 'daily_reports_$storageScope';

  // Path to SharedPreferences plist file on macOS
  final prefsPath = '${Platform.environment['HOME']}/Library/Preferences/host.exp.Exponent.Exponent.plist';
  
  // Create date for September 8, 2026 (noon to avoid timezone issues)
  final targetDate = DateTime.utc(2026, 9, 8, 12, 0, 0); // September 8, 2026 UTC
  
  // PDF path
  final pdfPath = '/Users/soleh/Downloads/Elektronik__NOC_.pdf';
  
  // Create report item with PDF
  final reportItem = {
    'id': DateTime.now().millisecondsSinceEpoch.toString(),
    'date': targetDate.toUtc().toIso8601String(),
    'location': 'Elektronik (NOC)',
    'job': 'Laporan Elektronik NOC',
    'description': 'Laporan harian Elektronik NOC tanggal 8 September 2026',
    'imagePaths': [pdfPath],
    'status': 'ProgressStatus.done',
    'notes': null,
    'assignedTo': 'Tubagus Erwan | Risnandar',
    'completedDate': null,
    'category': null,
    'estimatedHours': null,
    'actualHours': null,
    'priority': null,
    'supervisor': null,
    'weatherCondition': null,
    'equipmentUsed': null,
    'materialsUsed': null,
    'issuesEncountered': null,
    'resolution': null,
    'nextSteps': null,
  };

  // Create new report
  final newReport = {
    'id': DateTime.now().millisecondsSinceEpoch.toString(),
    'title': areaKerja,
    'createdDate': targetDate.toUtc().toIso8601String(),
    'pic': 'Tubagus Erwan | Risnandar',
    'isSynced': false,
    'reportItems': [reportItem],
    'ownerId': userId,
  };

  // Output the JSON for manual inspection
  print('Generated Report JSON:');
  print(jsonEncode(newReport));
  print('\nCopy this JSON and add it to your app data manually, or use the Flutter app to create the report.');
}