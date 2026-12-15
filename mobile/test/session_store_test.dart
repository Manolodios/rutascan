import 'package:flutter_test/flutter_test.dart';
import 'package:rutiva/core/config.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/session_store.dart';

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
