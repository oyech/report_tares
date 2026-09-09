import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:report_tares/services/report_options_service.dart';
import 'package:report_tares/widgets/add_report_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() => initializeDateFormatting('id_ID'));

  test(
      'Defaults and custom choices persist without case-insensitive duplicates',
      () async {
    expect(
        await ReportOptionsService.load(ReportOptionType.title), hasLength(14));
    expect(await ReportOptionsService.load(ReportOptionType.title),
        containsAll(['Shift Pagi', 'Shift Siang', 'Shift Malam']));
    expect(
        await ReportOptionsService.load(ReportOptionType.pic), hasLength(14));
    expect(await ReportOptionsService.add(ReportOptionType.title, ' tower a '),
        'Tower A');
    expect(
        await ReportOptionsService.add(ReportOptionType.title, '  Tower G  '),
        'Tower G');
    expect(
        await ReportOptionsService.load(ReportOptionType.title), hasLength(15));
    expect(await ReportOptionsService.load(ReportOptionType.title),
        contains('Tower G'));
    expect(await ReportOptionsService.load(ReportOptionType.pic),
        isNot(contains('Tower G')));
    await expectLater(ReportOptionsService.add(ReportOptionType.pic, '  '),
        throwsArgumentError);
  });

  testWidgets('Adding a PIC saves immediately and survives cancelling report',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => const AddReportDialog()),
                      child: const Text('Open')),
                ))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah PIC baru'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Tower G');
    await tester.tap(find.text('Simpan & pilih'));
    await tester.pumpAndSettle();
    expect(await ReportOptionsService.load(ReportOptionType.pic),
        contains('Tower G'));
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih satu atau beberapa PIC'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Tower G'), 150,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Tower G'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Area is read-only and PIC remains required', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: AddReportDialog(
                initialTitle: 'Legacy title', initialPIC: 'Legacy PIC'))));
    await tester.pumpAndSettle();
    expect(find.text('Legacy title'), findsWidgets);
    expect(find.text('Legacy PIC'), findsWidgets);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: AddReportDialog(key: ValueKey('new')))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih minimal satu nama PIC'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('PIC allows multiple selections and keeps all legacy values',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Map<String, dynamic>? result;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () async {
                        result = await showDialog<Map<String, dynamic>>(
                            context: context,
                            builder: (_) => const AddReportDialog(
                                initialTitle: 'Tower A',
                                initialPIC: 'Abdul Ibrahim\nAgus Arifin'));
                      },
                      child: const Text('Open')),
                ))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Abdul Ibrahim'), findsOneWidget);
    expect(find.text('Agus Arifin'), findsOneWidget);
    await tester.tap(find.text('Abdul Ibrahim'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Adi Satya'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('Adi Satya'), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(result?['pic'], contains('Abdul Ibrahim'));
    expect(result?['pic'], contains('Agus Arifin'));
    expect(result?['pic'], contains('Adi Satya'));
  });
}
