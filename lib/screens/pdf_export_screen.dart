import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/pdf_template_config.dart';
import 'package:report_tares/services/pdf_service.dart';
import 'package:report_tares/widgets/report_pdf_preview.dart';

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
  late Future<Uint8List> _document;
  bool _exporting = false;
  Timer? _textUpdateDebounce;

  void _generateDocument() {
    _document = PdfService.generatePdfBytes(
            report: widget.report, config: _config.copyWith())
        .timeout(const Duration(seconds: 90));
  }

  Future<void> _export({bool print = false}) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final bytes = await _document;
      final filename = PdfService.filenameForReport(widget.report);
      if (print) {
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: filename);
      } else {
        await Printing.sharePdf(bytes: bytes, filename: filename);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Ekspor PDF gagal: $error')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  final _companyController = TextEditingController();
  final _inspectorController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final rawDefaultPic =
        (widget.report.pic != null && widget.report.pic!.isNotEmpty)
            ? widget.report.pic!
            : (widget.report.reportItems.isNotEmpty &&
                    widget.report.reportItems.first.assignedTo != null &&
                    widget.report.reportItems.first.assignedTo!.isNotEmpty
                ? widget.report.reportItems.first.assignedTo!
                : 'Pelaksana Lapangan');
    final defaultPic = formatPicNames(rawDefaultPic);

    _config = PdfExportConfig(
      template: PdfTemplateType.compactGrid,
      accentColor: PdfAccentColor.navyBlue,
      companyName: 'Taman Anggrek Residence',
      projectName: widget.report.title,
      inspectorName: defaultPic,
      includeSignatures: false,
      showNotes: true,
      showWeatherAndEquip: true,
      photosPerRow: 4,
    );

    _companyController.text = _config.companyName;
    _inspectorController.text = _config.inspectorName;
    _generateDocument();
  }

  @override
  void dispose() {
    _textUpdateDebounce?.cancel();
    _companyController.dispose();
    _inspectorController.dispose();
    super.dispose();
  }

  void _updateConfig(void Function() updateFn) {
    setState(() {
      updateFn();
      _generateDocument();
    });
  }

  void _updateTextConfig(void Function() updateFn) {
    _textUpdateDebounce?.cancel();
    _textUpdateDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _updateConfig(updateFn);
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
              style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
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
            onPressed: _exporting ? null : () => _export(),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
          child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Wrap(alignment: WrapAlignment.end, spacing: 8, children: [
          OutlinedButton.icon(
              onPressed: _exporting ? null : () => _export(print: true),
              icon: const Icon(Icons.print_outlined),
              label: const Text('Cetak')),
          FilledButton.icon(
              onPressed: _exporting ? null : () => _export(),
              icon: const Icon(Icons.save_alt),
              label:
                  Text(_exporting ? 'Menyiapkan...' : 'Simpan / Bagikan PDF')),
        ]),
      )),
      body: Column(
        children: [
          // Template Selector Bar (Report & Run style)
          _buildTemplateSelectorBar(),

          // Expandable Settings Bar (if toggled)
          if (_showSettingsPanel) _buildSettingsDrawer(theme),

          // Main Live PDF Preview
          Expanded(
            child: ReportPdfPreview(
              document: _document,
              onRetry: () => setState(_generateDocument),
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
          Wrap(
            spacing: 12,
            runSpacing: 4,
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
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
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
                      _updateTextConfig(() {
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
                      _updateTextConfig(() {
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
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Foto Per Baris',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                      value: 1, child: Text('1 Foto Per Baris (Sangat Besar)')),
                  DropdownMenuItem(
                      value: 2,
                      child: Text('2 Foto Per Baris (Standar Mobile)')),
                  DropdownMenuItem(
                      value: 3, child: Text('3 Foto Per Baris (Ringkas)')),
                  DropdownMenuItem(
                      value: 4, child: Text('4 Foto Per Baris (Kompak)')),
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
                    const Text('Tampilkan Catatan',
                        style: TextStyle(fontSize: 12)),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _config.showWeatherAndEquip,
                      onChanged: (val) {
                        _updateConfig(() {
                          _config = _config.copyWith(
                              showWeatherAndEquip: val ?? true);
                        });
                      },
                    ),
                    const Text('Info Cuaca & Alat',
                        style: TextStyle(fontSize: 12)),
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
