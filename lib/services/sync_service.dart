import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:logging/logging.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/services/supabase_service.dart';
import 'package:report_tares/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SyncService {
  static String get _storageScope =>
      '${AuthService.currentAuthUser?.id ?? 'guest'}_${AuthService.currentProfile?.areaKerja ?? 'none'}';
  static String get _pendingSyncKey => 'pending_sync_operations_$_storageScope';
  static String get _dailyReportsKey => 'daily_reports_$_storageScope';
  static final _logger = Logger('SyncService');
  static final Connectivity _connectivity = Connectivity();

  static void initialize() {
    // Listen for connectivity changes
    _connectivity.onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      final hasConnection = results.any((result) =>
          result == ConnectivityResult.mobile ||
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet ||
          result == ConnectivityResult.vpn);

      if (hasConnection) {
        _logger.info('Connectivity restored, attempting sync');
        syncPendingReports();
      }
    });
    _logger
        .info('SyncService initialized and listening for connectivity changes');
  }

  // Public method to trigger manual sync
  static Future<void> syncPendingReports() async {
    if (!SupabaseService.isInitialized ||
        !AuthService.isSignedIn ||
        AuthService.currentProfile == null) {
      _logger.info('Sync skipped: no authenticated user profile');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final String? pendingJson = prefs.getString(_pendingSyncKey);
    if (pendingJson == null) {
      _logger.info('No pending sync operations');
      return;
    }
    List<dynamic> pendingList = jsonDecode(pendingJson);
    if (pendingList.isEmpty) {
      _logger.info('Pending sync queue is empty');
      return;
    }
    _logger.info('Processing ${pendingList.length} pending sync operations');
    List<dynamic> remaining = [];
    for (var entry in pendingList) {
      try {
        final String type = entry['type'];
        final Map<String, dynamic> payload = entry['payload'];
        if (type == 'add' || type == 'update') {
          final report = DailyReportEntry.fromJson(payload);
          await persistReport(SupabaseService.client, report,
              isNew: type == 'add');
          // Mark report as synced locally
          await _markReportSynced(report.id);
          _logger.info('Synced $type report ${report.id}');
        } else if (type == 'delete') {
          final String reportId = payload['id'];
          await SupabaseService.client
              .from('report_eng')
              .delete()
              .eq('id', reportId);
          _logger.info('Synced delete for report $reportId');
        } else {
          _logger.warning('Unknown sync operation type: $type');
          remaining.add(entry);
        }
      } catch (e, st) {
        _logger.severe('Failed to sync operation $entry: $e');
        _logger.severe(st);
        // Keep the entry for next retry
        remaining.add(entry);
      }
    }
    // Save any remaining unsynced operations back to prefs
    await prefs.setString(_pendingSyncKey, jsonEncode(remaining));
    _logger.info(
        'Sync processing complete. ${remaining.length} operations remain pending.');
  }

  @visibleForTesting
  static Future<void> persistReport(
      SupabaseClient client, DailyReportEntry report,
      {required bool isNew}) async {
    final row = _reportToSupabaseRow(report, isNew: isNew);
    if (isNew) {
      await client.from('report_eng').upsert(row);
    } else {
      // UPDATE avoids the INSERT ownership check when an admin edits another
      // user's report. Omitting created_date prevents overwriting historical dates.
      await client
          .from('report_eng')
          .update(row)
          .eq('id', report.id)
          .select('id')
          .single();
    }
  }

  // Helper to mark a local report as synced
  static Future<void> _markReportSynced(String reportId) async {
    // Load local reports, update isSynced flag, and save back
    final prefs = await SharedPreferences.getInstance();
    final String? reportsJson = prefs.getString(_dailyReportsKey);
    if (reportsJson == null) return;
    final List<dynamic> list = jsonDecode(reportsJson);
    for (var i = 0; i < list.length; i++) {
      if (list[i]['id'] == reportId) {
        list[i]['isSynced'] = true;
        break;
      }
    }
    await prefs.setString(_dailyReportsKey, jsonEncode(list));
  }

  static Map<String, dynamic> _reportToSupabaseRow(DailyReportEntry report,
      {required bool isNew}) {
    final map = <String, dynamic>{
      'id': report.id,
      'pic': report.pic,
      'report_items': report.reportItems.map((item) => item.toJson()).toList(),
      'area_kerja': report.title,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    // Only set created_date and user_id when creating a new record
    // This prevents UPSERT/UPDATE from corrupting or overwriting original created_date
    if (isNew) {
      map['created_date'] = report.createdDate.toUtc().toIso8601String();
      map['user_id'] = report.ownerId ?? AuthService.currentAuthUser!.id;
    }

    return map;
  }
}
