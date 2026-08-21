import 'package:flutter_test/flutter_test.dart';
import 'package:report_tares/main.dart';

void main() {
  testWidgets('App launches successfully smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(MyApp), findsOneWidget);
  });
}

