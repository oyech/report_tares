import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:report_tares/models/report_item.dart';
import 'package:report_tares/widgets/add_report_item_dialog.dart';

ReportItem itemWithPhotos(int count) => ReportItem(
      id: 'item',
      date: DateTime(2026),
      location: 'A-101',
      job: 'Perbaikan lampu',
      description: 'Perbaikan lampu',
      status: ProgressStatus.berlanjut,
      imagePaths: List.filled(count, ''),
    );

void main() {
  testWidgets('Six photos disable picking; removing one opens a slot',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AddReportItemDialog(
                initialItem: itemWithPhotos(6),
                pic: 'Abdul Ibrahim\nAdi Satya'))));
    await tester.pumpAndSettle();
    expect(find.text('Unit/Area *'), findsOneWidget);
    expect(find.text('Pekerjaan *'), findsOneWidget);
    final job = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(job.minLines, 5);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Galeri'))
            .onPressed,
        isNull);
    expect(
        tester
            .widget<OutlinedButton>(
                find.widgetWithText(OutlinedButton, 'Kamera'))
            .onPressed,
        isNull);
    await tester.ensureVisible(find.byIcon(Icons.close).at(1));
    await tester.tap(find.byIcon(Icons.close).at(1));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Galeri'))
            .onPressed,
        isNotNull);
    expect(find.text('Foto (5/6)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Old items with more than six photos require removal before saving',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AddReportItemDialog(
                initialItem: itemWithPhotos(7), pic: 'Abdul Ibrahim'))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pump();
    expect(
        find.text(
            'Maksimal 6 foto per item. Hapus foto berlebih sebelum menyimpan.'),
        findsOneWidget);
    expect(find.byType(AddReportItemDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
