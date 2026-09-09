import 'package:flutter/material.dart';
import 'package:report_tares/services/auth_service.dart';

class ProfileDialog extends StatefulWidget {
  const ProfileDialog({super.key});

  @override
  State<ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<ProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _saving = false;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  String? _error;
  String? _selectedArea;

  @override
  void initState() {
    super.initState();
    _selectedArea = AuthService.currentProfile?.areaKerja;
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_selectedArea != null &&
          _selectedArea != AuthService.currentProfile?.areaKerja) {
        await AuthService.updateAreaKerja(_selectedArea!);
      }
      if (_passwordController.text.isNotEmpty) {
        await AuthService.updatePassword(_passwordController.text);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst(RegExp(r'^[^:]+:\s*'), '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = AuthService.currentProfile;
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Profil Pengguna'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text(profile?.name ?? '-'),
                  subtitle: const Text('Nama pengguna'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.admin_panel_settings_outlined),
                  title: Text((profile?.role ?? 'user').toUpperCase()),
                  subtitle: const Text('Hak akses'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: _selectedArea,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Area kerja',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  items: AuthService.selectableWorkAreas
                      .map((area) => DropdownMenuItem(
                            value: area,
                            child: Text(area, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: _saving
                      ? null
                      : (area) => setState(() => _selectedArea = area!),
                  validator: (area) =>
                      area == null ? 'Area kerja belum berhasil dimuat' : null,
                ),
                const Divider(height: 28),
                Text('Ganti Password', style: theme.textTheme.titleMedium),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  enabled: !_saving,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: 'Password baru',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                    ),
                  ),
                  validator: (value) =>
                      value != null && value.isNotEmpty && value.length < 6
                          ? 'Password minimal 6 karakter'
                          : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmationController,
                  obscureText: _obscureConfirmation,
                  enabled: !_saving,
                  onFieldSubmitted: (_) => _saving ? null : _save(),
                  decoration: InputDecoration(
                    labelText: 'Konfirmasi password baru',
                    prefixIcon: const Icon(Icons.lock_reset_outlined),
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                          () => _obscureConfirmation = !_obscureConfirmation),
                      icon: Icon(_obscureConfirmation
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                    ),
                  ),
                  validator: (value) => _passwordController.text.isNotEmpty &&
                          value != _passwordController.text
                      ? 'Konfirmasi password tidak sama'
                      : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan Perubahan'),
        ),
      ],
    );
  }
}
