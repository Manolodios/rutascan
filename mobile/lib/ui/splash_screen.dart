import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/api_client.dart';
import '../data/models.dart';
import '../data/permit_verifier.dart';
import '../data/repository.dart';
import '../data/session_store.dart';
import '../data/sync_engine.dart';
import '../services/device_clock.dart';
import 'home_screen.dart';
import 'login_screen.dart';

/// Boot gate:
///  1. no session            -> Login
///  2. valid offline permit  -> Home (works with zero signal)
///  3. otherwise             -> online heartbeat; on failure show the blocked
///                              screen with retry / logout actions.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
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
  State<SplashScreen> createState() => _SplashScreenState();
}

enum SplashBlockReason {
  none,
  offlineNoPermit,
  clockTampered,
  license,
  sessionExpired,
  serverUnavailable,
}

/// Maps a heartbeat failure to the blocking explanation shown to the driver.
/// A struggling server (408/429/5xx) must never be reported as a license
/// problem, and only real license errors keep the server detail.
SplashBlockReason splashBlockReasonFor(ApiException e) {
  if (e.isAuth) return SplashBlockReason.sessionExpired;
  if (e.isNetwork) return SplashBlockReason.offlineNoPermit;
  if (e.isTransient) return SplashBlockReason.serverUnavailable;
  if (e.isLicense) return SplashBlockReason.license;
  return SplashBlockReason.serverUnavailable;
}

class _SplashScreenState extends State<SplashScreen> {
  SplashBlockReason _blocked = SplashBlockReason.none;
  String _blockedMessage = '';
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _decide(initial: true);
  }

  Future<void> _decide({bool initial = false}) async {
    if (!initial) {
      setState(() {
        _checking = true;
        _blocked = SplashBlockReason.none;
      });
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    if (!widget.session.isLoggedIn) {
      _goTo(LoginScreen(
        session: widget.session,
        api: widget.api,
        repository: widget.repository,
        sync: widget.sync,
      ));
      return;
    }

    if (widget.session.offlinePermitValid) {
      final permit = await PermitVerifier(
        session: widget.session,
        clock: DeviceClock.system(),
      ).check();
      if (!mounted) return;
      if (permit.isValid) {
        _goHome();
        return;
      }
    }

    try {
      await widget.repository.sendHeartbeat();
      if (!mounted) return;
      _goHome();
    } on ApiException catch (e) {
      if (!mounted) return;
      final permit = await PermitVerifier(
        session: widget.session,
        clock: DeviceClock.system(),
      ).check();
      if (!mounted) return;
      var blocked = splashBlockReasonFor(e);
      if (blocked == SplashBlockReason.offlineNoPermit &&
          permit.failure == PermitFailure.clockTampered) {
        blocked = SplashBlockReason.clockTampered;
      }
      setState(() {
        _checking = false;
        _blocked = blocked;
        _blockedMessage = switch (_blocked) {
          SplashBlockReason.sessionExpired =>
            'La sesión venció. Inicie sesión nuevamente.',
          SplashBlockReason.offlineNoPermit =>
            'Sin conexión y sin permiso offline vigente. Conéctese a internet para validar la licencia.',
          SplashBlockReason.clockTampered =>
            'El reloj del dispositivo fue alterado. Conéctese a internet y reintente para revalidar la licencia.',
          SplashBlockReason.license => e.detail,
          SplashBlockReason.serverUnavailable =>
            'El servidor no responde en este momento. Intente de nuevo en unos minutos.',
          SplashBlockReason.none => 'No se pudo validar la sesión.',
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _blocked = SplashBlockReason.sessionExpired;
        _blockedMessage =
            'No se pudo validar la sesión. Cierre sesión e inicie nuevamente.';
      });
    }
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeScreen(
          session: widget.session,
          api: widget.api,
          repository: widget.repository,
          sync: widget.sync,
        ),
      ),
    );
  }

  void _goTo(Widget screen) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _logout() async {
    await widget.api.logout();
    await widget.session.logout();
    await widget.sync.onSessionChanged();
    if (!mounted) return;
    _goTo(LoginScreen(
      session: widget.session,
      api: widget.api,
      repository: widget.repository,
      sync: widget.sync,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: _blocked == SplashBlockReason.none
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(60),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.qr_code_2_rounded,
                      size: 58,
                      color: AppColors.brand,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Rutiva',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_checking)
                    const CircularProgressIndicator(color: Colors.white70),
                ],
              )
            : Card(
                margin: const EdgeInsets.all(24),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        switch (_blocked) {
                          SplashBlockReason.license => Icons.verified_user,
                          SplashBlockReason.sessionExpired => Icons.lock_clock,
                          SplashBlockReason.clockTampered => Icons.schedule,
                          SplashBlockReason.serverUnavailable =>
                            Icons.cloud_off_rounded,
                          _ => Icons.wifi_off,
                        },
                        size: 56,
                        color: _blocked == SplashBlockReason.license
                            ? AppColors.danger
                            : AppColors.warning,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        switch (_blocked) {
                          SplashBlockReason.license => 'Licencia no disponible',
                          SplashBlockReason.sessionExpired => 'Sesión vencida',
                          SplashBlockReason.clockTampered => 'Reloj alterado',
                          SplashBlockReason.serverUnavailable =>
                            'Servidor no disponible',
                          _ => 'Sin conexión',
                        },
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _blockedMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _checking ? null : () => _decide(),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _logout,
                          icon: const Icon(Icons.logout),
                          label: const Text('Cerrar sesión'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
