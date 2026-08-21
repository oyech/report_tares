import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/report_item.dart' as report_item;
import 'package:report_tares/services/storage_service.dart';

class SampleDataService {
  static List<DailyReportEntry> getSampleReports() {
    final now = DateTime.now();

    return [
      DailyReportEntry(
        id: '1',
        title: 'Proyek Pembangunan Gedung Bertingkat Tower A',
        createdDate: now,
        pic: 'Ahmad Fauzi (Site Engineer)',
        reportItems: [
          report_item.ReportItem(
            id: '101',
            date: now,
            location: 'Lantai 3 - Zona Barat',
            job: 'Pengecoran plat lantai dan balok struktur beton K-350',
            description: 'Pengecoran plat lantai dan balok struktur beton K-350',
            status: report_item.ProgressStatus.done,
            assignedTo: 'Ahmad Fauzi (Site Engineer)',
            weatherCondition: 'Cerah',
            equipmentUsed: 'Concrete Pump 1 Unit, Truck Mixer 6 Unit, Vibrator 2 Unit',
            materialsUsed: 'Beton Ready Mix K-350 slump 12±2 cm volume 42 m³',
            notes: 'Pengecoran selesai pukul 16:30 WIB dengan hasil slump test memenuhi spesifikasi teknis.',
            imagePaths: const [
              'https://images.unsplash.com/photo-1541888946425-d0fbb18086f6?w=600&q=80',
              'https://images.unsplash.com/photo-1504307651254-35680f356dfd?w=600&q=80',
            ],
          ),
          report_item.ReportItem(
            id: '102',
            date: now,
            location: 'Lantai 4 - Area Core Lift',
            job: 'Fabrikasi dan perakitan pembesian dinding shear wall',
            description: 'Fabrikasi dan perakitan pembesian dinding shear wall',
            status: report_item.ProgressStatus.berlanjut,
            assignedTo: 'Ahmad Fauzi (Site Engineer)',
            weatherCondition: 'Cerah',
            equipmentUsed: 'Bar Bender, Bar Cutter, Tower Crane 1 Unit',
            materialsUsed: 'Besi Ulir D16 dan D19 SNI',
            notes: 'Progres perakitan pembesian mencapai 70%. Dilanjutkan besok pagi sebelum inspeksi konsultan.',
            imagePaths: const [
              'https://images.unsplash.com/photo-1590381105924-c72589b9ef3f?w=600&q=80',
            ],
          ),
          report_item.ReportItem(
            id: '103',
            date: now,
            location: 'Lantai 5 - Kolom Struktur',
            job: 'Pemasangan bekisting kolom lantai 5',
            description: 'Pemasangan bekisting kolom lantai 5',
            status: report_item.ProgressStatus.reschedule,
            assignedTo: 'Ahmad Fauzi (Site Engineer)',
            weatherCondition: 'Hujan Deras',
            equipmentUsed: 'Scaffolding, Crane',
            notes: 'Ditunda ke besok pagi karena cuaca hujan deras demi keselamatan kerja.',
            imagePaths: const [],
          ),
        ],
      ),
      DailyReportEntry(
        id: '2',
        title: 'Pemeliharaan dan Rekonstruksi Jalan Nasional STA 15+200',
        createdDate: now.subtract(const Duration(days: 1)),
        pic: 'Budi Santoso (Pelaksana Jalan)',
        reportItems: [
          report_item.ReportItem(
            id: '201',
            date: now.subtract(const Duration(days: 1)),
            location: 'Ruas Jalan Utama Jalur Kiri STA 15+200 s/d 15+650',
            job: 'Penghamparan aspal AC-WC (Wearing Course) tebal 4 cm',
            description: 'Penghamparan aspal AC-WC tebal 4 cm',
            status: report_item.ProgressStatus.done,
            assignedTo: 'Budi Santoso (Pelaksana Jalan)',
            weatherCondition: 'Cerah Berawan',
            equipmentUsed: 'Asphalt Finisher 1 Unit, Tandem Roller 1 Unit, PTR 1 Unit',
            materialsUsed: 'Campuran Aspal Panas AC-WC 85 Ton',
            notes: 'Suhu pemadatan awal 145°C. Kepadatan dan elevasi permukaan sesuai toleransi.',
            imagePaths: const [
              'https://images.unsplash.com/photo-1578575437130-527eed3abbec?w=600&q=80',
            ],
          ),
          report_item.ReportItem(
            id: '202',
            date: now.subtract(const Duration(days: 1)),
            location: 'STA 15+700 - Saluran Drainase',
            job: 'Galian tanah untuk pemasangan U-Ditch 60x60',
            description: 'Galian tanah untuk pemasangan U-Ditch 60x60',
            status: report_item.ProgressStatus.cancel,
            assignedTo: 'Budi Santoso (Pelaksana Jalan)',
            weatherCondition: 'Cerah',
            notes: 'Dibatalkan karena perubahan trase saluran oleh dinas terkait.',
            imagePaths: const [],
          ),
        ],
      ),
      DailyReportEntry(
        id: '3',
        title: 'Inspeksi & Uji Beban Jembatan Sungai Brantas',
        createdDate: now.subtract(const Duration(days: 2)),
        pic: 'Hendro Prasetyo (Quality Control)',
        reportItems: [
          report_item.ReportItem(
            id: '301',
            date: now.subtract(const Duration(days: 2)),
            location: 'Bentang Utama Pilar 2 & 3',
            job: 'Pemeriksaan visual retak rambut dan defleksi girder baja',
            description: 'Pemeriksaan visual retak rambut dan defleksi girder baja',
            status: report_item.ProgressStatus.done,
            assignedTo: 'Hendro Prasetyo (Quality Control)',
            weatherCondition: 'Mendung',
            equipmentUsed: 'Total Station, Ultrasonic Pulse Velocity (UPV), Drone Inspeksi',
            notes: 'Ditemukan retak mikro non-struktural pada abutment timur, direkomendasikan grouting semen polimer.',
            imagePaths: const [
              'https://images.unsplash.com/photo-1545324418-cc1a3fa10c00?w=600&q=80',
            ],
          ),
        ],
      ),
    ];
  }

  static Future<void> initializeSampleData() async {
    final sampleReports = getSampleReports();
    final existing = await StorageService.getDailyReports();
    if (existing.isEmpty) {
      for (final report in sampleReports) {
        await StorageService.addDailyReport(report);
      }
    }
  }

  static Future<void> forceReloadSampleData() async {
    final sampleReports = getSampleReports();
    await StorageService.saveDailyReports(sampleReports);
  }
}

