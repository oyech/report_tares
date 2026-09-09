import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/pdf_template_config.dart';
import 'package:report_tares/models/report_item.dart';
import 'package:report_tares/services/pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Initialize locale data for date formatting
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('ProgressStatus Tests', () {
    test('Only 4 progress statuses exist', () {
      expect(ProgressStatus.values.length, 4);
      expect(ProgressStatus.values, [
        ProgressStatus.done,
        ProgressStatus.berlanjut,
        ProgressStatus.reschedule,
        ProgressStatus.cancel,
      ]);
    });

    test('ProgressStatus display names', () {
      expect(ProgressStatus.done.displayName, 'Done');
      expect(ProgressStatus.berlanjut.displayName, 'Berlanjut');
      expect(ProgressStatus.reschedule.displayName, 'Reschedule');
      expect(ProgressStatus.cancel.displayName, 'Cancel');
    });

    test('ProgressStatus JSON parsing backward compatibility', () {
      final itemDone = ReportItem.fromJson({'id': '1', 'status': 'completed'});
      expect(itemDone.status, ProgressStatus.done);

      final itemInProgress =
          ReportItem.fromJson({'id': '2', 'status': 'inProgress'});
      expect(itemInProgress.status, ProgressStatus.berlanjut);

      final itemPending = ReportItem.fromJson({'id': '3', 'status': 'pending'});
      expect(itemPending.status, ProgressStatus.reschedule);

      final itemCancelled =
          ReportItem.fromJson({'id': '4', 'status': 'cancelled'});
      expect(itemCancelled.status, ProgressStatus.cancel);

      final itemReschedule =
          ReportItem.fromJson({'id': '5', 'status': 'reschedule'});
      expect(itemReschedule.status, ProgressStatus.reschedule);
    });
  });

  group('PDF Template Generation Tests', () {
    test('Grid Kompak defaults to four photos per row', () {
      expect(PdfExportConfig().photosPerRow, 4);
    });

    final testReport = DailyReportEntry(
      id: 'pdf-test',
      title: 'Tower A',
      createdDate: DateTime(2026, 1, 1),
      pic: 'Budi Test',
      reportItems: [
        ReportItem(
          id: 'item-test',
          date: DateTime(2026, 1, 1),
          location: 'Lantai 1',
          job: 'Pemeriksaan pekerjaan',
          description: 'Pemeriksaan pekerjaan',
          status: ProgressStatus.done,
          assignedTo: 'Budi Test',
          imagePaths: const [],
        ),
      ],
    );

    for (final templateType in PdfTemplateType.values) {
      test('Generates PDF successfully for template: ${templateType.title}',
          () async {
        final config = PdfExportConfig(
          template: templateType,
          accentColor: PdfAccentColor.navyBlue,
          companyName: 'PT. TEST INDONESIA',
          projectName: testReport.title,
          inspectorName: 'Budi Test',
          includeSignatures: false,
          showNotes: true,
          showWeatherAndEquip: true,
          photosPerRow: 3,
        );

        final bytes = await PdfService.generatePdfBytes(
          report: testReport,
          config: config,
        );

        expect(bytes, isNotNull);
        expect(bytes.isNotEmpty, isTrue);
      });
    }

    test('Generates PDF with items having long locations, notes, and no photos',
        () async {
      final customReport = DailyReportEntry(
        id: '999',
        title:
            'Proyek Uji Validasi Template Sangat Panjang Sekali Sekali Sekali',
        createdDate: DateTime.now(),
        reportItems: [
          ReportItem(
            id: 'item-1',
            date: DateTime.fromMillisecondsSinceEpoch(0),
            location:
                'Lokasi Pekerjaan STA 120+500 s/d STA 125+900 Ruas Tol Trans Jawa Jalur B Arah Barat',
            job:
                'Uraian pekerjaan galian tanah berbatu dan pemasangan bore pile diameter 800mm',
            description:
                'Uraian pekerjaan galian tanah berbatu dan pemasangan bore pile diameter 800mm',
            status: ProgressStatus.berlanjut,
            imagePaths: [],
            notes:
                'Catatan penting mengenai kendala utilitas pipa gas di kedalaman 2 meter bawah tanah.',
            weatherCondition: 'Hujan Gerimis',
            equipmentUsed: 'Bore Pile Machine, Excavator PC200',
          ),
          ReportItem(
            id: 'item-2',
            date: DateTime.fromMillisecondsSinceEpoch(0),
            location: 'Zona C',
            job: 'Pekerjaan bekisting balok',
            description: 'Pekerjaan bekisting balok',
            status: ProgressStatus.reschedule,
            imagePaths: [],
          ),
          ReportItem(
            id: 'item-3',
            date: DateTime.fromMillisecondsSinceEpoch(0),
            location: 'Zona D',
            job: 'Pekerjaan finishing cat',
            description: 'Pekerjaan finishing cat',
            status: ProgressStatus.cancel,
            imagePaths: [],
          ),
        ],
      );

      for (final templateType in PdfTemplateType.values) {
        final config = PdfExportConfig(
          template: templateType,
          accentColor: PdfAccentColor.industrialAmber,
          companyName: 'PT. MAJU BERSAMA',
          includeSignatures: false,
        );

        final bytes = await PdfService.generatePdfBytes(
          report: customReport,
          config: config,
        );

        expect(bytes.length, greaterThan(100));
      }
    });
  });
}
