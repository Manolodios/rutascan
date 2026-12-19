import 'package:flutter_test/flutter_test.dart';
import 'package:rutiva/data/license_guard.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/permit_verifier.dart';
import 'package:rutiva/data/session_store.dart';

SessionStore _loggedInSession() {
  final session = SessionStore.instance;
  session.licenseKey = 'RUTA-TEST-0001';
  session.deviceUuid = 'device-1';
  session.accessToken = 'access-123';
  session.refreshToken = 'refresh-456';
  session.user = StoredUser(
    id: 'user-1',
    cedula: '12345678',
    fullName: 'Conductor',
    role: 'DRIVER',
  );
  session.serverUrl = null;
  return session;
}

ApiException _licenseError([String detail = 'Licencia vencida.']) =>
    ApiException(statusCode: 402, code: 'SUBSCRIPTION_EXPIRED', detail: detail);

void main() {
  late SessionStore session;

  setUp(() {
    session = _loggedInSession();
  });

  tearDown(() {
    session.accessToken = null;
    session.refreshToken = null;
    session.user = null;
    session.licenseKey = null;
  });

  LicenseGuard makeGuard({
    PermitCheck? permit,
    Future<void> Function()? heartbeat,
  }) {
    return LicenseGuard(
      session: session,
      checkPermit: () async => permit ?? PermitCheck.valid(),
      heartbeat: heartbeat ?? () async {},
    );
  }

  test('un 402 del servidor bloquea inmediatamente con su detalle', () {
    final guard = makeGuard();
    addTearDown(guard.dispose);

    guard.onServerError(_licenseError('Licencia vencida. Renueve.'));

    expect(guard.isBlocked, isTrue);
    expect(guard.block!.kind, LicenseBlockKind.license);
    expect(guard.block!.message, 'Licencia vencida. Renueve.');
  });

  test('un error que no es de licencia no bloquea la app', () {
    final guard = makeGuard();
    addTearDown(guard.dispose);

    guard.onServerError(
      ApiException(statusCode: 422, code: 'X', detail: 'dato inválido'),
    );

    expect(guard.isBlocked, isFalse);
  });

  test('retry limpia el bloqueo cuando el heartbeat vuelve a responder',
      () async {
    final guard = makeGuard();
    addTearDown(guard.dispose);
    guard.onServerError(_licenseError());

    await guard.retry();

    expect(guard.isBlocked, isFalse);
  });

  test('un heartbeat con 402 bloquea como licencia', () async {
    final guard = makeGuard(
      heartbeat: () async => throw _licenseError('Suspendida.'),
    );
    addTearDown(guard.dispose);

    await guard.validateNow();

    expect(guard.isBlocked, isTrue);
    expect(guard.block!.kind, LicenseBlockKind.license);
    expect(guard.block!.message, 'Suspendida.');
  });

  test('sin red con permiso vigente no bloquea', () async {
    final guard = makeGuard(
      heartbeat: () async => throw ApiException.network('Sin conexión.'),
    );
    addTearDown(guard.dispose);

    await guard.validateNow();

    expect(guard.isBlocked, isFalse);
  });

  test('sin red con permiso vencido bloquea por falta de permiso offline',
      () async {
    final guard = makeGuard(
      permit: PermitCheck.invalid(PermitFailure.expired),
      heartbeat: () async => throw ApiException.network('Sin conexión.'),
    );
    addTearDown(guard.dispose);

    await guard.validateNow();

    expect(guard.isBlocked, isTrue);
    expect(guard.block!.kind, LicenseBlockKind.offlineNoPermit);
    expect(guard.block!.message, contains('permiso offline'));
  });

  test('reloj manipulado bloquea sin latido y retry fuerza la revalidación',
      () async {
    var heartbeats = 0;
    final guard = makeGuard(
      permit: PermitCheck.invalid(PermitFailure.clockTampered),
      heartbeat: () async {
        heartbeats++;
      },
    );
    addTearDown(guard.dispose);

    await guard.validateNow();

    expect(guard.isBlocked, isTrue);
    expect(guard.block!.kind, LicenseBlockKind.clockTampered);
    expect(heartbeats, 0);

    await guard.retry();

    expect(guard.isBlocked, isFalse);
    expect(heartbeats, 1);
  });

  test('una caída de red no rebaja un bloqueo de licencia del servidor',
      () async {
    final guard = makeGuard(
      heartbeat: () async => throw ApiException.network('Sin conexión.'),
    );
    addTearDown(guard.dispose);
    guard.onServerError(_licenseError('Licencia vencida.'));

    await guard.validateNow();

    expect(guard.isBlocked, isTrue);
    expect(guard.block!.kind, LicenseBlockKind.license);
  });

  test('una sesión vencida bloquea con aviso de sesión', () async {
    final guard = makeGuard(
      heartbeat: () async => throw ApiException(
        statusCode: 401,
        code: 'TOKEN_EXPIRED',
        detail: 'Sesión vencida',
      ),
    );
    addTearDown(guard.dispose);

    await guard.validateNow();

    expect(guard.isBlocked, isTrue);
    expect(guard.block!.kind, LicenseBlockKind.sessionExpired);
  });

  testWidgets('el guardia revalida periódicamente mientras está activo',
      (tester) async {
    var heartbeats = 0;
    final guard = makeGuard(
      heartbeat: () async {
        heartbeats++;
      },
    );
    addTearDown(guard.dispose);
    guard.start(interval: const Duration(minutes: 1));

    await tester.pump(const Duration(minutes: 1));
    await tester.pump();

    expect(heartbeats, 1);

    await tester.pump(const Duration(minutes: 1));
    await tester.pump();

    expect(heartbeats, 2);
    guard.dispose();
  });

  test('sin sesión iniciada no consulta el servidor ni bloquea', () async {
    session.accessToken = null;
    session.user = null;
    var heartbeats = 0;
    final guard = makeGuard(
      heartbeat: () async {
        heartbeats++;
      },
    );
    addTearDown(guard.dispose);

    await guard.validateNow();

    expect(heartbeats, 0);
    expect(guard.isBlocked, isFalse);
  });
}
