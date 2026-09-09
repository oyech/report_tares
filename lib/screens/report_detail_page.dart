import 'package:report_tares/utils/report_time.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/report_item.dart';
import 'package:report_tares/screens/pdf_export_screen.dart';
import 'package:report_tares/services/storage_service.dart';
import 'package:report_tares/widgets/add_report_dialog.dart';
import 'package:report_tares/widgets/add_report_item_dialog.dart';
import 'package:report_tares/widgets/app_image.dart';

class ReportDetailPage extends StatefulWidget {
  final DailyReportEntry report;

  const ReportDetailPage({super.key, required this.report});

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  late DailyReportEntry _report;

  @override
  void initState() {
    super.initState();
    _report = widget.report;
  }

  String get _picName {
    // Always prioritize the report's PIC field
    if (_report.pic != null && _report.pic!.isNotEmpty) {
      return _report.pic!;
    }
    // Fallback to first item's assignedTo if report PIC is empty
    if (_report.reportItems.isNotEmpty &&
        _report.reportItems.first.assignedTo != null &&
        _report.reportItems.first.assignedTo!.isNotEmpty) {
      return _report.reportItems.first.assignedTo!;
    }
    return 'Belum Ditentukan'; // Default fallback
  }

  Future<void> _saveReportChanges(DailyReportEntry updatedReport) async {
    setState(() {
      _report = updatedReport;
    });
    await StorageService.updateDailyReport(updatedReport);
  }

