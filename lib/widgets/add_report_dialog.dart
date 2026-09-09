import 'package:report_tares/utils/report_time.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:report_tares/services/report_options_service.dart';
import 'package:report_tares/services/auth_service.dart';
import 'package:logging/logging.dart';

class AddReportDialog extends StatefulWidget {
  final String initialTitle;
  final String initialPIC;
  final DateTime? initialDate;
  final bool isEditing;

  const AddReportDialog({
    super.key,
    this.initialTitle = '',
    this.initialPIC = '',
    this.initialDate,
    this.isEditing = false,
  });

  @override
  State<AddReportDialog> createState() => _AddReportDialogState();
}

class _AddReportDialogState extends State<AddReportDialog> {
  final _titleController = TextEditingController();
  final List<String> _selectedPics = [];
  final _formKey = GlobalKey<FormState>();
  late DateTime _selectedDate;
  List<String> _titles = [...ReportOptionsService.titles];
  List<String> _pics = [...ReportOptionsService.pics];
  bool _loadingOptions = true;
  final _logger = Logger('AddReportDialog');

  Future<void> _loadOptions() async {
    try {
      final values = await Future.wait<List<String>>([
        ReportOptionsService.load(ReportOptionType.title),
        ReportOptionsService.load(ReportOptionType.pic),
        AuthService.getAreaUserNames(widget.initialTitle),
      ]);
      if (!mounted) return;
      setState(() {
        _titles = values[0];
        _pics = <String>{...values[1], ...values[2]}.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Pilihan tersimpan gagal dimuat. Silakan buka ulang formulir.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingOptions = false);
    }
  }

  Future<void> _addOption(ReportOptionType type) async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _NewOptionDialog(type: type),
    );
    if (value == null || !mounted) return;
    setState(() {
      final options = type == ReportOptionType.title ? _titles : _pics;
      if (!options.contains(value)) options.add(value);
      if (type == ReportOptionType.title) {
        _titleController.text = value;
      } else {
        if (!_selectedPics.contains(value)) _selectedPics.add(value);
      }
    });
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  Widget _optionField(ReportOptionType type) {
    if (type == ReportOptionType.pic) return _picField();
    final options = {
      ..._titles,
      if (_titleController.text.isNotEmpty) _titleController.text
    };
    return DropdownButtonFormField<String>(
      key: ValueKey(_titleController.text),
      initialValue:
          _titleController.text.isEmpty ? null : _titleController.text,
      isExpanded: true,
      menuMaxHeight: 280,
      decoration: _decoration('Lokasi *', Icons.location_on_outlined).copyWith(
        suffixIcon: IconButton(
          tooltip: 'Tambah lokasi baru',
          onPressed:
              _loadingOptions ? null : () => _addOption(ReportOptionType.title),
          icon: const Icon(Icons.add_circle_outline, size: 20),
        ),
      ),
      items: options
          .map((value) => DropdownMenuItem(
                value: value,
                child: Text(value, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: _loadingOptions
          ? null
          : (value) => _titleController.text = value ?? '',
      validator: (value) =>
          value == null || value.isEmpty ? 'Pilih lokasi laporan' : null,
    );
  }

  Widget _picField() {
    return FormField<List<String>>(
      initialValue: _selectedPics,
      validator: (_) =>
          _selectedPics.isEmpty ? 'Pilih minimal satu nama PIC' : null,
      builder: (field) => InkWell(
        onTap: _loadingOptions
            ? null
            : () async {
                await _showPicSelector();
                field.didChange(List.of(_selectedPics));
              },
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration:
              _decoration('Penanggung Jawab (PIC) *', Icons.people_outline)
                  .copyWith(
            errorText: field.errorText,
            suffixIcon: IconButton(
              tooltip: 'Tambah PIC baru',
              onPressed: _loadingOptions
                  ? null
                  : () async {
                      await _addOption(ReportOptionType.pic);
                      field.didChange(List.of(_selectedPics));
                    },
              icon: const Icon(Icons.add_circle_outline, size: 20),
            ),
          ),
          child: _selectedPics.isEmpty
              ? const Text('Pilih satu atau beberapa PIC')
              : Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _selectedPics
                      .map((name) => Chip(
                            label: Text(name),
                            visualDensity: VisualDensity.compact,
                          ))
                      .toList(),
                ),
        ),
      ),
    );
  }

  Future<void> _showPicSelector() async {
    final draft = <String>{..._selectedPics};
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Pilih PIC'),
          content: SizedBox(
            width: 380,
            child: ListView(
              shrinkWrap: true,
              children: _pics
                  .map((name) => CheckboxListTile(
                        value: draft.contains(name),
                        title: Text(name),
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (selected) => setDialogState(() {
                          selected == true
                              ? draft.add(name)
                              : draft.remove(name);
                        }),
                      ))
                  .toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, draft),
              child: const Text('Terapkan'),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _selectedPics
          ..clear()
          ..addAll(result);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.initialTitle;
    final initialPics = widget.initialPIC
        .split('\n')
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .toList();
    _selectedPics.addAll(initialPics);
    // For display, use the WIB date-only version of the stored UTC date
    if (widget.initialDate != null) {
      _selectedDate = ReportTime.wibDateOnly(widget.initialDate!);
    } else {
      _selectedDate = DateTime.now();
    }
    _loadOptions();
  }

  @override
  void dispose() {
    _titleController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialTitle.isNotEmpty;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: 480,
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Dialog Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  Icon(
                    isEditing ? Icons.edit_document : Icons.note_add_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEditing
                          ? 'Edit Informasi Laporan'
                          : 'Buat Laporan Baru',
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

            // Dialog Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (AuthService.currentProfile?.canViewAllReports == true)
                        DropdownButtonFormField<String>(
                          initialValue: AuthService.selectableReportAreas
                                  .contains(_titleController.text)
                              ? _titleController.text
                              : null,
                          isExpanded: true,
                          decoration: _decoration(
                            'Area Kerja',
                            Icons.location_on_outlined,
                          ),
                          items: AuthService.selectableReportAreas
                              .map((area) => DropdownMenuItem(
                                    value: area,
                                    child: Text(area,
                                        overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (area) =>
                              _titleController.text = area ?? '',
                          validator: (area) =>
                              area == null ? 'Pilih area laporan' : null,
                        )
                      else
                        TextFormField(
                          controller: _titleController,
                          readOnly: true,
                          decoration: _decoration(
                            'Area Kerja',
                            Icons.location_on_outlined,
                          ),
                        ),
                      const SizedBox(height: 14),
                      _optionField(ReportOptionType.pic),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null && mounted) {
                            _logger.info('Date picked: $picked');
                            setState(() {
                              _selectedDate = picked;
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(8),
                        splashColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                        highlightColor: theme.colorScheme.primary.withValues(alpha: 0.05),
                        child: InputDecorator(
                          decoration: _decoration('Tanggal Laporan',
                                  Icons.calendar_today_outlined)
                              .copyWith(
                            suffixIcon: const Icon(Icons.keyboard_arrow_down),
                            hintText: 'Pilih tanggal',
                          ),
                          child: Text(
                            DateFormat('dd MMMM yyyy', 'id_ID')
                                .format(_selectedDate),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Dialog Actions
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: theme.dividerColor.withValues(alpha: 0.2))),
              ),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        final utcDate = ReportTime.pickedDateUtc(_selectedDate);
                        _logger.info('Selected date (WIB): $_selectedDate');
                        _logger.info('Converted to UTC: $utcDate');
                        _logger.info('Converted back to WIB: ${ReportTime.wib(utcDate)}');
                        
                        // Only return date for new reports, not edits
                        final resultMap = <String, dynamic>{
                          'title': _titleController.text.trim(),
                          'pic': _selectedPics.join('\n'),
                        };
                        
                        if (!widget.isEditing) {
                          resultMap['date'] = utcDate;
                        }
                        
                        Navigator.of(context).pop(resultMap);
                      }
                    },
                    child: Text(isEditing ? 'Simpan' : 'Buat Laporan'),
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

class _NewOptionDialog extends StatefulWidget {
  final ReportOptionType type;
  const _NewOptionDialog({required this.type});

  @override
  State<_NewOptionDialog> createState() => _NewOptionDialogState();
}

class _NewOptionDialogState extends State<_NewOptionDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final value =
          await ReportOptionsService.add(widget.type, _controller.text);
      if (mounted) Navigator.pop(context, value);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Gagal menyimpan pilihan. Silakan coba lagi.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.type == ReportOptionType.title ? 'lokasi' : 'PIC';
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text('Tambah $label baru'),
        content: Form(
          key: _formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: _controller,
              autofocus: true,
              enabled: !_saving,
              maxLength: 100,
              decoration:
                  InputDecoration(labelText: 'Nama $label', errorText: _error),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama wajib diisi'
                  : null,
              onFieldSubmitted: (_) => _save(),
            ),
            const Text('Langsung tersimpan untuk laporan berikutnya.',
                style: TextStyle(fontSize: 12)),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Menyimpan...' : 'Simpan & pilih')),
        ],
      ),
    );
  }
}
