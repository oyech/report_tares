import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';

/// Jenis template PDF yang dapat dipilih oleh pengguna
enum PdfTemplateType {
  compactGrid,
  detailedCard,
  tableSummary,
  executiveModern,
}

extension PdfTemplateTypeExtension on PdfTemplateType {
  String get title {
    switch (this) {
      case PdfTemplateType.compactGrid:
        return 'Grid Kompak';
      case PdfTemplateType.detailedCard:
        return 'Detail Foto Besar';
      case PdfTemplateType.tableSummary:
        return 'Tabel Matriks';
      case PdfTemplateType.executiveModern:
        return 'Eksekutif Modern';
    }
  }

  String get description {
    switch (this) {
      case PdfTemplateType.compactGrid:
        return '2-4 foto per baris, ringkas, ideal untuk banyak dokumentasi.';
      case PdfTemplateType.detailedCard:
        return 'Foto besar dengan uraian detail, cuaca, alat, dan catatan lengkap.';
      case PdfTemplateType.tableSummary:
        return 'Format tabel matriks dengan status chip dan thumbnail foto.';
      case PdfTemplateType.executiveModern:
        return 'Desain korporat modern dengan statistik metrik dan kartu elegan.';
    }
  }

  IconData get icon {
    switch (this) {
      case PdfTemplateType.compactGrid:
        return Icons.grid_view_rounded;
      case PdfTemplateType.detailedCard:
        return Icons.view_agenda_rounded;
      case PdfTemplateType.tableSummary:
        return Icons.table_chart_rounded;
      case PdfTemplateType.executiveModern:
        return Icons.dashboard_customize_rounded;
    }
  }
}

/// Pilihan warna tema aksen pada dokumen PDF
enum PdfAccentColor {
  navyBlue,
  industrialAmber,
  forestEmerald,
  corporatePurple,
  slateDark,
}

extension PdfAccentColorExtension on PdfAccentColor {
  String get nameLabel {
    switch (this) {
      case PdfAccentColor.navyBlue:
        return 'Navy Blue';
      case PdfAccentColor.industrialAmber:
        return 'Amber Pro';
      case PdfAccentColor.forestEmerald:
        return 'Emerald';
      case PdfAccentColor.corporatePurple:
        return 'Purple';
      case PdfAccentColor.slateDark:
        return 'Slate Dark';
    }
  }

  Color get flutterColor {
    switch (this) {
      case PdfAccentColor.navyBlue:
        return const Color(0xFF1E3A8A);
      case PdfAccentColor.industrialAmber:
        return const Color(0xFFD97706);
      case PdfAccentColor.forestEmerald:
        return const Color(0xFF047857);
      case PdfAccentColor.corporatePurple:
        return const Color(0xFF6B21A8);
      case PdfAccentColor.slateDark:
        return const Color(0xFF334155);
    }
  }

  PdfColor get pdfColor {
    switch (this) {
      case PdfAccentColor.navyBlue:
        return PdfColor.fromInt(0xFF1E3A8A);
      case PdfAccentColor.industrialAmber:
        return PdfColor.fromInt(0xFFD97706);
      case PdfAccentColor.forestEmerald:
        return PdfColor.fromInt(0xFF047857);
      case PdfAccentColor.corporatePurple:
        return PdfColor.fromInt(0xFF6B21A8);
      case PdfAccentColor.slateDark:
        return PdfColor.fromInt(0xFF334155);
    }
  }

  PdfColor get lightPdfBgColor {
    switch (this) {
      case PdfAccentColor.navyBlue:
        return PdfColor.fromInt(0xFFEFF6FF);
      case PdfAccentColor.industrialAmber:
        return PdfColor.fromInt(0xFFFFFBEB);
      case PdfAccentColor.forestEmerald:
        return PdfColor.fromInt(0xFFECFDF5);
      case PdfAccentColor.corporatePurple:
        return PdfColor.fromInt(0xFFFAF5FF);
      case PdfAccentColor.slateDark:
        return PdfColor.fromInt(0xFFF1F5F9);
    }
  }
}

/// Konfigurasi lengkap sebelum PDF diekspor
class PdfExportConfig {
  PdfTemplateType template;
  PdfAccentColor accentColor;
  String companyName;
  String projectName;
  String inspectorName;
  String supervisorName;
  bool includeSignatures;
  bool showNotes;
  bool showWeatherAndEquip;
  int photosPerRow; // 2, 3, or 4 for grid templates

  PdfExportConfig({
    this.template = PdfTemplateType.compactGrid,
    this.accentColor = PdfAccentColor.navyBlue,
    this.companyName = 'Taman Anggrek Residence',
    this.projectName = '',
    this.inspectorName = '',
    this.supervisorName = '',
    this.includeSignatures = false,
    this.showNotes = true,
    this.showWeatherAndEquip = true,
    this.photosPerRow = 4,
  });

  PdfExportConfig copyWith({
    PdfTemplateType? template,
    PdfAccentColor? accentColor,
    String? companyName,
    String? projectName,
    String? inspectorName,
    String? supervisorName,
    bool? includeSignatures,
    bool? showNotes,
    bool? showWeatherAndEquip,
    int? photosPerRow,
  }) {
    return PdfExportConfig(
      template: template ?? this.template,
      accentColor: accentColor ?? this.accentColor,
      companyName: companyName ?? this.companyName,
      projectName: projectName ?? this.projectName,
      inspectorName: inspectorName ?? this.inspectorName,
      supervisorName: supervisorName ?? this.supervisorName,
      includeSignatures: includeSignatures ?? this.includeSignatures,
      showNotes: showNotes ?? this.showNotes,
      showWeatherAndEquip: showWeatherAndEquip ?? this.showWeatherAndEquip,
      photosPerRow: photosPerRow ?? this.photosPerRow,
    );
  }
}
