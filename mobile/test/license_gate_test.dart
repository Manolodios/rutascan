import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutiva/data/license_guard.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/permit_verifier.dart';
import 'package:rutiva/data/session_store.dart';
import 'package:rutiva/ui/license_gate.dart';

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
  return session;
}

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

  testWidgets('un 402 tapa la pantalla actual y permite reintentar',
      (tester) async {
    var heartbeats = 0;
    var loggedOut = 0;
    final guard = LicenseGuard(
      session: session,
      checkPermit: () async => PermitCheck.valid(),
      heartbeat: () async {
        heartbeats++;
      },
    );
    addTearDown(guard.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: LicenseGate(
          guard: guard,
          onLogout: () async {
            loggedOut++;
          },
          child: const Scaffold(body: Center(child: Text('Panel operativo'))),
        ),
      ),
    );
    expect(find.text('Panel operativo'), findsOneWidget);
    expect(find.byType(LicenseBlockedView), findsNothing);

    guard.onServerError(
      ApiException(
        statusCode: 402,
        code: 'SUBSCRIPTION_EXPIRED',
        detail: 'Licencia vencida. Renueve para continuar operando.',
      ),
    );
    await tester.pump();

    expect(find.byType(LicenseBlockedView), findsOneWidget);
    expect(find.text('Licencia no disponible'), findsOneWidget);
    expect(
      find.text('Licencia vencida. Renueve para continuar operando.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(heartbeats, 1);
    expect(find.byType(LicenseBlockedView), findsNothing);
    expect(find.text('Panel operativo'), findsOneWidget);

    guard.onServerError(
      ApiException(statusCode: 402, code: 'SUBSCRIPTION_EXPIRED', detail: 'x'),
    );
    await tester.pump();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pump();
    expect(loggedOut, 1);
  });

  testWidgets('sin bloqueo muestra el contenido normal', (tester) async {
    final guard = LicenseGuard(
      session: session,
      checkPermit: () async => PermitCheck.valid(),
      heartbeat: () async {},
    );
    addTearDown(guard.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: LicenseGate(
          guard: guard,
          onLogout: () async {},
          child: const Scaffold(body: Center(child: Text('Contenido'))),
        ),
      ),
    );

    expect(find.text('Contenido'), findsOneWidget);
    expect(find.byType(LicenseBlockedView), findsNothing);
  });
}
