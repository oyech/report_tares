import 'package:flutter_test/flutter_test.dart';
import 'package:report_tares/models/master_item.dart';

void main() {
  test('MasterItem memetakan dan menyimpan kolom satuan', () {
    final item = MasterItem.fromJson({
      'id': 'item-1',
      'no': 1,
      'code': 'MAT-001',
      'name': 'Semen',
      'satuan': 'Sak',
      'is_active': true,
      'created_at': '2026-09-16T00:00:00Z',
      'updated_at': '2026-09-16T00:00:00Z',
    });

    expect(item.satuan, 'Sak');
    expect(item.toJson()['satuan'], 'Sak');
    expect(item.matchesQuery('sak'), isTrue);
  });

  test('MasterItem menganggap satuan kosong sebagai null', () {
    final item = MasterItem.fromJson({
      'id': 'item-2',
      'code': 'MAT-002',
      'name': 'Pasir',
      'satuan': '  ',
    });

    expect(item.satuan, isNull);
  });
}
