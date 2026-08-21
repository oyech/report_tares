import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/pdf_template_config.dart';
import 'package:report_tares/services/pdf_service.dart';

class PdfExportScreen extends StatefulWidget {
  final DailyReportEntry report;

  const PdfExportScreen({
    super.key,
    required this.report,
  });

  @override
  State<PdfExportScreen> createState() => _PdfExportScreenState();
}

class _PdfExportScreenState extends State<PdfExportScreen> {
  late PdfExportConfig _config;
  bool _showSettingsPanel = false;

  final _companyController = TextEditingController();
  final _inspectorController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final defaultPic = (widget.report.pic != null && widget.report.pic!.isNotEmpty)
        ? widget.report.pic!
        : (widget.report.reportItems.isNotEmpty &&
                widget.report.reportItems.first.assignedTo != null &&
                widget.report.reportItems.first.assignedTo!.isNotEmpty
            ? widget.report.reportItems.first.assignedTo!
            : 'Pelaksana Lapangan');

    _config = PdfExportConfig(
      template: PdfTemplateType.compactGrid,
      accentColor: PdfAccentColor.navyBlue,
      companyName: 'Taman Anggrek Residence',
      projectName: widget.report.title,
      inspectorName: defaultPic,
      includeSignatures: false,
      showNotes: true,
      showWeatherAndEquip: true,
      photosPerRow: 2,
    );

    _companyController.text = _config.companyName;
    _inspectorController.text = _config.inspectorName;
  }

  @override
  void dispose() {
    _companyController.dispose();
    _inspectorController.dispose();
    super.dispose();
  }

  void _updateConfig(void Function() updateFn) {
    setState(() {
      updateFn();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pratinjau & Template PDF',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.report.title,
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _showSettingsPanel ? Icons.tune : Icons.tune_outlined,
              color: _showSettingsPanel ? theme.colorScheme.primary : null,
            ),
            tooltip: 'Kustomisasi Laporan',
            onPressed: () {
              setState(() {
                _showSettingsPanel = !_showSettingsPanel;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Bagikan PDF',
            onPressed: () => PdfService.shareReport(
              report: widget.report,
              config: _config,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Template Selector Bar (Report & Run style)
          _buildTemplateSelectorBar(),

          // Expandable Settings Bar (if toggled)
          if (_showSettingsPanel) _buildSettingsDrawer(theme),

          // Main Live PDF Preview
          Expanded(
            child: PdfPreview(
              build: (format) => PdfService.generatePdfBytes(
                report: widget.report,
                config: _config,
              ),
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              loadingWidget: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text(
                      'Menyiapkan Pratinjau PDF...',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              pdfFileName:
                  '${widget.report.title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}.pdf',
            ),
          ),
        ],
      ),
    );
  }

  /// Horizontal template selector strip with badges and descriptions
  Widget _buildTemplateSelectorBar() {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PILIH TEMPLATE PDF',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                  color: theme.colorScheme.primary,
                ),
              ),
              Text(
                _config.template.description,
                style: TextStyle(
                  fontSize: 10,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: PdfTemplateType.values.map((type) {
                final isSelected = _config.template == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(
                      type.icon,
                      size: 16,
                      color: isSelected
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.primary,
                    ),
                    label: Text(
                      type.title,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: theme.colorScheme.primary,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurface,
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        _updateConfig(() {
                          _config = _config.copyWith(template: type);
                        });
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  /// Slide-down settings panel for color, metadata, layout, etc.
  Widget _buildSettingsDrawer(ThemeData theme) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 260),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        border: Border(
          bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2)),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Theme Accent Color
            const Text(
              'Warna Aksen Dokumen:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: PdfAccentColor.values.map((colorOption) {
                final isSelected = _config.accentColor == colorOption;
                return FilterChip(
                  avatar: CircleAvatar(
                    backgroundColor: colorOption.flutterColor,
                    radius: 8,
                  ),
                  label: Text(
                    colorOption.nameLabel,
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      _updateConfig(() {
                        _config = _config.copyWith(accentColor: colorOption);
                      });
                    }
                  },
                );
              }).toList(),
            ),
            const Divider(height: 20),

            // Company & PIC Inputs
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _companyController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Perusahaan / Kontraktor',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                    onChanged: (val) {
                      _updateConfig(() {
                        _config = _config.copyWith(companyName: val);
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _inspectorController,
                    decoration: const InputDecoration(
                      labelText: 'Nama PIC / Pelaksana',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                    onChanged: (val) {
                      _updateConfig(() {
                        _config = _config.copyWith(inspectorName: val);
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Photos per row for compact grid
            if (_config.template == PdfTemplateType.compactGrid) ...[
              DropdownButtonFormField<int>(
                initialValue: _config.photosPerRow,
                decoration: const InputDecoration(
                  labelText: 'Foto Per Baris',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('1 Foto Per Baris (Sangat Besar)')),
                  DropdownMenuItem(value: 2, child: Text('2 Foto Per Baris (Standar Mobile)')),
                  DropdownMenuItem(value: 3, child: Text('3 Foto Per Baris (Ringkas)')),
                  DropdownMenuItem(value: 4, child: Text('4 Foto Per Baris (Kompak)')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    _updateConfig(() {
                      _config = _config.copyWith(photosPerRow: val);
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
            ],

            const Divider(height: 16),

            // Checkbox Toggles
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _config.showNotes,
                      onChanged: (val) {
                        _updateConfig(() {
                          _config = _config.copyWith(showNotes: val ?? true);
                        });
                      },
                    ),
                    const Text('Tampilkan Catatan', style: TextStyle(fontSize: 12)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _config.showWeatherAndEquip,
                      onChanged: (val) {
                        _updateConfig(() {
                          _config = _config.copyWith(showWeatherAndEquip: val ?? true);
                        });
                      },
                    ),
                    const Text('Info Cuaca & Alat', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

