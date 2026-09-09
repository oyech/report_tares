import 'package:report_tares/utils/report_time.dart';
import 'dart:convert';
import 'package:logging/logging.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/report_item.dart' as report_item;
import 'package:report_tares/services/supabase_service.dart';
import 'package:report_tares/services/sync_service.dart';
import 'package:report_tares/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static String get _storageScope =>
      '${AuthService.currentAuthUser?.id ?? 'guest'}_${AuthService.currentProfile?.areaKerja ?? 'none'}';
  static String get _dailyReportsKey => 'daily_reports_$_storageScope';
  static String get _pendingSyncKey => 'pending_sync_operations_$_storageScope';
  static const String _tableName = 'report_eng';
  static final _logger = Logger('StorageService');

  static bool get _usesSupabase =>
      SupabaseService.isConfigured &&
      SupabaseService.isInitialized &&
      AuthService.isSignedIn &&
      AuthService.currentProfile != null;

  // ---------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------
  static Future<List<DailyReportEntry>> getDailyReports() async {
    _logger.info('Getting daily reports...');

    // Always load from local first for immediate data
    final localReports = await _getDailyReportsFromLocal();
    _logger.info('Loaded ${localReports.length} reports from local storage');

    // If Supabase is available, try to sync and merge
    if (_usesSupabase) {
      try {
        final remoteReports = await _getDailyReportsFromSupabase();
        _logger.info('Loaded ${remoteReports.length} reports from Supabase');

        // Merge remote and local data (prefer remote for synced reports)
        final mergedReports = _mergeReports(localReports, remoteReports);
        // Persist the merged result so reports fetched from Supabase are
        // immediately available the next time the app starts.
        await _saveDailyReportsToLocal(mergedReports);
        _logger.info('Merged to ${mergedReports.length} reports');
        return mergedReports;
      } catch (e) {
        _logger.warning('Supabase fetch failed, using local only: $e');
        return localReports;
      }
    }

    return localReports;
  }

  /// Loads persisted reports without waiting for a backend request.
  static Future<List<DailyReportEntry>> getLocalDailyReports() =>
      _getDailyReportsFromLocal();

  static List<DailyReportEntry> _mergeReports(
      List<DailyReportEntry> localReports,
      List<DailyReportEntry> remoteReports) {
    // Merge reports: prefer remote for synced reports, keep local for unsynced
    final merged = <DailyReportEntry>[];
    final processedIds = <String>{};

    // Add remote reports first
    for (final remote in remoteReports) {
      merged.add(remote);
      processedIds.add(remote.id);
    }

    // Add local reports that aren't in remote (unsynced or newer)
    for (final local in localReports) {
      if (!processedIds.contains(local.id)) {
        merged.add(local);
      }
    }

    // Sort by created date
    merged.sort((a, b) => b.createdDate.compareTo(a.createdDate));
    return merged;
  }

  static Future<void> addDailyReport(DailyReportEntry report) async {
    // Always persist locally first
    final reports = await _getDailyReportsFromLocal();
    reports.add(report);
    await _saveDailyReportsToLocal(reports);

    // Queue and immediately sync if Supabase is available
    if (_usesSupabase) {
      await _enqueueSyncOperation('add', report: report);
      await SyncService.syncPendingReports();
    }
  }

  static Future<void> updateDailyReport(DailyReportEntry updatedReport) async {
    final reports = await _getDailyReportsFromLocal();
    final idx = reports.indexWhere((r) => r.id == updatedReport.id);
    if (idx != -1) {
      reports[idx] = updatedReport;
      await _saveDailyReportsToLocal(reports);
    }
    if (_usesSupabase) {
      await _enqueueSyncOperation('update', report: updatedReport);
      await SyncService.syncPendingReports();
    }
  }

  static Future<void> deleteDailyReport(String reportId) async {
    final reports = await _getDailyReportsFromLocal();
    reports.removeWhere((r) => r.id == reportId);
    await _saveDailyReportsToLocal(reports);
    if (_usesSupabase) {
      await _enqueueSyncOperation('delete', reportId: reportId);
      await SyncService.syncPendingReports();
    }
  }

  static Future<void> saveDailyReports(List<DailyReportEntry> reports) async {
    await _saveDailyReportsToLocal(reports);
    if (_usesSupabase) {
      // Queue sync for all reports
      for (final report in reports) {
        await _enqueueSyncOperation('add', report: report);
      }
      await SyncService.syncPendingReports();
    }
  }

  // ---------------------------------------------------------------------
  // Local storage helpers
  // ---------------------------------------------------------------------
  static Future<List<DailyReportEntry>> _getDailyReportsFromLocal() async {
    _logger.info('Reading from local storage...');
    final prefs = await SharedPreferences.getInstance();
    final String? jsonStr = prefs.getString(_dailyReportsKey);
    if (jsonStr == null) {
      _logger.warning('No local data found');
      return [];
    }
    final List<dynamic> list = jsonDecode(jsonStr);
    final reports = list.map((e) => DailyReportEntry.fromJson(e)).toList()
      ..sort((a, b) => b.createdDate.compareTo(a.createdDate));
    _logger.info('Loaded ${reports.length} reports from local storage');
    return reports;
  }

  static Future<void> _saveDailyReportsToLocal(
      List<DailyReportEntry> reports) async {
    _logger.info('Saving ${reports.length} reports to local storage...');
    final prefs = await SharedPreferences.getInstance();
    final String jsonStr = jsonEncode(reports.map((r) => r.toJson()).toList());
    await prefs.setString(_dailyReportsKey, jsonStr);
    _logger.info('Successfully saved to local storage');
  }

  // ---------------------------------------------------------------------
  // Supabase helpers (unchanged apart from isSynced handling)
  // ---------------------------------------------------------------------
  static Future<List<DailyReportEntry>> _getDailyReportsFromSupabase() async {
    _logger.info('Querying Supabase table: $_tableName');
    final response = await SupabaseService.client
        .from(_tableName)
        .select()
        .order('created_date', ascending: false);
    final reports = (response as List)
        .map((row) => _reportFromSupabaseRow(row as Map<String, dynamic>))
        .toList();
    _logger.info('Loaded ${reports.length} reports from Supabase');
    return reports;
  }

  static DailyReportEntry _reportFromSupabaseRow(Map<String, dynamic> row) {
    final rawItems = row['report_items'];
    final List<dynamic> itemsList =
        rawItems is List ? rawItems : (rawItems != null ? [rawItems] : []);
    
    final title = row['area_kerja']?.toString() ?? '';
    final createdDate = row['created_date'] != null
        ? ReportTime.parse(row['created_date'].toString())
        : DateTime.now();
    
    return DailyReportEntry(
      id: row['id']?.toString() ?? '',
      title: title,
      createdDate: createdDate,
      pic: row['pic']?.toString(),
      reportItems: itemsList
          .map((item) => report_item.ReportItem.fromJson(
              Map<String, dynamic>.from(item as Map)))
          .toList(),
      ownerId: row['user_id']?.toString(),
      isSynced: true,
    );
  }

  // ---------------------------------------------------------------------
  // Sync queue helpers
  // ---------------------------------------------------------------------
  static Future<void> _enqueueSyncOperation(String type,
      {DailyReportEntry? report, String? reportId}) async {
    final prefs = await SharedPreferences.getInstance();
    final String? pendingJson = prefs.getString(_pendingSyncKey);
    List<dynamic> pending = pendingJson != null ? jsonDecode(pendingJson) : [];
    Map<String, dynamic> payload;
    if (type == 'delete') {
      payload = {'id': reportId};
    } else {
      payload = report!.toJson();
    }
    pending.add({'type': type, 'payload': payload});
    await prefs.setString(_pendingSyncKey, jsonEncode(pending));
    _logger.info('Enqueued $type operation for sync');
  }
}
