import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/pdf_template_config.dart';
import 'package:report_tares/models/report_item.dart';

class PdfService {
  /// Generate document bytes based on template configuration
  static Future<Uint8List> generatePdfBytes({
    required DailyReportEntry report,
    required PdfExportConfig config,
  }) async {
    final pdf = pw.Document(
      title: '${report.title} - Laporan Lapangan',
      author: config.companyName,
    );

    // Preload all item images safely
    final Map<String, pw.MemoryImage?> loadedImages = {};
    for (final item in report.reportItems) {
      for (final path in item.imagePaths) {
        if (!loadedImages.containsKey(path)) {
          loadedImages[path] = await _loadPdfImage(path);
        }
      }
    }

    // Determine template
    switch (config.template) {
      case PdfTemplateType.compactGrid:
        await _buildCompactGridDocument(pdf, report, config, loadedImages);
        break;
      case PdfTemplateType.detailedCard:
        await _buildDetailedCardDocument(pdf, report, config, loadedImages);
        break;
      case PdfTemplateType.tableSummary:
        await _buildTableSummaryDocument(pdf, report, config, loadedImages);
        break;
      case PdfTemplateType.executiveModern:
        await _buildExecutiveModernDocument(pdf, report, config, loadedImages);
        break;
    }

    return await pdf.save();
  }

