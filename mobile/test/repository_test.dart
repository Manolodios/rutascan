import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rutiva/data/api_client.dart';
import 'package:rutiva/data/local_db.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/queue_owner.dart';
import 'package:rutiva/data/repository.dart';
import 'package:rutiva/data/session_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

SessionStore _sessionFor(QueueOwner owner) {
  final session = SessionStore.instance;
  session.licenseKey = owner.licenseKey;
  session.deviceUuid = 'device-1';
  session.accessToken = 'access-123';
  session.refreshToken = 'refresh-456';
  session.serverUrl = owner.serverUrl;
  session.user = StoredUser(
    id: owner.userId,
    cedula: '12345678',
    fullName: 'Conductor',
    role: 'DRIVER',
  );
  return session;
}

const _ownerA = QueueOwner(
  userId: 'user-a',
  licenseKey: 'RUTA-TEST-A',
  serverUrl: 'https://api.test',
);

const _ownerB = QueueOwner(
  userId: 'user-b',
  licenseKey: 'RUTA-TEST-B',
  serverUrl: 'https://api.test',
);

String _manifestPayload(String routeId) => jsonEncode({
      'route': {
        'id': routeId,
        'route_date': '2026-12-15',
        'status': 'PENDING',
      },
      'items': <dynamic>[],
      'counts': <String, dynamic>{},
    });

void main() {
  sqfliteFfiInit();

  late LocalDb db;
  late SessionStore session;

  setUp(() async {
    db = LocalDb.forTesting(databaseFactoryFfi);
    session = _sessionFor(_ownerA);
  });

  tearDown(() async {
    await db.close();
    session.accessToken = null;
    session.refreshToken = null;
    session.user = null;
    session.licenseKey = null;
  });

  Repository offlineRepository() => Repository(
        api: ApiClient(
          session,
          MockClient((request) async {
            throw http.ClientException('sin red');
          }),
        ),
        session: session,
        db: db,
      );

  test('sin red, el mismo usuario sí recupera su manifiesto cacheado',
      () async {
    await db.cacheManifest(_manifestPayload('route-a'), owner: _ownerA);

    final data = await offlineRepository().fetchManifest();

    expect(data.routeId, 'route-a');
    expect(data.fromCache, isTrue);
  });

  test('sin red, otro usuario no recibe el manifiesto cacheado del anterior',
      () async {
    await db.cacheManifest(_manifestPayload('route-a'), owner: _ownerA);
    _sessionFor(_ownerB);

    await expectLater(
      offlineRepository().fetchManifest(),
      throwsA(isA<ApiException>()),
    );
  });
}
