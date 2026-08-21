import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/screens/pdf_export_screen.dart';
import 'package:report_tares/screens/report_detail_page.dart';
import 'package:report_tares/services/sample_data.dart';
import 'package:report_tares/services/storage_service.dart';
import 'package:report_tares/widgets/add_report_dialog.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<DailyReportEntry> _allReports = [];
  List<DailyReportEntry> _filteredReports = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedFilter = 'Semua'; // 'Semua', 'Minggu Ini', 'Bulan Ini'

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      final reports = await StorageService.getDailyReports();
      if (reports.isEmpty) {
        // Initialize sample data on first run
        await SampleDataService.initializeSampleData();
        final loadedAgain = await StorageService.getDailyReports();
        if (mounted) {
          setState(() {
            _allReports = loadedAgain;
            _applyFilters();
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _allReports = reports;
            _applyFilters();
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _allReports = [];
          _filteredReports = [];
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    final now = DateTime.now();
    List<DailyReportEntry> list = List.from(_allReports);

    // Apply date filter
    if (_selectedFilter == 'Minggu Ini') {
      final oneWeekAgo = now.subtract(const Duration(days: 7));
      list = list.where((r) => r.createdDate.isAfter(oneWeekAgo)).toList();
    } else if (_selectedFilter == 'Bulan Ini') {
      list = list.where((r) =>
          r.createdDate.year == now.year && r.createdDate.month == now.month).toList();
    }

    // Apply search query
    if (_searchQuery.trim().isNotEmpty) {
      final query = _searchQuery.toLowerCase().trim();
      list = list.where((r) {
        final titleMatch = r.title.toLowerCase().contains(query);
        final reportPicMatch = r.pic?.toLowerCase().contains(query) ?? false;
        final picMatch = r.reportItems.any((item) =>
            item.assignedTo?.toLowerCase().contains(query) ?? false);
        return titleMatch || reportPicMatch || picMatch;
      }).toList();
    }

    _filteredReports = list;
  }

  Future<void> _showAddReportDialog({DailyReportEntry? reportToEdit}) async {
    final selectedDate = reportToEdit?.createdDate ?? DateTime.now();

    String existingPic = (reportToEdit?.pic != null && reportToEdit!.pic!.isNotEmpty)
        ? reportToEdit.pic!
        : (reportToEdit != null && reportToEdit.reportItems.isNotEmpty
            ? (reportToEdit.reportItems.first.assignedTo ?? '')
            : '');

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AddReportDialog(
        initialTitle: reportToEdit?.title ?? '',
        initialPIC: existingPic,
        initialDate: selectedDate,
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      final title = result['title'] as String;
      final date = result['date'] as DateTime;
      final pic = result['pic'] as String? ?? '';

      if (reportToEdit != null) {
        // Update existing report
        final updatedReport = reportToEdit.copyWith(
          title: title,
          createdDate: date,
          pic: pic,
          reportItems: reportToEdit.reportItems.map((item) {
            return item.copyWith(assignedTo: pic);
          }).toList(),
        );
        await StorageService.updateDailyReport(updatedReport);
      } else {
        // Create new report with PIC directly saved
        final newReport = DailyReportEntry(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: title,
          createdDate: date,
          pic: pic,
          reportItems: [],
        );
        await StorageService.addDailyReport(newReport);
      }
      await _loadReports();
    }
  }

  Future<void> _confirmDeleteReport(String reportId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Laporan'),
        content: const Text('Apakah Anda yakin ingin menghapus seluruh laporan harian ini?'),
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
      await StorageService.deleteDailyReport(reportId);
      await _loadReports();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan berhasil dihapus'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _openPdfTemplateExport(DailyReportEntry report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PdfExportScreen(report: report),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.assignment_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Daily Report',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'sample_data') {
                await SampleDataService.forceReloadSampleData();
                await _loadReports();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Data contoh berhasil dimuat ulang!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'sample_data',
                child: Row(
                  children: [
                    Icon(Icons.refresh_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Muat Data Contoh'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadReports,
              child: Column(
                children: [
                  // Search & Filter Header
                  _buildSearchAndFilterBar(theme),

                  // Reports List or Empty State
                  Expanded(
                    child: _filteredReports.isEmpty
                        ? _buildEmptyState(theme)
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: _filteredReports.length,
                            itemBuilder: (context, index) {
                              final report = _filteredReports[index];
                              return _buildReportCard(report, theme);
                            },
                          ),
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddReportDialog(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Buat Laporan'),
      ),
    );
  }

  Widget _buildSearchAndFilterBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          // Search TextField
          TextField(
            decoration: InputDecoration(
              hintText: 'Cari proyek, judul, atau nama PIC...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        setState(() {
                          _searchQuery = '';
                          _applyFilters();
                        });
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
              ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              isDense: true,
            ),
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
                _applyFilters();
              });
            },
          ),
          const SizedBox(height: 8),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Semua', 'Minggu Ini', 'Bulan Ini'].map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(filter, style: const TextStyle(fontSize: 12)),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _selectedFilter = filter;
                          _applyFilters();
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

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_late_outlined,
              size: 72,
              color: theme.colorScheme.primary.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty ? 'Laporan Tidak Ditemukan' : 'Belum Ada Laporan',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Tidak ada laporan yang cocok dengan kata kunci "$_searchQuery".'
                  : 'Mulai buat laporan harian baru atau muat data contoh untuk eksplorasi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_searchQuery.isEmpty) ...[
                  OutlinedButton.icon(
                    onPressed: () async {
                      await SampleDataService.forceReloadSampleData();
                      await _loadReports();
                    },
                    icon: const Icon(Icons.dataset_outlined, size: 18),
                    label: const Text('Muat Data Contoh'),
                  ),
                  const SizedBox(width: 12),
                ],
                ElevatedButton.icon(
                  onPressed: () => _showAddReportDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Buat Laporan Baru'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(DailyReportEntry report, ThemeData theme) {
    final picName = (report.pic != null && report.pic!.isNotEmpty)
        ? report.pic!
        : (report.reportItems.isNotEmpty &&
                report.reportItems.first.assignedTo != null &&
                report.reportItems.first.assignedTo!.isNotEmpty
            ? report.reportItems.first.assignedTo!
            : 'Belum Ditentukan');

    // Count photos
    int photoCount = 0;
    for (final item in report.reportItems) {
      photoCount += item.imagePaths.length;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final updated = await Navigator.push<DailyReportEntry>(
            context,
            MaterialPageRoute(
              builder: (context) => ReportDetailPage(report: report),
            ),
          );
          if (updated != null && mounted) {
            await StorageService.updateDailyReport(updated);
            await _loadReports();
          } else {
            await _loadReports();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Avatar/Icon + Title + Popup Menu
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        report.title.isNotEmpty ? report.title.substring(0, 1).toUpperCase() : 'L',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.person_outline_rounded, size: 14, color: Colors.grey[700]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                picName,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[800],
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 20),
                    padding: EdgeInsets.zero,
                    onSelected: (value) async {
                      if (value == 'pdf') {
                        _openPdfTemplateExport(report);
                      } else if (value == 'edit') {
                        await _showAddReportDialog(reportToEdit: report);
                      } else if (value == 'delete') {
                        await _confirmDeleteReport(report.id);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'pdf',
                        child: Row(
                          children: [
                            Icon(Icons.picture_as_pdf_rounded, size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Ekspor / Template PDF'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 8),
                            Text('Edit Judul / PIC'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, size: 18, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Hapus', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),

              // Bottom Row: Date, Items Count, Photos Count
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.calendar_today_rounded, size: 13, color: Colors.grey[600]),
                      const SizedBox(width: 5),
                      Text(
                        DateFormat('dd MMM yyyy', 'id_ID').format(report.createdDate),
                        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${report.reportItems.length} Item',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      if (photoCount > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.photo_outlined, size: 12, color: Colors.orange),
                              const SizedBox(width: 3),
                              Text(
                                '$photoCount Foto',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
