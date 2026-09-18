import 'package:report_tares/utils/report_time.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logging/logging.dart';
import 'package:report_tares/models/daily_report.dart';
import 'package:report_tares/models/report_item.dart'
    show ProgressStatusExtension;
import 'package:report_tares/screens/pdf_export_screen.dart';
import 'package:report_tares/screens/report_detail_page.dart';
import 'package:report_tares/services/storage_service.dart';
import 'package:report_tares/services/auth_service.dart';
import 'package:report_tares/widgets/add_report_dialog.dart';
import 'package:report_tares/widgets/app_image.dart';
import 'package:report_tares/widgets/profile_dialog.dart';
import 'package:report_tares/screens/item_code_search_screen.dart';

class HomePage extends StatefulWidget {
  final VoidCallback? onToggleTheme;
  final VoidCallback? onSignedOut;

  const HomePage({super.key, this.onToggleTheme, this.onSignedOut});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<DailyReportEntry> _allReports = [];
  List<DailyReportEntry> _filteredReports = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedFilter = 'Semua'; // 'Semua', 'Minggu Ini', 'Bulan Ini'
  final _logger = Logger('HomePage');
  final _searchController = TextEditingController();
  final _dateFormat = DateFormat('dd MMM yyyy', 'id_ID');
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    _logger.info('Loading reports...');
    try {
      var reports = await StorageService.getLocalDailyReports();

      if (mounted) {
        setState(() {
          _allReports = reports;
          _applyFilters();
          _isLoading = false;
        });
      }

      // Local content is visible now; refresh remote data in the background.
      reports = await StorageService.getDailyReports();
      _logger.info('Received ${reports.length} reports after sync');

      if (mounted) {
        setState(() {
          _allReports = reports;
          _applyFilters();
        });
      }
    } catch (e) {
      _logger.severe('Error loading reports: $e');
      if (mounted && _isLoading) {
        setState(() {
          _allReports = [];
          _filteredReports = [];
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    final now = ReportTime.wibDateOnly(DateTime.now());
    List<DailyReportEntry> list = _allReports;

    // Area filter: if the user cannot view all reports, limit to their area
    if (AuthService.currentProfile?.canViewAllReports != true) {
      final userArea = AuthService.currentProfile?.areaKerja;
      if (userArea != null && userArea.isNotEmpty) {
        list = list.where((r) => r.title == userArea).toList();
      }
    }

    // Apply date filter
    if (_selectedFilter == 'Minggu Ini') {
      final oneWeekAgo = now.subtract(const Duration(days: 7));
      list = list
          .where((r) => ReportTime.wibDateOnly(r.createdDate).isAfter(oneWeekAgo))
          .toList();
    } else if (_selectedFilter == 'Bulan Ini') {
      list = list
          .where((r) =>
              ReportTime.wibDateOnly(r.createdDate).year == now.year &&
              ReportTime.wibDateOnly(r.createdDate).month == now.month)
          .toList();
    }

    // Apply search query
    if (_searchQuery.trim().isNotEmpty) {
      final query = _searchQuery.toLowerCase().trim();
      list = list.where((r) {
        final titleMatch = r.title.toLowerCase().contains(query);
        final reportPicMatch = r.pic?.toLowerCase().contains(query) ?? false;
        final picMatch = r.reportItems.any(
            (item) => item.assignedTo?.toLowerCase().contains(query) ?? false);
        return titleMatch || reportPicMatch || picMatch;
      }).toList();
    }

    _filteredReports = list;
  }

  Future<void> _showAddReportDialog({DailyReportEntry? reportToEdit}) async {
    final selectedDate = reportToEdit?.createdDate ?? DateTime.now();

    String existingPic =
        (reportToEdit?.pic != null && reportToEdit!.pic!.isNotEmpty)
            ? reportToEdit.pic!
            : (reportToEdit != null && reportToEdit.reportItems.isNotEmpty
                ? (reportToEdit.reportItems.first.assignedTo ?? '')
                : '');

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AddReportDialog(
        initialTitle:
            reportToEdit?.title ?? AuthService.currentProfile?.areaKerja ?? '',
        initialPIC: existingPic,
        initialDate: selectedDate,
        isEditing: reportToEdit != null,
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      final title = result['title'] as String;
      final date = result['date'] as DateTime?;
      final pic = result['pic'] as String?;

      // Ensure PIC is not empty string - convert to null if empty
      final finalPic =
          (pic != null && pic.trim().isNotEmpty) ? pic.trim() : null;

      if (reportToEdit != null) {
        // Update existing report - don't change createdDate
        final updatedReport = reportToEdit.copyWith(
          title: title,
          pic: finalPic,
          reportItems: reportToEdit.reportItems.map((item) {
            return item.copyWith(assignedTo: finalPic);
          }).toList(),
        );
        await StorageService.updateDailyReport(updatedReport);
      } else {
        // Create new report with PIC directly saved
        final newReport = DailyReportEntry(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: title,
          createdDate: date ?? DateTime.now(),
          pic: finalPic,
          reportItems: [],
        );
        _logger.info(
            'Creating new report: ${newReport.title}, PIC: ${newReport.pic}');
        await StorageService.addDailyReport(newReport);
        _logger.info('New report saved, reloading reports...');
      }
      await _loadReports();
    }
  }

  Future<void> _confirmDeleteReport(String reportId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Laporan'),
        content: const Text(
            'Apakah Anda yakin ingin menghapus seluruh laporan harian ini?'),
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
        title: const Text(
          'Report & TengGo',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Chip(
              avatar: const Icon(Icons.location_on_outlined, size: 16),
              label: Text(
                AuthService.currentProfile?.canViewAllReports == true
                    ? 'Semua Area'
                    : AuthService.currentProfile?.areaKerja ?? '',
              ),
            ),
          ),
          IconButton(
            onPressed: widget.onToggleTheme,
            tooltip: theme.brightness == Brightness.dark
                ? 'Gunakan tema terang'
                : 'Gunakan tema gelap',
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ItemCodeSearchScreen(),
                ),
              );
            },
            tooltip: 'Cari Kode Item',
            icon: const Icon(Icons.inventory_2_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Akun',
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (value) async {
              if (value == 'profile') {
                final changed = await showDialog<bool>(
                  context: context,
                  builder: (_) => const ProfileDialog(),
                );
                if (!context.mounted) return;
                if (changed == true) {
                  await _loadReports();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Profil berhasil diperbarui.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } else if (value == 'logout') {
                await AuthService.signOut();
                widget.onSignedOut?.call();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'profile',
                child: Row(children: [
                  const Icon(Icons.manage_accounts_outlined, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(AuthService.currentProfile?.name ?? 'Profil'),
                  ),
                ]),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(children: [
                  Icon(Icons.logout, size: 18),
                  SizedBox(width: 8),
                  Text('Keluar'),
                ]),
              ),
            ],
          ),
          const SizedBox(width: 6),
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Row(children: [
                      Text('Laporan harian',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text('${_filteredReports.length} laporan',
                          style: theme.textTheme.bodySmall),
                    ]),
                  ),

                  // Reports List or Empty State
                  Expanded(
                    child: _filteredReports.isEmpty
                        ? _buildEmptyState(theme)
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                            itemCount: _filteredReports.length,
                            itemBuilder: (context, index) {
                              final report = _filteredReports[index];
                              return _buildReportListItem(report, theme);
                            },
                          ),
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddReportDialog(),
        tooltip: 'Buat Laporan',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildSearchAndFilterBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: theme.colorScheme.surface,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.grey.withValues(alpha: 0.3),
                ),
              ),
              child: TextField(
                controller: _searchController,
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  hintText: 'Cari laporan...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchDebounce?.cancel();
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _applyFilters();
                            });
                          },
                        )
                      : null,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                ),
                onChanged: (val) {
                  _searchDebounce?.cancel();
                  _searchDebounce =
                      Timer(const Duration(milliseconds: 200), () {
                    if (!mounted) return;
                    setState(() {
                      _searchQuery = val;
                      _applyFilters();
                    });
                  });
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 126,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.grey.withValues(alpha: 0.3),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedFilter,
                isExpanded: true,
                icon: const Icon(Icons.arrow_drop_down, size: 20),
                style: theme.textTheme.bodySmall,
                items: ['Semua', 'Minggu Ini', 'Bulan Ini']
                    .map((filter) => DropdownMenuItem(
                          value: filter,
                          child: Text(filter,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (filter) {
                  if (filter == null) return;
                  setState(() {
                    _selectedFilter = filter;
                    _applyFilters();
                  });
                },
              ),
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
              _searchQuery.isNotEmpty
                  ? 'Laporan Tidak Ditemukan'
                  : 'Belum Ada Laporan',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Tidak ada laporan yang cocok dengan kata kunci "$_searchQuery".'
                  : 'Catat pekerjaan dan dokumentasi harian Anda.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _showAddReportDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Buat Laporan Baru'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportListItem(DailyReportEntry report, ThemeData theme) {
    final rawPicName = (report.pic != null && report.pic!.isNotEmpty)
        ? report.pic!
        : (report.reportItems.isNotEmpty &&
                report.reportItems.first.assignedTo != null &&
                report.reportItems.first.assignedTo!.isNotEmpty
            ? report.reportItems.first.assignedTo!
            : 'Belum Ditentukan');
    final picName = formatPicNames(rawPicName);

    // Count photos
    int photoCount = 0;
    for (final item in report.reportItems) {
      photoCount += item.imagePaths.length;
    }

    final formattedDate =
        _dateFormat.format(ReportTime.wibDateOnly(report.createdDate));

    return Card(
      key: ValueKey(report.id),
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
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
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Thumbnail area (show first photo if available)
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: report.reportItems.isNotEmpty &&
                        report.reportItems.first.imagePaths.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: AppImage(
                          path: report.reportItems.first.imagePaths.first,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Icon(
                        Icons.assignment_rounded,
                        color: theme.colorScheme.primary,
                        size: 32,
                      ),
              ),
              const SizedBox(width: 12),

              // Content area
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title row
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            report.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Sync status icon
                        if (report.isSynced)
                          const Icon(Icons.cloud_done,
                              color: Colors.green, size: 16)
                        else
                          const Icon(Icons.cloud_upload,
                              color: Colors.orange, size: 16),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Date and PIC
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.calendar_today_outlined,
                                size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              formattedDate,
                              style:
                                  TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.person_outline,
                                size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                picName,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[600]),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Photo count
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.photo_library_outlined,
                                size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              '$photoCount foto',
                              style:
                                  TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                        if (report.reportItems.isNotEmpty)
                          Text(
                            '${report.reportItems.length} item',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600]),
                          ),
                      ],
                    ),

                    // Status chips
                    if (report.reportItems.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 2,
                          children: report.reportItems.take(3).map((item) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: item.status.color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                item.status.displayName,
                                style: TextStyle(
                                  fontSize: 9,
                                  color: item.status.color,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Actions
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
                        Icon(Icons.picture_as_pdf_rounded,
                            size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Ekspor PDF'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_rounded, size: 18, color: Colors.blue),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_rounded, size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Hapus'),
                      ],
                    ),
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
