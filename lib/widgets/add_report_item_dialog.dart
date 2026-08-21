import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:report_tares/models/report_item.dart';
import 'package:report_tares/widgets/app_image.dart';

class AddReportItemDialog extends StatefulWidget {
  final ReportItem? initialItem;
  final String pic;

  const AddReportItemDialog({
    super.key,
    this.initialItem,
    required this.pic,
  });

  @override
  State<AddReportItemDialog> createState() => _AddReportItemDialogState();
}

class _AddReportItemDialogState extends State<AddReportItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _locationController = TextEditingController();
  final _jobController = TextEditingController();
  final _notesController = TextEditingController();
  final _weatherController = TextEditingController();
  final _equipmentController = TextEditingController();
  final _materialsController = TextEditingController();
  final _issuesController = TextEditingController();

  late ProgressStatus _selectedProgress;
  final List<String> _imagePaths = [];
  final ImagePicker _picker = ImagePicker();
  bool _showExtraFields = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialItem != null) {
      final item = widget.initialItem!;
      _locationController.text = item.location;
      _jobController.text = item.job;
      _notesController.text = item.notes ?? '';
      _weatherController.text = item.weatherCondition ?? '';
      _equipmentController.text = item.equipmentUsed ?? '';
      _materialsController.text = item.materialsUsed ?? '';
      _issuesController.text = item.issuesEncountered ?? '';
      _selectedProgress = item.status;
      _imagePaths.addAll(item.imagePaths);
      if (item.notes?.isNotEmpty == true ||
          item.weatherCondition?.isNotEmpty == true ||
          item.equipmentUsed?.isNotEmpty == true ||
          item.issuesEncountered?.isNotEmpty == true) {
        _showExtraFields = true;
      }
    } else {
      _selectedProgress = ProgressStatus.berlanjut;
    }
  }

  @override
  void dispose() {
    _locationController.dispose();
    _jobController.dispose();
    _notesController.dispose();
    _weatherController.dispose();
    _equipmentController.dispose();
    _materialsController.dispose();
    _issuesController.dispose();
    super.dispose();
  }

  Future<void> _processPickedFile(XFile file) async {
    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      final mime = file.mimeType ?? 'image/jpeg';
      final base64Str = base64Encode(bytes);
      _imagePaths.add('data:$mime;base64,$base64Str');
    } else {
      _imagePaths.add(file.path);
    }
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );

      if (pickedFile != null && mounted) {
        await _processPickedFile(pickedFile);
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil foto dari kamera: $e')),
        );
      }
    }
  }

  Future<void> _pickImagesFromGallery() async {
    try {
      final List<XFile> pickedFiles = await _picker.pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );

      if (pickedFiles.isNotEmpty && mounted) {
        for (final f in pickedFiles) {
          await _processPickedFile(f);
        }
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih foto dari galeri: $e')),
        );
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _imagePaths.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialItem != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 750),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Icon(
                    isEditing ? Icons.edit_note : Icons.add_photo_alternate_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEditing ? 'Edit Item Laporan' : 'Tambah Item Pekerjaan',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Form Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Location Field
                      TextFormField(
                        controller: _locationController,
                        decoration: InputDecoration(
                          labelText: 'Lokasi Pekerjaan *',
                          prefixIcon: const Icon(Icons.location_on_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          isDense: true,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Harap masukkan lokasi pekerjaan';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Job Description
                      TextFormField(
                        controller: _jobController,
                        decoration: InputDecoration(
                          labelText: 'Deskripsi / Uraian Pekerjaan *',
                          prefixIcon: const Icon(Icons.assignment_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          alignLabelWithHint: true,
                        ),
                        maxLines: 3,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Harap masukkan deskripsi pekerjaan';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Status Pekerjaan (Full Width)
                      DropdownButtonFormField<ProgressStatus>(
                        initialValue: _selectedProgress,
                        decoration: InputDecoration(
                          labelText: 'Status Pekerjaan',
                          prefixIcon: const Icon(Icons.flag_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          isDense: true,
                        ),
                        onChanged: (ProgressStatus? newValue) {
                          if (newValue != null) {
                            setState(() {
                              _selectedProgress = newValue;
                            });
                          }
                        },
                        items: ProgressStatus.values.map((status) {
                          return DropdownMenuItem<ProgressStatus>(
                            value: status,
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: status.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  status.displayName,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),

                      // Photo Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Dokumentasi Foto (${_imagePaths.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: _pickImageFromCamera,
                                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                                label: const Text('Kamera', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                onPressed: _pickImagesFromGallery,
                                icon: const Icon(Icons.photo_library_outlined, size: 16),
                                label: const Text('Galeri', style: TextStyle(fontSize: 12)),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Photos Gallery / Grid
                      if (_imagePaths.isNotEmpty)
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1.1,
                          ),
                          itemCount: _imagePaths.length,
                          itemBuilder: (context, index) {
                            final path = _imagePaths[index];
                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: AppImage(
                                    path: path,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => _removeImage(index),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_outlined, size: 36, color: Colors.grey),
                              SizedBox(height: 6),
                              Text(
                                'Belum ada foto dokumentasi',
                                style: TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              Text(
                                'Ambil foto dari kamera atau pilih dari galeri',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),

                      // Extra details collapsible toggle
                      InkWell(
                        onTap: () {
                          setState(() {
                            _showExtraFields = !_showExtraFields;
                          });
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                _showExtraFields ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _showExtraFields
                                    ? 'Sembunyikan Informasi Tambahan'
                                    : 'Tambah Informasi Detail (Catatan, Cuaca, Alat, Kendala)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (_showExtraFields) ...[
                        const SizedBox(height: 10),
                        // Notes field
                        TextFormField(
                          controller: _notesController,
                          decoration: InputDecoration(
                            labelText: 'Catatan / Temuan Lapangan',
                            prefixIcon: const Icon(Icons.note_alt_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            isDense: true,
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),

                        // Weather & Equipment row
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _weatherController,
                                decoration: InputDecoration(
                                  labelText: 'Kondisi Cuaca',
                                  prefixIcon: const Icon(Icons.wb_sunny_outlined),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _equipmentController,
                                decoration: InputDecoration(
                                  labelText: 'Alat Digunakan',
                                  prefixIcon: const Icon(Icons.handyman_outlined),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Materials & Issues row
                        TextFormField(
                          controller: _materialsController,
                          decoration: InputDecoration(
                            labelText: 'Material / Bahan yang Digunakan',
                            prefixIcon: const Icon(Icons.inventory_2_outlined),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _issuesController,
                          decoration: InputDecoration(
                            labelText: 'Kendala & Solusi (Jika Ada)',
                            prefixIcon: const Icon(Icons.warning_amber_rounded),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            isDense: true,
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Footer Action Buttons
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(isEditing ? 'Simpan Perubahan' : 'Tambah ke Laporan'),
                    onPressed: () {
                      if (_formKey.currentState?.validate() ?? false) {
                        final item = ReportItem(
                          id: widget.initialItem?.id ??
                              DateTime.now().millisecondsSinceEpoch.toString(),
                          date: widget.initialItem?.date ?? DateTime.now(),
                          location: _locationController.text.trim(),
                          job: _jobController.text.trim(),
                          description: _jobController.text.trim(),
                          status: _selectedProgress,
                          assignedTo: widget.pic,
                          imagePaths: _imagePaths,
                          notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
                          weatherCondition: _weatherController.text.trim().isNotEmpty ? _weatherController.text.trim() : null,
                          equipmentUsed: _equipmentController.text.trim().isNotEmpty ? _equipmentController.text.trim() : null,
                          materialsUsed: _materialsController.text.trim().isNotEmpty ? _materialsController.text.trim() : null,
                          issuesEncountered: _issuesController.text.trim().isNotEmpty ? _issuesController.text.trim() : null,
                        );
                        Navigator.of(context).pop(item);
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

