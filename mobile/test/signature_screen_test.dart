import 'dart:convert';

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
import 'package:rutiva/ui/signature_screen.dart';
import 'package:signature/signature.dart';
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

void main() {
  sqfliteFfiInit();

  testWidgets(
    'tras guardar la firma la pantalla se cierra aunque el escaneo siga en cola',
    (tester) async {
      final db = LocalDb.forTesting(databaseFactoryFfi);
      final session = _session();
      final sync = SyncEngine(
        api: ApiClient(
          session,
          MockClient((request) async {
            if (request.url.path.endsWith('/pod')) {
              return http.Response(
                jsonEncode({
                  'url': '/api/v1/pod/abc.png',
                  'kind': 'signature',
                }),
                200,
              );
            }
            if (request.url.path.endsWith('/pod-attach')) {
              return http.Response(
                jsonEncode({
                  'detail': 'Escaneo no encontrado',
                  'code': 'NOT_FOUND',
                }),
                404,
              );
            }
            return http.Response('{}', 200);
          }),
        ),
        db: db,
      );

      await tester.runAsync(() async {
        await db.enqueuePendingScan(
          PendingScan(
            scanUuid: 'pod-inject-scan',
            qrCode: 'QR-1',
            action: 'DELIVER',
            latitude: 10.5,
            longitude: -71.5,
            gpsAccuracy: 5,
            scanTimestampUtc: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
            createdAt: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
          ),
          owner: _owner,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SignatureScreen(scanUuid: 'pod-inject-scan', sync: sync),
        ),
      );

      await tester.drag(find.byType(Signature), const Offset(40, 20));
      await tester.pump();

      await tester.runAsync(() async {
        await tester.tap(find.text('GUARDAR FIRMA'));
        await Future<void>.delayed(const Duration(milliseconds: 1500));
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('GUARDAR FIRMA'), findsNothing);

      await tester.runAsync(db.close);
      session.accessToken = null;
      session.refreshToken = null;
      session.user = null;
    },
  );
}
