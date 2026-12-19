import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/license_guard.dart';

/// Full-screen block shown above every route when the license guard trips.
class LicenseGate extends StatefulWidget {
  const LicenseGate({
    super.key,
    required this.guard,
    required this.onLogout,
    required this.child,
  });

  final LicenseGuard guard;
  final Future<void> Function() onLogout;
  final Widget child;

  @override
  State<LicenseGate> createState() => _LicenseGateState();
}

class _LicenseGateState extends State<LicenseGate> with WidgetsBindingObserver {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.guard.validateNow();
    }
  }

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.guard.retry();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    await widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.guard,
      builder: (context, _) {
        final block = widget.guard.block;
        if (block == null) return widget.child;
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: ExcludeSemantics(child: widget.child),
            ),
            LicenseBlockedView(
              block: block,
              busy: _busy,
              onRetry: _retry,
              onLogout: _logout,
            ),
          ],
        );
      },
    );
  }
}

/// Explains why the app is blocked and offers retry / logout.
class LicenseBlockedView extends StatelessWidget {
  const LicenseBlockedView({
    super.key,
    required this.block,
    required this.onRetry,
    required this.onLogout,
    this.busy = false,
  });

  final LicenseBlock block;
  final VoidCallback onRetry;
  final VoidCallback onLogout;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final (icon, title) = switch (block.kind) {
      LicenseBlockKind.license => (
          Icons.verified_user,
          'Licencia no disponible',
        ),
      LicenseBlockKind.offlineNoPermit => (Icons.wifi_off, 'Sin conexión'),
      LicenseBlockKind.clockTampered => (
          Icons.schedule,
          'Reloj del dispositivo alterado',
        ),
      LicenseBlockKind.sessionExpired => (Icons.lock_clock, 'Sesión vencida'),
    };
    final isLicense = block.kind == LicenseBlockKind.license;

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 56,
                      color: isLicense ? AppColors.danger : AppColors.warning,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      block.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: busy ? null : onRetry,
                        icon: busy
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : onLogout,
                        icon: const Icon(Icons.logout),
                        label: const Text('Cerrar sesión'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
