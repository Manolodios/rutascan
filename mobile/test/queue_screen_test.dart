import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rutiva/data/api_client.dart';
import 'package:rutiva/data/local_db.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/queue_owner.dart';
import 'package:rutiva/data/session_store.dart';
import 'package:rutiva/data/sync_engine.dart';
import 'package:rutiva/ui/queue_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _owner = QueueOwner(
  userId: 'user-a',
  licenseKey: 'RUTA-TEST-A',
  serverUrl: 'https://api.test',
);

SessionStore _session() {
  final session = SessionStore.instance;
  session.licenseKey = _owner.licenseKey;
  session.deviceUuid = 'device-1';
  session.accessToken = 'access-123';
  session.refreshToken = 'refresh-456';
  session.serverUrl = _owner.serverUrl;
  session.user = StoredUser(
    id: _owner.userId,
    cedula: '12345678',
    fullName: 'Conductor',
    role: 'DRIVER',
  );
  return session;
}

PendingScan _scan(String uuid) => PendingScan(
      scanUuid: uuid,
      qrCode: 'QR-1',
      action: 'DELIVER',
      latitude: 10.5,
      longitude: -71.5,
      gpsAccuracy: 5,
      scanTimestampUtc: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
      createdAt: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
    );

void main() {
  sqfliteFfiInit();

  testWidgets('la cola muestra los intentos de envío de un escaneo',
      (tester) async {
    final db = LocalDb.forTesting(databaseFactoryFfi);
    final session = _session();
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async => http.Response('{}', 200)),
      ),
      db: db,
    );

    await tester.runAsync(() async {
      await db.enqueuePendingScan(_scan('failed-scan'), owner: _owner);
      await db.markScanFailed(
        'failed-scan',
        'QR_INVALID: El código no es válido.',
        owner: _owner,
      );
      await db.enqueuePendingScan(_scan('pending-scan'), owner: _owner);
      await db.incrementScanAttempts(['pending-scan'], owner: _owner);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: QueueScreen(sync: sync, session: session)),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.textContaining('Intentos: 1'), findsNWidgets(2));

    await tester.runAsync(db.close);
    session.accessToken = null;
    session.refreshToken = null;
    session.user = null;
  });
}
