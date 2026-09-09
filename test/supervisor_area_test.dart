import 'package:flutter_test/flutter_test.dart';
import 'package:report_tares/models/app_user.dart';
import 'package:report_tares/services/auth_service.dart';

void main() {
  for (final role in ['spv', 'admin', 'user']) {
    test('Supervisor report area availability for $role', () {
      final profile = AppUser(
        id: 'test',
        name: 'Test',
        areaKerja: 'All Area',
        role: role,
      );
      final areas = AuthService.reportAreasFor(profile);
      expect(areas.contains('Supervisor'), role != 'user');
      expect(areas, isNot(contains('All Area')));
      expect(areas, contains('Shift'));
    });
  }
  test('Supervisor is not offered during ordinary registration', () {
    expect(AuthService.workAreas, isNot(contains('Supervisor')));
    expect(AuthService.reportAreasFor(null), isNot(contains('Supervisor')));
  });
}
