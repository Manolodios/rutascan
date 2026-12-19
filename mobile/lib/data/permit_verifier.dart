import '../services/device_clock.dart';
import 'session_store.dart';

/// Why the cached offline permit cannot be trusted right now.
enum PermitFailure {
  /// No active license snapshot / no grace permit at all.
  missing,

  /// The permit window (3 days granted by the last heartbeat) is over.
  expired,

  /// The device wall clock moved backwards (or is inconsistent with the
  /// monotonic clock), so offline time cannot be trusted.
  clockTampered,
}

class PermitCheck {
  const PermitCheck._(this.failure);

  factory PermitCheck.valid() => const PermitCheck._(null);

  factory PermitCheck.invalid(PermitFailure failure) => PermitCheck._(failure);

  final PermitFailure? failure;

  bool get isValid => failure == null;
}

/// Verifies the cached offline permit without calling the server.
///
/// Security model:
/// * The permit was issued for a server-side window (`graceExpiresAt`).
/// * While the same boot is running, elapsed time is measured with the
///   monotonic clock anchored to the last heartbeat's server time, so freezing
///   or moving the wall clock cannot keep an expired permit alive.
/// * The wall clock is compared against the highest value previously seen
///   (persisted across restarts) so setting the clock back after a reboot is
///   detected too.
/// * A fresh online heartbeat re-anchors every value, which is how the app
///   recovers after the user fixes the clock or reconnects.
class PermitVerifier {
  PermitVerifier({
    required this.session,
    required this.clock,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final SessionStore session;
  final DeviceClock clock;
  final DateTime Function() _now;

  /// Small tolerance for automatic clock adjustments (NTP / network time).
  static const Duration wallClockTolerance = Duration(minutes: 2);

  Future<PermitCheck> check() async {
    if (session.licenseStatus != 'ACTIVE' ||
        session.graceExpiresAt == null) {
      return PermitCheck.invalid(PermitFailure.missing);
    }

    final expires = session.graceExpiresAt!.toUtc();
    final deviceNow = _now().toUtc();
    final wallHighWater = session.deviceWallHighWaterUtc;

    if (wallHighWater != null &&
        deviceNow.add(wallClockTolerance).isBefore(wallHighWater.toUtc())) {
      return PermitCheck.invalid(PermitFailure.clockTampered);
    }

    final offsetMs = session.clockOffsetMs;
    var effectiveNow = offsetMs == null
        ? deviceNow
        : deviceNow.add(Duration(milliseconds: offsetMs));

    MonotonicReading? reading;
    try {
      reading = await clock.read();
    } catch (_) {
      reading = null;
    }

    final anchoredServer = session.clockServerUtc;
    final anchoredElapsed = session.clockElapsedMs;
    final anchoredBoot = session.clockBootCount;
    if (reading != null &&
        anchoredServer != null &&
        anchoredElapsed != null &&
        anchoredBoot != null &&
        reading.bootCount == anchoredBoot) {
      final deltaMs = reading.elapsedMs - anchoredElapsed;
      if (deltaMs >= 0) {
        final monotonicNow =
            anchoredServer.toUtc().add(Duration(milliseconds: deltaMs));
        if (monotonicNow.isAfter(effectiveNow)) {
          effectiveNow = monotonicNow;
        }
      }
    }

    if (!effectiveNow.isBefore(expires)) {
      return PermitCheck.invalid(PermitFailure.expired);
    }

    final serverHighWater = session.clockHighWaterUtc;
    final nextServerHighWater = serverHighWater == null ||
            effectiveNow.isAfter(serverHighWater.toUtc())
        ? effectiveNow
        : serverHighWater.toUtc();
    final nextWallHighWater = wallHighWater == null ||
            deviceNow.isAfter(wallHighWater.toUtc())
        ? deviceNow
        : wallHighWater.toUtc();
    await session.recordClockHighWater(
      serverUtc: nextServerHighWater,
      deviceWallUtc: nextWallHighWater,
    );

    return PermitCheck.valid();
  }
}
