import 'dart:io';

import 'package:flutter/services.dart';

/// A reading of the device's monotonic clock plus a boot identifier.
///
/// `elapsedMs` must come from a clock the user cannot move (Android
/// `SystemClock.elapsedRealtime()`), and `bootCount` changes on every reboot
/// (Android `Settings.Global.BOOT_COUNT`). Together they measure elapsed time
/// offline without trusting the wall clock.
class MonotonicReading {
  const MonotonicReading({required this.elapsedMs, required this.bootCount});

  final int elapsedMs;
  final int bootCount;
}

/// Injectable monotonic clock source.
class DeviceClock {
  DeviceClock({required this.read});

  /// Gets the current monotonic reading. Injectable so tests can simulate
  /// elapsed time and reboots.
  final Future<MonotonicReading> Function() read;

  static const MethodChannel _channel =
      MethodChannel('com.manolodios.rutascan/clock');
  static final Stopwatch _fallback = Stopwatch()..start();

  /// Platform-backed clock. On Android uses the native monotonic clock and
  /// boot counter; elsewhere falls back to a process stopwatch.
  static DeviceClock system() => DeviceClock(read: _readSystem);

  static Future<MonotonicReading> _readSystem() async {
    if (Platform.isAndroid) {
      try {
        final result = await _channel.invokeMapMethod<String, dynamic>('read');
        final elapsed = result?['elapsedMs'];
        final boot = result?['bootCount'];
        if (elapsed is num && boot is num) {
          return MonotonicReading(
            elapsedMs: elapsed.toInt(),
            bootCount: boot.toInt(),
          );
        }
      } catch (_) {
        // Channel unavailable: fall through to the process stopwatch.
      }
    }
    return MonotonicReading(
      elapsedMs: _fallback.elapsedMilliseconds,
      bootCount: 0,
    );
  }
}
