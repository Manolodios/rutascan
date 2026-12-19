import 'package:flutter_test/flutter_test.dart';
import 'package:rutiva/core/config.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/session_store.dart';
import 'package:rutiva/services/device_clock.dart';

StoredUser _user() => StoredUser(
      id: 'user-1',
      cedula: '12345678',
      fullName: 'Conductor',
      role: 'DRIVER',
    );

void main() {
  late SessionStore session;

  setUp(() {
    session = SessionStore.instance;
    session.licenseKey = 'RUTA-TEST';
    session.deviceUuid = 'device-1';
    session.accessToken = 'access-1';
    session.refreshToken = 'refresh-1';
    session.user = _user();
    session.licenseStatus = 'ACTIVE';
    session.graceToken = 'grace-1';
    session.serverUrl = null;
    session.clockServerUtc = null;
    session.clockElapsedMs = null;
    session.clockBootCount = null;
    session.clockOffsetMs = null;
    session.clockHighWaterUtc = null;
    session.deviceWallHighWaterUtc = null;
  });

  tearDown(() {
    session.licenseKey = null;
    session.deviceUuid = null;
    session.accessToken = null;
    session.refreshToken = null;
    session.user = null;
    session.licenseStatus = null;
    session.graceToken = null;
    session.graceExpiresAt = null;
    session.serverUrl = null;
    session.clockServerUtc = null;
    session.clockElapsedMs = null;
    session.clockBootCount = null;
    session.clockOffsetMs = null;
    session.clockHighWaterUtc = null;
    session.deviceWallHighWaterUtc = null;
  });

  test('saveHeartbeat fija las anclas del reloj del servidor', () async {
    final server = DateTime.utc(2026, 12, 19, 12);
    final device = server.subtract(const Duration(minutes: 5));

    await session.saveHeartbeat(
      {
        'server_time_utc': server.toIso8601String(),
        'license': {'subscription_status': 'ACTIVE'},
        'grace_token': 'grace-2',
        'grace_expires_at':
            server.add(const Duration(days: 3)).toIso8601String(),
      },
      reading: const MonotonicReading(elapsedMs: 5000, bootCount: 9),
      deviceNow: device,
    );

    expect(session.clockServerUtc, server);
    expect(session.clockElapsedMs, 5000);
    expect(session.clockBootCount, 9);
    expect(session.clockOffsetMs, const Duration(minutes: 5).inMilliseconds);
    expect(session.clockHighWaterUtc, server);
    expect(session.deviceWallHighWaterUtc, device);
    expect(session.graceExpiresAt, server.add(const Duration(days: 3)));
  });

  test('logout borra las anclas del reloj de la sesión', () async {
    final server = DateTime.utc(2026, 12, 19, 12);
    session.clockServerUtc = server;
    session.clockElapsedMs = 5000;
    session.clockBootCount = 9;
    session.clockOffsetMs = 0;
    session.clockHighWaterUtc = server;
    session.deviceWallHighWaterUtc = server;

    await session.logout();

    expect(session.clockServerUtc, isNull);
    expect(session.clockElapsedMs, isNull);
    expect(session.clockBootCount, isNull);
    expect(session.clockOffsetMs, isNull);
    expect(session.clockHighWaterUtc, isNull);
    expect(session.deviceWallHighWaterUtc, isNull);
  });

  test('guardar la misma dirección conserva la sesión', () async {
    await session.setServerUrl(AppConfig.apiBaseUrl);

    expect(session.accessToken, 'access-1');
    expect(session.refreshToken, 'refresh-1');
    expect(session.user, isNotNull);
    expect(session.effectiveServerUrl, AppConfig.apiBaseUrl);
  });

  test('cambiar el servidor cierra la sesión local', () async {
    await session.setServerUrl('http://192.168.1.5:8767');

    expect(session.accessToken, isNull);
    expect(session.refreshToken, isNull);
    expect(session.user, isNull);
    expect(session.licenseStatus, isNull);
    expect(session.graceToken, isNull);
    // Identity kept for the next login on the new backend.
    expect(session.licenseKey, 'RUTA-TEST');
    expect(session.deviceUuid, 'device-1');
    expect(session.effectiveServerUrl, 'http://192.168.1.5:8767');
  });

  test('restablecer al servidor por defecto también cierra la sesión',
      () async {
    session.serverUrl = 'http://192.168.1.5:8767';

    await session.setServerUrl(null);

    expect(session.accessToken, isNull);
    expect(session.user, isNull);
    expect(session.effectiveServerUrl, AppConfig.apiBaseUrl);
    expect(session.licenseKey, 'RUTA-TEST');
  });

  test('sin sesión, cambiar el servidor solo cambia la dirección', () async {
    session.accessToken = null;
    session.refreshToken = null;
    session.user = null;

    await session.setServerUrl('http://192.168.1.5:8767');

    expect(session.accessToken, isNull);
    expect(session.user, isNull);
    expect(session.effectiveServerUrl, 'http://192.168.1.5:8767');
    expect(session.licenseKey, 'RUTA-TEST');
  });
}
