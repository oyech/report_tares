import 'dart:convert';
import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:report_tares/services/pdf_preview_renderer.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/pdf_template_config.dart';
import 'package:report_tares/models/report_item.dart';
import 'package:report_tares/services/pdf_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
      home:
          Scaffold(body: Center(child: Text('Pemeriksaan render PDF macOS')))));
  try {
    await initializeDateFormatting('id_ID');
    final icon = await rootBundle.load('assets/icon/app_icon.png');
    final path =
        'data:image/png;base64,${base64Encode(icon.buffer.asUint8List())}';
    final report = DailyReportEntry(
        id: 'test',
        title: 'Tower A',
        pic: 'Abdul Ibrahim\nAdi Satya',
        createdDate: DateTime(2026, 9, 3),
        reportItems: [
          ReportItem(
              id: 'item',
              date: DateTime(2026, 9, 3),
              location: 'A-101',
              job: 'Pemeriksaan lampu koridor',
              description: 'Pemeriksaan lampu',
              status: ProgressStatus.done,
              imagePaths: List.filled(6, path))
        ]);
    final bytes = await PdfService.generatePdfBytes(
        report: report, config: PdfExportConfig());
    await File('/private/tmp/native-preview.pdf').writeAsBytes(bytes);
    var pages = 0;
    await for (final page in PdfPreviewRenderer.render(bytes)
        .timeout(const Duration(seconds: 30))) {
      final png = await page.toPng();
      final bitmap = img.decodePng(png)!;
      final hasInk = bitmap.any((pixel) =>
          pixel.a > 0 && pixel.r < 180 && pixel.g < 180 && pixel.b < 180);
      if (!hasInk) throw StateError('Native renderer returned a blank page');
      await File('/private/tmp/native-pdf-${++pages}.png').writeAsBytes(png);
      debugPrint(
          'NATIVE_PDF_PAGE $pages ${page.width}x${page.height} ${png.length} bytes');
    }
    debugPrint('NATIVE_PDF_SUCCESS pages=$pages');
    exit(pages > 0 ? 0 : 1);
  } catch (e, st) {
    debugPrint('NATIVE_PDF_FAILED $e\n$st');
    exit(1);
  }
}
