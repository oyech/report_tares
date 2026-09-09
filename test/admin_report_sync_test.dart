import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/services/sync_service.dart';

void main() {
  for (final area in ['Tower A', 'Shift', 'Shift Pagi', 'Shift Malam']) {
    test('Editing $area preserves area and does not overwrite ownership',
        () async {
      final client = SupabaseClient('https://example.test', 'test-key',
          httpClient: MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.queryParameters['id'], 'eq.report-1');
        final row = jsonDecode(request.body) as Map<String, dynamic>;
        expect(row['area_kerja'], area);
        expect(row.containsKey('user_id'), isFalse);
        return http.Response('{"id":"report-1"}', 200,
            request: request, headers: {'content-type': 'application/json'});
      }));
      await SyncService.persistReport(
          client,
          DailyReportEntry(
            id: 'report-1',
            title: area,
            createdDate: DateTime(2026, 9, 8),
            ownerId: 'another-user',
            reportItems: [],
          ),
          isNew: false);
      await client.dispose();
    });
  }

  test('Denied or missing report does not count as a successful edit',
      () async {
    final client = SupabaseClient('https://example.test', 'test-key',
        httpClient: MockClient((request) async => http.Response(
              '{"code":"PGRST116","message":"No rows returned"}',
              406,
              request: request,
              headers: {'content-type': 'application/json'},
            )));
    await expectLater(
        SyncService.persistReport(
            client,
            DailyReportEntry(
              id: 'missing',
              title: 'Shift',
              createdDate: DateTime(2026, 9, 8),
              reportItems: [],
            ),
            isNew: false),
        throwsA(isA<PostgrestException>()));
    await client.dispose();
  });
}
