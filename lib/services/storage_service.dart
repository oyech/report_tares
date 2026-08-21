import 'dart:convert';

import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/report_item.dart' as report_item;
import 'package:report_tares/services/supabase_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _dailyReportsKey = 'daily_reports';
  static const String _tableName = 'daily_reports';

  static bool get _usesSupabase =>
      SupabaseService.isConfigured && SupabaseService.isInitialized;

  static Future<List<DailyReportEntry>> getDailyReports() async {
    if (_usesSupabase) {
      return _getDailyReportsFromSupabase();
    }
    return _getDailyReportsFromLocal();
  }

  static Future<void> saveDailyReports(List<DailyReportEntry> reports) async {
    if (_usesSupabase) {
      await _saveDailyReportsToSupabase(reports);
      return;
    }
    await _saveDailyReportsToLocal(reports);
  }

  static Future<void> addDailyReport(DailyReportEntry report) async {
    if (_usesSupabase) {
      await _upsertReportToSupabase(report);
      return;
    }

    final reports = await _getDailyReportsFromLocal();
    reports.add(report);
    await _saveDailyReportsToLocal(reports);
  }

  static Future<void> updateDailyReport(DailyReportEntry updatedReport) async {
    if (_usesSupabase) {
      await _upsertReportToSupabase(updatedReport);
      return;
    }

    final reports = await _getDailyReportsFromLocal();
    final index = reports.indexWhere((r) => r.id == updatedReport.id);
    if (index != -1) {
      reports[index] = updatedReport;
      await _saveDailyReportsToLocal(reports);
    }
  }

  static Future<void> deleteDailyReport(String reportId) async {
    if (_usesSupabase) {
      await SupabaseService.client.from(_tableName).delete().eq('id', reportId);
      return;
    }

    final reports = await _getDailyReportsFromLocal();
    reports.removeWhere((r) => r.id == reportId);
    await _saveDailyReportsToLocal(reports);
  }

  static Future<List<DailyReportEntry>> _getDailyReportsFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final String? reportsJson = prefs.getString(_dailyReportsKey);

    if (reportsJson == null) return [];

    final List<dynamic> reportsList = jsonDecode(reportsJson);
    return reportsList.map((json) => DailyReportEntry.fromJson(json)).toList()
      ..sort((a, b) => b.createdDate.compareTo(a.createdDate));
  }

  static Future<void> _saveDailyReportsToLocal(
    List<DailyReportEntry> reports,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final String reportsJson = jsonEncode(
      reports.map((report) => report.toJson()).toList(),
    );
    await prefs.setString(_dailyReportsKey, reportsJson);
  }

  static Future<List<DailyReportEntry>> _getDailyReportsFromSupabase() async {
    final response = await SupabaseService.client
        .from(_tableName)
        .select()
        .order('created_date', ascending: false);

    return (response as List)
        .map((row) => _reportFromSupabaseRow(row as Map<String, dynamic>))
        .toList();
  }

  static Future<void> _saveDailyReportsToSupabase(
    List<DailyReportEntry> reports,
  ) async {
    if (reports.isEmpty) {
      await SupabaseService.client.from(_tableName).delete().neq('id', '');
      return;
    }

    final rows = reports.map(_reportToSupabaseRow).toList();
    await SupabaseService.client.from(_tableName).upsert(rows);
  }

  static Future<void> _upsertReportToSupabase(DailyReportEntry report) async {
    await SupabaseService.client
        .from(_tableName)
        .upsert(_reportToSupabaseRow(report));
  }

  static DailyReportEntry _reportFromSupabaseRow(Map<String, dynamic> row) {
    final rawItems = row['report_items'];
    final List<dynamic> itemsList =
        rawItems is List ? rawItems : (rawItems != null ? [rawItems] : []);

    return DailyReportEntry(
      id: row['id']?.toString() ?? '',
      title: row['title']?.toString() ?? '',
      createdDate: row['created_date'] != null
          ? DateTime.parse(row['created_date'].toString())
          : DateTime.now(),
      pic: row['pic']?.toString(),
      reportItems: itemsList
          .map((item) => report_item.ReportItem.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
    );
  }

  static Map<String, dynamic> _reportToSupabaseRow(DailyReportEntry report) {
    return {
      'id': report.id,
      'title': report.title,
      'created_date': report.createdDate.toIso8601String(),
      'pic': report.pic,
      'report_items': report.reportItems.map((item) => item.toJson()).toList(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }
}
