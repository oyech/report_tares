import 'dart:async';

import 'package:flutter/material.dart';
import 'package:report_tares/services/auth_service.dart';
import 'package:report_tares/services/master_data_service.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.onAuthenticated});

  final VoidCallback onAuthenticated;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  static const _workAreas = <String>[
    'Tower A',
    'Tower B',
    'Tower C',
    'Tower D',
    'Tower E',
    'Tower F',
    'Elektronik (NOC)',
    'Public Area Sipil',
    'Public Area MEP-HVAC',
    'Shift',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _registerMode = false;
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_registerMode) {
        await AuthService.signUp(
          name: _nameController.text,
          areaKerja: _areaController.text,
          password: _passwordController.text,
        );
      } else {
        await AuthService.signIn(
            _nameController.text, _passwordController.text);
      }
      unawaited(MasterDataService.prefetch());
      if (mounted) widget.onAuthenticated();
    } catch (e) {
      if (mounted) setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendlyError(Object error) {
    final message = error.toString().replaceFirst(RegExp(r'^[^:]+:\s*'), '');
    if (message.toLowerCase().contains('invalid login credentials')) {
      return 'Nama pengguna atau password salah.';
    }
    if (message.toLowerCase().contains('already registered')) {
      return 'Nama pengguna sudah digunakan.';
    }
    if (message.toLowerCase().contains('rate limit') ||
        message.contains('429')) {
      return 'Terlalu banyak percobaan pembuatan akun. Tunggu beberapa saat, '
          'lalu coba masuk karena akun mungkin sudah berhasil dibuat.';
    }
    return message;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(Icons.assignment_rounded,
                            size: 52, color: theme.colorScheme.primary),
                        const SizedBox(height: 12),
                        Text(_registerMode ? 'Buat Pengguna' : 'Masuk',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text(
                          _registerMode
                              ? 'Laporan akan dikelompokkan menurut area kerja.'
                              : 'Masuk untuk melihat laporan area kerja Anda.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nama pengguna',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (value) => (value?.trim().length ?? 0) < 3
                              ? 'Minimal 3 karakter'
                              : null,
                        ),
                        if (_registerMode) ...[
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Area kerja',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                            items: _workAreas
                                .map(
                                  (area) => DropdownMenuItem(
                                    value: area,
                                    child: Text(
                                      area,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _loading
                                ? null
                                : (value) => _areaController.text = value ?? '',
                            validator: (value) => value == null || value.isEmpty
                                ? 'Area kerja wajib diisi'
                                : null,
                          ),
                        ],
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          onFieldSubmitted: (_) => _loading ? null : _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                              icon: Icon(_obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                            ),
                          ),
                          validator: (value) => (value?.length ?? 0) < 6
                              ? 'Minimal 6 karakter'
                              : null,
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Text(_error!,
                              style: TextStyle(color: theme.colorScheme.error)),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _loading ? null : _submit,
                          child: _loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(_registerMode ? 'Buat Pengguna' : 'Masuk'),
                        ),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => setState(() {
                                    _registerMode = !_registerMode;
                                    _error = null;
                                  }),
                          child: Text(_registerMode
                              ? 'Sudah punya akun? Masuk'
                              : 'Belum punya akun? Buat pengguna'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