  Future<void> _showEditReportDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AddReportDialog(
        initialTitle: _report.title,
        initialPIC: _picName == 'Belum Ditentukan' ? '' : _picName,
        initialDate: _report.createdDate,
      ),
    );

    if (result != null && mounted) {
      final newTitle = result['title'] as String;
      final newDate = result['date'] as DateTime;
      final newPic = result['pic'] as String?; // nullable fix

      final updatedItems = _report.reportItems.map((item) {
        return item.copyWith(assignedTo: newPic);
      }).toList();

      var updated = _report.copyWith(
        title: newTitle,
        createdDate: newDate,
        pic: newPic,
      );

      updated = updated.copyWith(reportItems: updatedItems);
      await _saveReportChanges(updated);
    }
  }

  Future<void> _showAddItemDialog(
      {ReportItem? itemToEdit, int? editIndex}) async {
    final result = await showDialog<ReportItem>(
      context: context,
      builder: (context) => AddReportItemDialog(
        initialItem: itemToEdit,
        pic: _picName,
      ),
    );

    if (result != null && mounted) {
      final List<ReportItem> updatedItems = List.from(_report.reportItems);

      if (editIndex != null &&
          editIndex >= 0 &&
          editIndex < updatedItems.length) {
        // Edit existing item
        updatedItems[editIndex] = result;
      } else {
        // Add new item
        updatedItems.add(result);
      }

      // Always sync report PIC with item assignedTo to ensure consistency
      String reportPic = _report.pic ?? '';
      if (reportPic.isEmpty && updatedItems.isNotEmpty) {
        // If report PIC is empty, use the first item's assignedTo
        reportPic = updatedItems.first.assignedTo ?? '';
      }

      // Update report with items and ensure PIC is set
      final updated = _report.copyWith(
        reportItems: updatedItems,
        pic: reportPic.isEmpty ? null : reportPic,
      );

      await _saveReportChanges(updated);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(itemToEdit != null
                ? 'Item berhasil diperbarui'
                : 'Item berhasil ditambahkan'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteItem(int index) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Item'),
        content: const Text(
            'Apakah Anda yakin ingin menghapus item pekerjaan ini beserta fotonya?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (shouldDelete == true && mounted) {
      final List<ReportItem> updatedItems = List.from(_report.reportItems);
      updatedItems.removeAt(index);
      final updated = _report.copyWith(reportItems: updatedItems);
      await _saveReportChanges(updated);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Item berhasil dihapus'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openPdfTemplateExport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PdfExportScreen(report: _report),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pop(_report);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 48,
          title: Text(
            _report.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              tooltip: 'Edit Judul & PIC',
              onPressed: _showEditReportDialog,
            ),
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
              tooltip: 'Pilih Template & Ekspor PDF',
              onPressed: _openPdfTemplateExport,
            ),
          ],
        ),
        body: Column(
          children: [
            // Top Summary Card
            _buildReportHeaderCard(theme),

            // Item List
            Expanded(
              child: _report.reportItems.isEmpty
                  ? _buildEmptyItemState(theme)
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      itemCount: _report.reportItems.length,
                      itemBuilder: (context, index) {
                        final item = _report.reportItems[index];
                        return _buildItemCard(item, index, theme);
                      },
                    ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showAddItemDialog(),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Tambah Item & Foto'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _openPdfTemplateExport,
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    label: const Text('Cetak / PDF'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportHeaderCard(ThemeData theme) {
    int doneCount = 0;
    int berlanjutCount = 0;
    int rescheduleCount = 0;
    int cancelCount = 0;

    for (final item in _report.reportItems) {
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

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_today_rounded,
                      size: 14, color: theme.colorScheme.primary),
                  const SizedBox(width: 5),
                  Text(
                    DateFormat('EEEE, dd MMMM yyyy', 'id_ID')
                        .format(ReportTime.wibDateOnly(_report.createdDate)),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_report.reportItems.length} Item',
                  style: TextStyle(
                    color: theme.colorScheme.onPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.person_rounded,
                  size: 14,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'PIC: ${formatPicNames(_picName)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          // Mini KPI chips
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              _buildMiniChip('Done: $doneCount', Colors.green),
              _buildMiniChip('Berlanjut: $berlanjutCount', Colors.blue),
              _buildMiniChip('Reschedule: $rescheduleCount', Colors.orange),
              _buildMiniChip('Cancel: $cancelCount', Colors.red),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style:
            TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Widget _buildEmptyItemState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.post_add_rounded,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum Ada Item Pekerjaan',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tekan tombol di bawah untuk menambahkan foto dan detail aktivitas pekerjaan.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _showAddItemDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Item Pertama'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(ReportItem item, int index, ThemeData theme) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.primary.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.location_on,
                            size: 14, color: theme.colorScheme.primary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            item.location.isEmpty
                                ? 'Lokasi belum ditentukan'
                                : item.location,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: item.location.isEmpty
                                  ? theme.colorScheme.onSurfaceVariant
                                  : theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 18),
                    padding: EdgeInsets.zero,
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showAddItemDialog(itemToEdit: item, editIndex: index);
                      } else if (val == 'delete') {
                        _confirmDeleteItem(index);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 8),
                            Text('Edit Item'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline,
                                size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Hapus', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.description_outlined,
                          size: 14, color: theme.colorScheme.primary),
                      const SizedBox(width: 5),
                      Text(
                        'Pekerjaan',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    item.job,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: item.status.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: item.status.color.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      item.status.displayName,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: item.status.color,
                      ),
                    ),
                  ),
                  if ((item.weatherCondition != null &&
                          item.weatherCondition!.isNotEmpty) ||
                      (item.equipmentUsed != null &&
                          item.equipmentUsed!.isNotEmpty)) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (item.weatherCondition != null &&
                            item.weatherCondition!.isNotEmpty)
                          _buildMetaChip(
                              Icons.wb_sunny_outlined, item.weatherCondition!),
                        if (item.equipmentUsed != null &&
                            item.equipmentUsed!.isNotEmpty)
                          _buildMetaChip(
                              Icons.handyman_outlined, item.equipmentUsed!),
                      ],
                    ),
                  ],
                  if (item.notes != null && item.notes!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.note_outlined,
                              size: 14, color: Colors.grey),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.notes!,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Photo Gallery Grid
            if (item.imagePaths.isNotEmpty) ...[
              const SizedBox(height: 10),
              _buildImageGrid(item.imagePaths),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.grey[700]),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 10.5, color: Colors.grey[800]),
          ),
        ],
      ),
    );
  }

  Widget _buildImageGrid(List<String> imagePaths) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.colorScheme.secondary.withValues(alpha: 0.38),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.photo_library_outlined,
                      size: 14, color: theme.colorScheme.secondary),
                  const SizedBox(width: 5),
                  Text(
                    'Foto Dokumentasi (${imagePaths.length})',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.secondary,
                    ),
                  ),
                ],
              ),
              const Text(
                'Ketuk untuk memperbesar',
                style: TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(imagePaths.length, (index) {
              return GestureDetector(
                onTap: () => _openFullScreenImage(imagePaths, index),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: AppImage(
                    path: imagePaths[index],
                    width: 82,
                    height: 62,
                    fit: BoxFit.cover,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _openFullScreenImage(List<String> imagePaths, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenImageViewer(
          imagePaths: imagePaths,
          initialIndex: initialIndex,
        ),
      ),
    );
  }
}

class FullScreenImageViewer extends StatefulWidget {
  final List<String> imagePaths;
  final int initialIndex;

  const FullScreenImageViewer({
    super.key,
    required this.imagePaths,
    this.initialIndex = 0,
  });

  @override
  State<FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<FullScreenImageViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          'Foto ${_currentIndex + 1} dari ${widget.imagePaths.length}',
          style: const TextStyle(fontSize: 16),
        ),
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.imagePaths.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final imagePath = widget.imagePaths[index];
              return Center(
                child: InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: AppImage(
                    path: imagePath,
                    fit: BoxFit.contain,
                  ),
                ),
              );
            },
          ),
          if (widget.imagePaths.length > 1)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.imagePaths.length,
                  (index) => Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _currentIndex == index
                          ? Colors.white
                          : Colors.white38,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
