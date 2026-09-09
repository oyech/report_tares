import 'package:flutter_test/flutter_test.dart';
import 'package:report_tares/utils/report_time.dart';
import 'package:report_tares/models/report_item.dart';

void main() {
  test('WIB midnight is stored as UTC on previous calendar day', () {
    final utc = ReportTime.pickedDateUtc(DateTime(2026, 9, 9));
    expect(utc.toIso8601String(), '2026-09-08T17:00:00.000Z');
    expect(ReportTime.wib(utc).day, 9);
  });
  test('Explicit offsets and legacy WIB timestamps preserve the same instant',
      () {
    final expected = DateTime.utc(2026, 9, 8, 17);
    for (final text in [
      '2026-09-09T00:00:00+07:00',
      '2026-09-08T17:00:00Z',
      '2026-09-09T00:00:00',
      '2026-09-09'
    ]) {
      expect(ReportTime.parse(text), expected);
    }
  });
  test('Item timestamps remain UTC through repeated serialization', () {
    var item = ReportItem.fromJson({
      'id': 'test',
      'date': '2026-09-09T00:00:00+07:00',
      'completedDate': '2026-09-09T08:30:00+07:00',
    });
    for (var i = 0; i < 3; i++) {
      final json = item.toJson();
      expect(json['date'], '2026-09-08T17:00:00.000Z');
      expect(json['completedDate'], '2026-09-09T01:30:00.000Z');
      item = ReportItem.fromJson(json);
    }
  });
}
