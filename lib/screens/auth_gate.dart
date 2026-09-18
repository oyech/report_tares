import 'dart:async';

import 'package:flutter/material.dart';
import 'package:report_tares/screens/auth_page.dart';
import 'package:report_tares/screens/home_page.dart';
import 'package:report_tares/services/auth_service.dart';
import 'package:report_tares/services/master_data_service.dart';
import 'package:report_tares/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.onToggleTheme});

  final VoidCallback? onToggleTheme;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    if (SupabaseService.isInitialized) {
      _authSubscription = SupabaseService.client.auth.onAuthStateChange.listen(
        (_) => _restoreSession(),
      );
    }
    _restoreSession();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    if (SupabaseService.isInitialized && AuthService.isSignedIn) {
      try {
        await AuthService.loadProfile();
        unawaited(MasterDataService.prefetch());
      } catch (_) {
        await AuthService.signOut();
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!SupabaseService.isInitialized) {
      return const Scaffold(
        body: Center(child: Text('Koneksi Supabase tidak tersedia.')),
      );
    }
    if (!AuthService.isSignedIn || AuthService.currentProfile == null) {
      return AuthPage(onAuthenticated: _refresh);
    }
    return HomePage(
      onToggleTheme: widget.onToggleTheme,
      onSignedOut: _refresh,
    );
  }
}
