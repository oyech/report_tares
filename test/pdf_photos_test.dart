import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/pdf_template_config.dart';
import 'package:report_tares/models/report_item.dart';
import 'package:report_tares/services/pdf_service.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));
  test('Export reduces a large photo while keeping it embedded', () async {
    final random = Random(42);
    final source = img.Image(width: 2400, height: 1600);
    for (final pixel in source) {
      pixel.setRgb(random.nextInt(256), random.nextInt(256), random.nextInt(256));
    }
    final original = img.encodeJpg(source, quality: 95);
    final report = DailyReportEntry(
      id: 'compression',
      title: 'Tower A',
      createdDate: DateTime(2026, 9, 3),
      pic: 'PIC',
      reportItems: [
        ReportItem(
          id: 'photo',
          date: DateTime(2026, 9, 3),
          location: 'A-101',
          job: 'Pemeriksaan',
          description: 'Foto lapangan',
          status: ProgressStatus.done,
          imagePaths: ['data:image/jpeg;base64,${base64Encode(original)}'],
        ),
      ],
    );
    final pdf = await PdfService.generatePdfBytes(
      report: report,
      config: PdfExportConfig(),
    );
    expect(pdf.length, lessThan(original.length ~/ 2));
    final content = latin1.decode(pdf);
    expect(RegExp(r'/Subtype\s*/Image\b').hasMatch(content), isTrue);
    expect(RegExp(r'/Width\s+720\b').hasMatch(content), isTrue);
    expect(RegExp(r'/Height\s+480\b').hasMatch(content), isTrue);
    // ignore: avoid_print
    print('Photo: ${original.length} bytes; exported PDF: ${pdf.length} bytes');
  });
  final photo =
      'data:image/png;base64,${base64Encode(img.encodePng(img.Image(width: 32, height: 24)))}';
  for (final template in PdfTemplateType.values) {
    for (final columns
        in (template == PdfTemplateType.compactGrid ? [1, 2, 3, 4] : [2])) {
      test('Six photos with multiple PICs: ${template.name}, $columns columns',
          () async {
        final report = DailyReportEntry(
            id: 'test',
            title: 'Tower A',
            createdDate: DateTime(2026, 9, 3),
            pic: 'Abdul Ibrahim\nAdi Satya\nAgus Arifin',
            reportItems: [
              ReportItem(
                  id: 'item',
                  date: DateTime(2026, 9, 3),
                  location: 'A-101',
                  job: 'Pemeriksaan dan perbaikan lampu di area koridor.',
                  description: 'Pemeriksaan lampu',
                  status: ProgressStatus.done,
                  assignedTo: 'Abdul Ibrahim\nAdi Satya\nAgus Arifin',
                  imagePaths: List.filled(6, photo)),
            ]);
        final bytes = await PdfService.generatePdfBytes(
            report: report,
            config: PdfExportConfig(template: template, photosPerRow: columns));
        expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
        final pages =
            RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(bytes)).length;
        expect(pages, inInclusiveRange(1, 8));
        final output = Platform.environment['PDF_TEST_OUTPUT'];
        if (output != null) {
          await Directory(output).create(recursive: true);
          await File('$output/${template.name}-$columns.pdf')
              .writeAsBytes(bytes);
        }
      });
    }
  }
}