  /// Print or open print dialog for the report
  static Future<void> printReport({
    required DailyReportEntry report,
    required PdfExportConfig config,
  }) async {
    final bytes = await generatePdfBytes(report: report, config: config);
    final filename =
        '${report.title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}_${_formatDateForFilename(report.createdDate)}.pdf';
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: filename,
    );
  }

  /// Share the generated PDF
  static Future<void> shareReport({
    required DailyReportEntry report,
    required PdfExportConfig config,
  }) async {
    final bytes = await generatePdfBytes(report: report, config: config);
    final filename =
        '${report.title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}_${_formatDateForFilename(report.createdDate)}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }

  // ==========================================
  // TEMPLATE 1: COMPACT GRID
  // ==========================================
  static Future<void> _buildCompactGridDocument(
    pw.Document pdf,
    DailyReportEntry report,
    PdfExportConfig config,
    Map<String, pw.MemoryImage?> loadedImages,
  ) async {
    final primaryColor = config.accentColor.pdfColor;
    final lightBg = config.accentColor.lightPdfBgColor;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        header: (context) => _buildHeader(report, config, primaryColor, lightBg),
        footer: (context) => _buildFooter(context, config),
        build: (pw.Context context) {
          final List<pw.Widget> widgets = [];

          // Summary Stats Bar
          widgets.add(_buildStatsBar(report, primaryColor, lightBg));
          widgets.add(pw.SizedBox(height: 14));

          // Items in compact grid style
          for (int i = 0; i < report.reportItems.length; i++) {
            final item = report.reportItems[i];
            widgets.add(
              _buildCompactItemWidget(
                item: item,
                index: i + 1,
                config: config,
                loadedImages: loadedImages,
                primaryColor: primaryColor,
                lightBg: lightBg,
              ),
            );
            widgets.add(pw.SizedBox(height: 14));
          }

          return widgets;
        },
      ),
    );
  }

  // ==========================================
  // TEMPLATE 2: DETAILED CARD (Large Photos)
  // ==========================================
  static Future<void> _buildDetailedCardDocument(
    pw.Document pdf,
    DailyReportEntry report,
    PdfExportConfig config,
    Map<String, pw.MemoryImage?> loadedImages,
  ) async {
    final primaryColor = config.accentColor.pdfColor;
    final lightBg = config.accentColor.lightPdfBgColor;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        header: (context) => _buildHeader(report, config, primaryColor, lightBg),
        footer: (context) => _buildFooter(context, config),
        build: (pw.Context context) {
          final List<pw.Widget> widgets = [];

          // Summary Stats Bar
          widgets.add(_buildStatsBar(report, primaryColor, lightBg));
          widgets.add(pw.SizedBox(height: 14));

          // Items in Detailed Card style
          for (int i = 0; i < report.reportItems.length; i++) {
            final item = report.reportItems[i];
            widgets.add(
              _buildDetailedCardItem(
                item: item,
                index: i + 1,
                config: config,
                loadedImages: loadedImages,
                primaryColor: primaryColor,
                lightBg: lightBg,
              ),
            );
            widgets.add(pw.SizedBox(height: 14));
          }

          return widgets;
        },
      ),
    );
  }

  // ==========================================
  // TEMPLATE 3: TABLE SUMMARY
  // ==========================================
  static Future<void> _buildTableSummaryDocument(
    pw.Document pdf,
    DailyReportEntry report,
    PdfExportConfig config,
    Map<String, pw.MemoryImage?> loadedImages,
  ) async {
    final primaryColor = config.accentColor.pdfColor;
    final lightBg = config.accentColor.lightPdfBgColor;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        header: (context) => _buildHeader(report, config, primaryColor, lightBg),
        footer: (context) => _buildFooter(context, config),
        build: (pw.Context context) {
          final List<pw.Widget> widgets = [];

          // Summary Stats Bar
          widgets.add(_buildStatsBar(report, primaryColor, lightBg));
          widgets.add(pw.SizedBox(height: 14));

          // Table Header
          final tableRows = <pw.TableRow>[
            pw.TableRow(
              decoration: pw.BoxDecoration(
                color: primaryColor,
              ),
              children: [
                _buildTableCell('No.', isHeader: true),
                _buildTableCell('Lokasi & Pekerjaan', isHeader: true),
                _buildTableCell('Dokumentasi Foto', isHeader: true),
                _buildTableCell('Status & Keterangan', isHeader: true),
              ],
            ),
          ];

          // Table Content Rows
          for (int i = 0; i < report.reportItems.length; i++) {
            final item = report.reportItems[i];
            final rowColor = (i % 2 == 0) ? PdfColors.white : PdfColor.fromInt(0xFFF9FAFB);

            // Build photo thumbnails in table cell
            final List<pw.Widget> thumbs = [];
            for (final path in item.imagePaths.take(4)) {
              final img = loadedImages[path];
              if (img != null) {
                thumbs.add(
                  pw.Container(
                    width: 60,
                    height: 60,
                    margin: const pw.EdgeInsets.all(2),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                    ),
                    child: pw.Image(img, fit: pw.BoxFit.cover),
                  ),
                );
              }
            }

            final photoWidget = thumbs.isNotEmpty
                ? pw.Wrap(spacing: 3, runSpacing: 3, children: thumbs)
                : pw.Text(
                    'Tidak ada foto',
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600),
                  );

            tableRows.add(
              pw.TableRow(
                decoration: pw.BoxDecoration(
                  color: rowColor,
                  border: const pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                    left: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                    right: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
                  ),
                ),
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Center(
                      child: pw.Text(
                        '${i + 1}',
                        style: pw.TextStyle(
                          fontSize: 10.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (item.location.isNotEmpty) ...[
                          pw.Text(
                            item.location,
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                        ],
                        pw.Text(
                          item.job,
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                        if (config.showWeatherAndEquip &&
                            item.weatherCondition != null &&
                            item.weatherCondition!.isNotEmpty) ...[
                          pw.SizedBox(height: 3),
                          pw.Text(
                            'Cuaca: ${item.weatherCondition}',
                            style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700),
                          ),
                        ],
                      ],
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: photoWidget,
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        _buildStatusBadge(item.status),
                        if (config.showNotes && item.notes != null && item.notes!.isNotEmpty) ...[
                          pw.SizedBox(height: 5),
                          pw.Text(
                            item.notes!,
                            style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          widgets.add(
            pw.Table(
              columnWidths: {
                0: const pw.FlexColumnWidth(0.6),
                1: const pw.FlexColumnWidth(3.2),
                2: const pw.FlexColumnWidth(3.2),
                3: const pw.FlexColumnWidth(2.5),
              },
              children: tableRows,
            ),
          );

          return widgets;
        },
      ),
    );
  }

  // ==========================================
  // TEMPLATE 4: EXECUTIVE MODERN
  // ==========================================
  static Future<void> _buildExecutiveModernDocument(
    pw.Document pdf,
    DailyReportEntry report,
    PdfExportConfig config,
    Map<String, pw.MemoryImage?> loadedImages,
  ) async {
    final primaryColor = config.accentColor.pdfColor;
    final lightBg = config.accentColor.lightPdfBgColor;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        header: (context) => _buildExecutiveHeader(report, config, primaryColor, lightBg),
        footer: (context) => _buildFooter(context, config),
        build: (pw.Context context) {
          final List<pw.Widget> widgets = [];

          // Executive Metrics Section
          widgets.add(_buildStatsBar(report, primaryColor, lightBg));
          widgets.add(pw.SizedBox(height: 14));

          // Items in Modern Executive Cards
          for (int i = 0; i < report.reportItems.length; i++) {
            final item = report.reportItems[i];
            widgets.add(
              _buildExecutiveCardItem(
                item: item,
                index: i + 1,
                config: config,
                loadedImages: loadedImages,
                primaryColor: primaryColor,
                lightBg: lightBg,
              ),
            );
            widgets.add(pw.SizedBox(height: 14));
          }

          return widgets;
        },
      ),
    );
  }

  // ==========================================
  // SHARED HEADER & FOOTER
  // ==========================================

  static pw.Widget _buildHeader(
    DailyReportEntry report,
    PdfExportConfig config,
    PdfColor primaryColor,
    PdfColor lightBg,
  ) {
    final picName = config.inspectorName.isNotEmpty
        ? config.inspectorName
        : ((report.pic != null && report.pic!.isNotEmpty)
            ? report.pic!
            : (report.reportItems.isNotEmpty && report.reportItems.first.assignedTo != null
                ? report.reportItems.first.assignedTo!
                : 'Belum Ditentukan'));

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 14),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: lightBg,
        border: pw.Border.all(color: primaryColor, width: 1.2),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: pw.BoxDecoration(
                        color: primaryColor,
                      ),
                      child: pw.Text(
                        'LAPORAN HARIAN',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                    pw.SizedBox(width: 8),
                    pw.Expanded(
                      child: pw.Text(
                        config.companyName,
                        style: pw.TextStyle(
                          fontSize: 11.5,
                          fontWeight: pw.FontWeight.bold,
                          color: primaryColor,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  report.title,
                  style: pw.TextStyle(
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Row(
                  children: [
                    pw.Text(
                      'PIC / Pelaksana: ',
                      style: pw.TextStyle(
                        fontSize: 11.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey800,
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        picName,
                        style: const pw.TextStyle(fontSize: 11.5, color: PdfColors.grey900),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 14),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  border: pw.Border.all(color: primaryColor, width: 0.9),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Tanggal Laporan:',
                      style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      _formatDate(report.createdDate),
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Total: ${report.reportItems.length} Pekerjaan',
                style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.grey700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildExecutiveHeader(
    DailyReportEntry report,
    PdfExportConfig config,
    PdfColor primaryColor,
    PdfColor lightBg,
  ) {
    final picName = config.inspectorName.isNotEmpty
        ? config.inspectorName
        : ((report.pic != null && report.pic!.isNotEmpty)
            ? report.pic!
            : (report.reportItems.isNotEmpty && report.reportItems.first.assignedTo != null
                ? report.reportItems.first.assignedTo!
                : 'Belum Ditentukan'));

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 14),
      decoration: pw.BoxDecoration(
        color: primaryColor,
      ),
      padding: const pw.EdgeInsets.all(14),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  config.companyName.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 11.5,
                    color: PdfColors.grey300,
                    fontWeight: pw.FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                  maxLines: 1,
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  report.title,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Penanggung Jawab: $picName',
                  style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.white),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 14),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'TANGGAL',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  _formatDate(report.createdDate),
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(pw.Context context, PdfExportConfig config) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 0.6)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            '${config.companyName} • Daily Report Apps by Soleh',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
          pw.Text(
            'Halaman ${context.pageNumber} dari ${context.pagesCount}',
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey700,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // STATS BARS & METRICS
  // ==========================================

  static pw.Widget _buildStatsBar(
    DailyReportEntry report,
    PdfColor primaryColor,
    PdfColor lightBg,
  ) {
    int doneCount = 0;
    int berlanjutCount = 0;
    int rescheduleCount = 0;
    int cancelCount = 0;

    for (final item in report.reportItems) {
      switch (item.status) {
        case ProgressStatus.done:
          doneCount++;
          break;
        case ProgressStatus.berlanjut:
          berlanjutCount++;
          break;
        case ProgressStatus.reschedule:
          rescheduleCount++;
          break;
        case ProgressStatus.cancel:
          cancelCount++;
          break;
      }
    }

    return pw.Row(
      children: [
        _buildMetricChip('Total Tugas', '${report.reportItems.length}', primaryColor, lightBg),
        pw.SizedBox(width: 6),
        _buildMetricChip('Done', '$doneCount', PdfColors.green700, PdfColor.fromInt(0xFFECFDF5)),
        pw.SizedBox(width: 6),
        _buildMetricChip('Berlanjut', '$berlanjutCount', PdfColors.blue700, PdfColor.fromInt(0xFFEFF6FF)),
        pw.SizedBox(width: 6),
        _buildMetricChip('Reschedule', '$rescheduleCount', PdfColor.fromInt(0xFFD97706), PdfColor.fromInt(0xFFFFFBEB)),
        pw.SizedBox(width: 6),
        _buildMetricChip('Cancel', '$cancelCount', PdfColors.red700, PdfColor.fromInt(0xFFFEF2F2)),
      ],
    );
  }

  static pw.Widget _buildMetricChip(
    String label,
    String count,
    PdfColor textColor,
    PdfColor bgColor,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: pw.BoxDecoration(
          color: bgColor,
          border: pw.Border.all(color: textColor, width: 0.6),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(fontSize: 8.5, color: textColor, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              count,
              style: pw.TextStyle(fontSize: 11, color: textColor, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // COMPACT ITEM WIDGET
  // ==========================================

  static pw.Widget _buildCompactItemWidget({
    required ReportItem item,
    required int index,
    required PdfExportConfig config,
    required Map<String, pw.MemoryImage?> loadedImages,
    required PdfColor primaryColor,
    required PdfColor lightBg,
  }) {
    final int photosPerRow = config.photosPerRow.clamp(1, 4);
    final double cardWidth = 555; // A4 printable width with 20pt margins
    final double availableWidth = cardWidth - 20;
    final double photoWidth = (availableWidth - ((photosPerRow - 1) * 8)) / photosPerRow;
    final double photoHeight = photoWidth * 0.72;

    final List<pw.Widget> imageWidgets = [];
    for (final path in item.imagePaths) {
      final img = loadedImages[path];
      if (img != null) {
        imageWidgets.add(
          pw.Container(
            width: photoWidth,
            height: photoHeight,
            margin: const pw.EdgeInsets.symmetric(vertical: 3),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
            ),
            child: pw.Image(img, fit: pw.BoxFit.cover),
          ),
        );
      }
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Item Title Bar
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: pw.BoxDecoration(
              color: lightBg,
              border: pw.Border(bottom: pw.BorderSide(color: primaryColor, width: 0.6)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Row(
                    children: [
                      pw.Container(
                        width: 20,
                        height: 20,
                        decoration: pw.BoxDecoration(
                          color: primaryColor,
                          shape: pw.BoxShape.circle,
                        ),
                        child: pw.Center(
                          child: pw.Text(
                            '$index',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 8),
                      pw.Expanded(
                        child: pw.Text(
                          item.location.isNotEmpty ? item.location : 'Item #$index',
                          style: pw.TextStyle(
                            fontSize: 11.5,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 8),
                _buildStatusBadge(item.status),
              ],
            ),
          ),

          // Item Body
          pw.Padding(
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  item.job,
                  style: const pw.TextStyle(fontSize: 12),
                ),
                if (config.showWeatherAndEquip &&
                    ((item.weatherCondition != null && item.weatherCondition!.isNotEmpty) ||
                        (item.equipmentUsed != null && item.equipmentUsed!.isNotEmpty))) ...[
                  pw.SizedBox(height: 5),
                  pw.Row(
                    children: [
                      if (item.weatherCondition != null && item.weatherCondition!.isNotEmpty)
                        pw.Text(
                          'Cuaca: ${item.weatherCondition}    ',
                          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
                        ),
                      if (item.equipmentUsed != null && item.equipmentUsed!.isNotEmpty)
                        pw.Text(
                          'Alat: ${item.equipmentUsed}',
                          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
                        ),
                    ],
                  ),
                ],
                if (config.showNotes && item.notes != null && item.notes!.isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(6),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF9FAFB),
                      border: pw.Border.all(color: PdfColors.grey200, width: 0.5),
                    ),
                    child: pw.Text(
                      'Catatan: ${item.notes}',
                      style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800),
                    ),
                  ),
                ],
                if (imageWidgets.isNotEmpty) ...[
                  pw.SizedBox(height: 8),
                  pw.Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: imageWidgets,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DETAILED CARD ITEM WIDGET
  // ==========================================

  static pw.Widget _buildDetailedCardItem({
    required ReportItem item,
    required int index,
    required PdfExportConfig config,
    required Map<String, pw.MemoryImage?> loadedImages,
    required PdfColor primaryColor,
    required PdfColor lightBg,
  }) {
    // Large photos: 2 per row
    final double photoWidth = 265;
    final double photoHeight = 165;

    final List<pw.Widget> photoWidgets = [];
    for (final path in item.imagePaths) {
      final img = loadedImages[path];
      if (img != null) {
        photoWidgets.add(
          pw.Container(
            width: photoWidth,
            height: photoHeight,
            margin: const pw.EdgeInsets.symmetric(vertical: 4),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
            ),
            child: pw.Image(img, fit: pw.BoxFit.cover),
          ),
        );
      }
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: pw.BoxDecoration(
              color: lightBg,
              border: pw.Border(bottom: pw.BorderSide(color: primaryColor, width: 0.6)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Row(
                    children: [
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: pw.BoxDecoration(
                          color: primaryColor,
                        ),
                        child: pw.Text(
                          'Item #$index',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 8),
                      pw.Expanded(
                        child: pw.Text(
                          item.location.isNotEmpty ? item.location : 'Lokasi tidak ditentukan',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 8),
                _buildStatusBadge(item.status),
              ],
            ),
          ),

          // Body
          pw.Padding(
            padding: const pw.EdgeInsets.all(12),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Uraian Pekerjaan:',
                  style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  item.job,
                  style: const pw.TextStyle(fontSize: 13),
                ),
                pw.SizedBox(height: 8),

                // Key Value Grid
                pw.Container(
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFF9FAFB),
                    border: pw.Border.all(color: PdfColors.grey200),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            _buildInfoText('Pelaksana', item.assignedTo ?? '-'),
                            _buildInfoText('Tanggal', _formatDate(item.date)),
                          ],
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            if (item.weatherCondition != null && item.weatherCondition!.isNotEmpty)
                              _buildInfoText('Cuaca', item.weatherCondition!),
                            if (item.equipmentUsed != null && item.equipmentUsed!.isNotEmpty)
                              _buildInfoText('Alat', item.equipmentUsed!),
                            if (item.materialsUsed != null && item.materialsUsed!.isNotEmpty)
                              _buildInfoText('Material', item.materialsUsed!),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                if (config.showNotes && item.notes != null && item.notes!.isNotEmpty) ...[
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Catatan / Temuan:',
                    style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    item.notes!,
                    style: const pw.TextStyle(fontSize: 11.5, color: PdfColors.grey900),
                  ),
                ],

                if (photoWidgets.isNotEmpty) ...[
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'Dokumentasi Foto:',
                    style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: primaryColor),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: photoWidgets,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // EXECUTIVE CARD ITEM WIDGET
  // ==========================================

  static pw.Widget _buildExecutiveCardItem({
    required ReportItem item,
    required int index,
    required PdfExportConfig config,
    required Map<String, pw.MemoryImage?> loadedImages,
    required PdfColor primaryColor,
    required PdfColor lightBg,
  }) {
    final List<pw.Widget> thumbs = [];
    for (final path in item.imagePaths) {
      final img = loadedImages[path];
      if (img != null) {
        thumbs.add(
          pw.Container(
            width: 140,
            height: 105,
            margin: const pw.EdgeInsets.only(right: 8, bottom: 6),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
            ),
            child: pw.Image(img, fit: pw.BoxFit.cover),
          ),
        );
      }
    }

    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: pw.BoxDecoration(
              color: lightBg,
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Text(
                    '#$index • ${item.location.isNotEmpty ? item.location : 'Aktivitas Lapangan'}',
                    style: pw.TextStyle(
                      fontSize: 11.5,
                      fontWeight: pw.FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                _buildStatusBadge(item.status),
              ],
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.all(10),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  item.job,
                  style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                ),
                if (config.showNotes && item.notes != null && item.notes!.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Catatan: ${item.notes}',
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey800),
                  ),
                ],
                if (item.issuesEncountered != null && item.issuesEncountered!.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Kendala: ${item.issuesEncountered}',
                    style: const pw.TextStyle(fontSize: 11, color: PdfColors.red700),
                  ),
                ],
                if (thumbs.isNotEmpty) ...[
                  pw.SizedBox(height: 8),
                  pw.Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: thumbs,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HELPER WIDGETS & UTILITIES
  // ==========================================

  static pw.Widget _buildTableCell(
    String text, {
    bool isHeader = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 9.5,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColors.white : PdfColors.black,
        ),
      ),
    );
  }

  static pw.Widget _buildInfoText(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$label: ',
              style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
            ),
            pw.TextSpan(
              text: value,
              style: const pw.TextStyle(fontSize: 10.5, color: PdfColors.black),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildStatusBadge(ProgressStatus status) {
    PdfColor bgColor;
    PdfColor textColor = PdfColors.white;

    switch (status) {
      case ProgressStatus.done:
        bgColor = PdfColors.green700;
        break;
      case ProgressStatus.berlanjut:
        bgColor = PdfColors.blue700;
        break;
      case ProgressStatus.reschedule:
        bgColor = PdfColor.fromInt(0xFFD97706);
        break;
      case ProgressStatus.cancel:
        bgColor = PdfColors.red700;
        break;
    }

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: pw.BoxDecoration(
        color: bgColor,
      ),
      child: pw.Text(
        status.displayName,
        style: pw.TextStyle(
          color: textColor,
          fontSize: 10.5,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  /// Safely load an image from Data URL, URL, or local path
  static Future<pw.MemoryImage?> _loadPdfImage(String path) async {
    try {
      if (path.isEmpty) return null;

      Uint8List? bytes;
      if (path.startsWith('data:')) {
        final commaIndex = path.indexOf(',');
        final base64String = commaIndex != -1 ? path.substring(commaIndex + 1) : path;
        bytes = base64Decode(base64String);
      } else if (path.startsWith('http://') ||
          path.startsWith('https://') ||
          path.startsWith('blob:')) {
        final response = await http.get(Uri.parse(path)).timeout(const Duration(seconds: 8));
        if (response.statusCode == 200) {
          bytes = response.bodyBytes;
        }
      } else if (!kIsWeb) {
        final file = io.File(path);
        if (await file.exists()) {
          bytes = await file.readAsBytes();
        }
      }

      if (bytes != null && bytes.isNotEmpty) {
        return pw.MemoryImage(bytes);
      }
      return null;
    } catch (e) {
      developer.log('PdfService: Failed to load image $path: $e');
      return null;
    }
  }

  static String _formatDate(DateTime date) {
    return DateFormat('dd MMMM yyyy', 'id_ID').format(date);
  }

  static String _formatDateForFilename(DateTime date) {
    return DateFormat('yyyyMMdd').format(date);
  }
}
