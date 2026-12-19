import 'dart:async';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'permit_verifier.dart';
import 'session_store.dart';

/// Why the authenticated UI is blocked.
enum LicenseBlockKind {
  /// Server rejected the license/subscription (402 / license codes).
  license,

  /// Offline with no valid grace permit; needs internet to revalidate.
  offlineNoPermit,

  /// The device clock was rolled back to stretch the offline permit.
  clockTampered,

  /// The session/tokens can no longer be refreshed.
  sessionExpired,
}

class LicenseBlock {
  const LicenseBlock({required this.kind, required this.message});

  final LicenseBlockKind kind;
  final String message;
}

/// Watches the license while the app is in use:
/// * revalidates periodically with an online heartbeat,
/// * blocks immediately on any server license error (402 & friends),
/// * falls back to the monotonic-clock offline permit when offline,
/// * never downgrades a server license block because of a network failure.
class LicenseGuard extends ChangeNotifier {
  LicenseGuard({
    required this.session,
    required Future<PermitCheck> Function() checkPermit,
    required Future<void> Function() heartbeat,
  })  : _checkPermit = checkPermit,
        _heartbeat = heartbeat;

  final SessionStore session;
  final Future<PermitCheck> Function() _checkPermit;
  final Future<void> Function() _heartbeat;

  static const Duration defaultInterval = Duration(minutes: 5);

  static const String _offlineMessage =
      'Sin conexión y sin permiso offline vigente. Conéctese a internet para validar la licencia.';
  static const String _clockMessage =
      'El reloj del dispositivo fue alterado. Conéctese a internet y reintente para revalidar la licencia.';
  static const String _sessionMessage =
      'La sesión venció. Inicie sesión nuevamente.';

  LicenseBlock? _block;
  Timer? _timer;
  bool _validating = false;
  bool _disposed = false;

  LicenseBlock? get block => _block;
  bool get isBlocked => _block != null;

  /// Called by [ApiClient]/[SyncEngine] whenever the server answers with a
  /// license error. Other errors (422, 500, demo read-only...) are ignored.
  void onServerError(ApiException error) {
    if (!error.isLicense || !session.isLoggedIn) return;
    _setBlock(LicenseBlockKind.license, error.detail);
  }

  /// Starts periodic revalidation. Does not validate immediately so callers
  /// (splash/login) can control the first online check.
  void start({Duration interval = defaultInterval}) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) {
      unawaited(validateNow());
    });
  }

  /// Revalidates online when possible; otherwise verifies the offline permit.
  Future<void> validateNow() async {
    if (!session.isLoggedIn || _validating || _disposed) return;
    _validating = true;
    try {
      final permit = await _checkPermit();
      if (_disposed) return;

      // A rolled-back clock must be fixed with an explicit online check
      // (retry), never silently accepted by a background heartbeat.
      if (!permit.isValid && permit.failure == PermitFailure.clockTampered) {
        _setBlock(LicenseBlockKind.clockTampered, _clockMessage);
        return;
      }

      try {
        await _heartbeat();
        if (_disposed) return;
        _clearBlock();
        return;
      } on ApiException catch (e) {
        if (_disposed) return;
        if (e.isLicense) {
          _setBlock(LicenseBlockKind.license, e.detail);
          return;
        }
        if (e.isAuth) {
          _setBlock(LicenseBlockKind.sessionExpired, _sessionMessage);
          return;
        }
        if (permit.isValid) {
          // Connectivity/server hiccup: keep working offline. Never downgrade
          // a server-confirmed license block because the network dropped.
          final current = _block;
          if (current == null ||
              (current.kind != LicenseBlockKind.license &&
                  current.kind != LicenseBlockKind.sessionExpired)) {
            _clearBlock();
          }
          return;
        }
        _setPermitBlock(permit);
        return;
      } catch (_) {
        if (_disposed) return;
        if (!permit.isValid) _setPermitBlock(permit);
        return;
      }
    } finally {
      _validating = false;
    }
  }

  /// Explicit user action from the blocked screen. Always forces an online
  /// heartbeat, which is also how a tampered clock gets re-anchored.
  Future<void> retry() async {
    if (!session.isLoggedIn || _disposed) return;
    try {
      await _heartbeat();
      if (_disposed) return;
      _clearBlock();
    } on ApiException catch (e) {
      if (_disposed) return;
      if (e.isLicense) {
        _setBlock(LicenseBlockKind.license, e.detail);
      } else if (e.isAuth) {
        _setBlock(LicenseBlockKind.sessionExpired, _sessionMessage);
      } else {
        final permit = await _checkPermit();
        if (_disposed) return;
        if (permit.isValid) {
          final current = _block;
          if (current != null &&
              current.kind != LicenseBlockKind.license &&
              current.kind != LicenseBlockKind.sessionExpired) {
            _clearBlock();
          }
        } else {
          _setPermitBlock(permit);
        }
      }
    } catch (_) {
      // Keep the existing block on unexpected failures.
    }
  }

  /// Clears the block, e.g. after the user logs out from the blocked screen.
  void reset() {
    if (_disposed) return;
    _clearBlock();
  }

  void _setPermitBlock(PermitCheck permit) {
    if (permit.failure == PermitFailure.clockTampered) {
      _setBlock(LicenseBlockKind.clockTampered, _clockMessage);
    } else {
      _setBlock(LicenseBlockKind.offlineNoPermit, _offlineMessage);
    }
  }

  void _setBlock(LicenseBlockKind kind, String message) {
    if (_disposed) return;
    final current = _block;
    if (current != null && current.kind == kind && current.message == message) {
      return;
    }
    _block = LicenseBlock(kind: kind, message: message);
    notifyListeners();
  }

  void _clearBlock() {
    if (_disposed || _block == null) return;
    _block = null;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
