import 'dart:io';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  // Initialize SharedPreferences
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  // User info from the logs
  final userId = '901ae0d5-20d4-4004-ad89-8a8436fb5ecd';
  final areaKerja = 'Elektronik (NOC)';
  final storageScope = '${userId}_$areaKerja';
  final dailyReportsKey = 'daily_reports_$storageScope';

  // Load existing reports
  final String? existingJson = prefs.getString(dailyReportsKey);
  List<dynamic> reports = existingJson != null ? jsonDecode(existingJson) : [];

  // Create date for September 8, 2026
  final targetDate = DateTime(2026, 9, 8); // September 8, 2026
  
  // Check if report already exists for this date and area
  final existingIndex = reports.indexWhere((r) => 
    r['title'] == areaKerja && 
    DateTime.parse(r['createdDate']).year == targetDate.year &&
    DateTime.parse(r['createdDate']).month == targetDate.month &&
    DateTime.parse(r['createdDate']).day == targetDate.day
  );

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

  if (existingIndex != -1) {
    // Update existing report
    print('Found existing report for $areaKerja on September 8, 2026');
    final existingReport = reports[existingIndex];
    final List<dynamic> existingItems = existingReport['reportItems'] ?? [];
    existingItems.add(reportItem);
    existingReport['reportItems'] = existingItems;
    existingReport['pic'] = 'Tubagus Erwan | Risnandar';
    reports[existingIndex] = existingReport;
    print('Updated existing report with PDF');
  } else {
    // Create new report
    print('Creating new report for $areaKerja on September 8, 2026');
    final newReport = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'title': areaKerja,
      'createdDate': targetDate.toUtc().toIso8601String(),
      'pic': 'Tubagus Erwan | Risnandar',
      'isSynced': false,
      'reportItems': [reportItem],
      'ownerId': userId,
    };
    reports.add(newReport);
    print('Created new report with PDF');
  }

  // Save back to storage
  final String updatedJson = jsonEncode(reports);
  await prefs.setString(dailyReportsKey, updatedJson);
  print('Report saved successfully');
  print('Total reports: ${reports.length}');
}