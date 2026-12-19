import 'package:flutter_test/flutter_test.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/permit_verifier.dart';
import 'package:rutiva/data/session_store.dart';
import 'package:rutiva/services/device_clock.dart';

const _boot = 7;

DeviceClock _clock(int elapsedMs, {int boot = _boot}) => DeviceClock(
      read: () async => MonotonicReading(elapsedMs: elapsedMs, bootCount: boot),
    );

void main() {
  final t0 = DateTime.utc(2026, 12, 19, 12);
  late SessionStore session;

  setUp(() {
    session = SessionStore.instance;
    session.licenseStatus = 'ACTIVE';
    session.graceExpiresAt = t0.add(const Duration(days: 3));
    session.clockServerUtc = t0;
    session.clockElapsedMs = 1000;
    session.clockBootCount = _boot;
    session.clockOffsetMs = 0;
    session.clockHighWaterUtc = t0;
    session.deviceWallHighWaterUtc = t0;
  });

  tearDown(() {
    session.licenseStatus = null;
    session.graceExpiresAt = null;
    session.clockServerUtc = null;
    session.clockElapsedMs = null;
    session.clockBootCount = null;
    session.clockOffsetMs = null;
    session.clockHighWaterUtc = null;
    session.deviceWallHighWaterUtc = null;
  });

  test('permiso vigente con reloj y tiempo monotónico normales', () async {
    final verifier = PermitVerifier(
      session: session,
      clock: _clock(1000 + const Duration(days: 1).inMilliseconds),
      now: () => t0.add(const Duration(days: 1)),
    );

    final check = await verifier.check();

    expect(check.isValid, isTrue);
    expect(check.failure, isNull);
  });

  test('el permiso vence por tiempo monotónico aunque congelen el reloj',
      () async {
    final verifier = PermitVerifier(
      session: session,
      clock: _clock(1000 + const Duration(days: 3).inMilliseconds + 1),
      now: () => t0, // reloj del teléfono congelado en el momento del latido
    );

    final check = await verifier.check();

    expect(check.isValid, isFalse);
    expect(check.failure, PermitFailure.expired);
  });

  test('atrasar el reloj del teléfono se detecta como manipulación', () async {
    final verifier = PermitVerifier(
      session: session,
      clock: _clock(1000 + const Duration(hours: 1).inMilliseconds),
      now: () => t0.subtract(const Duration(hours: 1)),
    );

    final check = await verifier.check();

    expect(check.isValid, isFalse);
    expect(check.failure, PermitFailure.clockTampered);
  });

  test('tras reiniciar el teléfono, un reloj atrasado sigue detectándose',
      () async {
    // Boot nuevo: elapsedRealtime vuelve a empezar, se usa el reloj de pared
    // contra el máximo ya visto.
    final verifier = PermitVerifier(
      session: session,
      clock: _clock(500, boot: _boot + 1),
      now: () => t0.subtract(const Duration(minutes: 10)),
    );

    final check = await verifier.check();

    expect(check.isValid, isFalse);
    expect(check.failure, PermitFailure.clockTampered);
  });

  test('tras reiniciar con el reloj atrasado varios días, el permiso vence',
      () async {
    final verifier = PermitVerifier(
      session: session,
      clock: _clock(500, boot: _boot + 1),
      now: () => t0.add(const Duration(days: 4)),
    );

    final check = await verifier.check();

    expect(check.isValid, isFalse);
    expect(check.failure, PermitFailure.expired);
  });

  test('sin estado activo o sin permiso no hay permiso offline', () async {
    session.licenseStatus = 'SUSPENDED';
    final verifier = PermitVerifier(
      session: session,
      clock: _clock(2000),
      now: () => t0,
    );

    final check = await verifier.check();

    expect(check.isValid, isFalse);
    expect(check.failure, PermitFailure.missing);
  });

  test('el reloj efectivo se ancla al tiempo del servidor', () async {
    session.clockOffsetMs = const Duration(hours: 2).inMilliseconds;
    session.deviceWallHighWaterUtc = null;
    final verifier = PermitVerifier(
      session: session,
      clock: _clock(500, boot: _boot + 1),
      now: () => t0.add(const Duration(days: 2, hours: 21)),
    );

    final check = await verifier.check();

    expect(check.isValid, isTrue);
  });

  test('ApiException de licencia se reconoce para bloquear', () {
    final e = ApiException(statusCode: 402, code: 'X', detail: 'vencida');
    expect(e.isLicense, isTrue);
  });
}
