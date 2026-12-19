import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'core/theme_controller.dart';
import 'data/api_client.dart';
import 'data/license_guard.dart';
import 'data/permit_verifier.dart';
import 'data/repository.dart';
import 'data/session_store.dart';
import 'data/sync_engine.dart';
import 'services/device_clock.dart';
import 'ui/license_gate.dart';
import 'ui/login_screen.dart';
import 'ui/splash_screen.dart';

class RutivaApp extends StatefulWidget {
  const RutivaApp({
    super.key,
    required this.session,
    required this.api,
    required this.repository,
    required this.sync,
  });

  final SessionStore session;
  final ApiClient api;
  final Repository repository;
  final SyncEngine sync;

  @override
  State<RutivaApp> createState() => _RutivaAppState();
}

class _RutivaAppState extends State<RutivaApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final LicenseGuard _guard;

  @override
  void initState() {
    super.initState();
    _guard = LicenseGuard(
      session: widget.session,
      checkPermit: () => PermitVerifier(
        session: widget.session,
        clock: DeviceClock.system(),
      ).check(),
      heartbeat: () async {
        await widget.repository.sendHeartbeat();
      },
    );
    widget.api.onLicenseError = _guard.onServerError;
    widget.sync.onLicenseError = _guard.onServerError;
    _guard.start();
  }

  @override
  void dispose() {
    widget.api.onLicenseError = null;
    widget.sync.onLicenseError = null;
    _guard.dispose();
    super.dispose();
  }

  Future<void> _logoutFromBlock() async {
    await widget.api.logout();
    await widget.session.logout();
    await widget.sync.onSessionChanged();
    _guard.reset();
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          session: widget.session,
          api: widget.api,
          repository: widget.repository,
          sync: widget.sync,
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Rutiva',
          debugShowCheckedModeBanner: false,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: ThemeController.instance.mode,
          builder: (context, child) => LicenseGate(
            guard: _guard,
            onLogout: _logoutFromBlock,
            child: child ?? const SizedBox.shrink(),
          ),
          home: SplashScreen(
            session: widget.session,
            api: widget.api,
            repository: widget.repository,
            sync: widget.sync,
          ),
        );
      },
    );
  }
}
