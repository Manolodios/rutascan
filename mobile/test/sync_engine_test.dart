import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rutiva/data/api_client.dart';
import 'package:rutiva/data/local_db.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/queue_owner.dart';
import 'package:rutiva/data/session_store.dart';
import 'package:rutiva/data/sync_engine.dart';
import 'package:rutiva/services/location_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _routeId = 'f2b6a7c8-1234-4abc-9def-0123456789ab';

ScanLocation _location() => ScanLocation(
      latitude: 10.5,
      longitude: -71.5,
      accuracy: 5,
      isMocked: false,
      capturedAtUtc: DateTime.utc(2026, 12, 15, 10),
    );

PendingScan _scan(
  String uuid, {
  String qr = 'QR-1',
  String? routeId,
  String? notes,
  String action = 'DELIVER',
  double accuracy = 5,
}) =>
    PendingScan(
      scanUuid: uuid,
      qrCode: qr,
      action: action,
      latitude: 10.5,
      longitude: -71.5,
      gpsAccuracy: accuracy,
      scanTimestampUtc: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
      rejectionReason: action == 'REJECT' ? 'DAMAGED' : null,
      rejectionNotes: notes,
      routeId: routeId,
      createdAt: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
    );

SessionStore _sessionFor(QueueOwner owner) {
  final session = SessionStore.instance;
  session.licenseKey = owner.licenseKey;
  session.deviceUuid = 'device-1';
  session.accessToken = 'access-123';
  session.refreshToken = 'refresh-456';
  session.accessExpiresAt =
      DateTime.now().toUtc().add(const Duration(hours: 1));
  session.serverUrl = owner.serverUrl;
  session.user = StoredUser(
    id: owner.userId,
    cedula: '12345678',
    fullName: 'Conductor',
    role: 'DRIVER',
  );
  session.licenseStatus = 'ACTIVE';
  session.graceExpiresAt =
      DateTime.now().toUtc().add(const Duration(days: 3));
  session.clockServerUtc = null;
  session.clockElapsedMs = null;
  session.clockBootCount = null;
  session.clockOffsetMs = null;
  session.clockHighWaterUtc = null;
  session.deviceWallHighWaterUtc = null;
  return session;
}

MockClient _acceptingClient(List<http.Request> requests) =>
    MockClient((request) async {
      requests.add(request);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final items = (body['items'] as List).cast<Map<String, dynamic>>();
      return http.Response(
        jsonEncode({
          'batch_id': 'batch-1',
          'received': items.length,
          'accepted': items.length,
          'rejected': 0,
          'duplicates': 0,
          'results': [
            for (final item in items)
              {
                'scan_uuid': item['scan_uuid'],
                'qr_code': item['qr_code'],
                'accepted': true,
                'duplicate': false,
                'message': 'ok',
              },
          ],
        }),
        200,
      );
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  final supportDir =
      Directory('${Directory.systemTemp.path}\\rutiva_attach_test');
  supportDir.createSync(recursive: true);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => supportDir.path,
  );
  tearDownAll(() {
    if (supportDir.existsSync()) {
      supportDir.deleteSync(recursive: true);
    }
  });

  const owner = QueueOwner(
    userId: 'user-a',
    licenseKey: 'RUTA-TEST-A',
    serverUrl: 'https://api.test',
  );

  late LocalDb db;
  late SessionStore session;

  setUp(() async {
    db = LocalDb.forTesting(databaseFactoryFfi);
    session = _sessionFor(owner);
  });

  tearDown(() async {
    await db.close();
    session.accessToken = null;
    session.refreshToken = null;
    session.user = null;
    session.licenseStatus = null;
    session.graceExpiresAt = null;
  });

  test('flush parte la cola en lotes de 100 y la drena completa', () async {
    final requests = <http.Request>[];
    final sync = SyncEngine(
      api: ApiClient(session, _acceptingClient(requests)),
      db: db,
    );

    for (var i = 0; i < 250; i++) {
      await db.enqueuePendingScan(
        _scan('scan-${i.toString().padLeft(4, '0')}'),
        owner: owner,
      );
    }

    await sync.flush(manual: true);

    final sizes = requests
        .map((r) => (jsonDecode(r.body)['items'] as List).length)
        .toList();
    expect(sizes, [100, 100, 50]);
    expect(await db.countPending(owner), 0);
  });

  test('flush aparta un ítem inválido y sincroniza los válidos', () async {
    final requests = <http.Request>[];
    final sync = SyncEngine(
      api: ApiClient(session, _acceptingClient(requests)),
      db: db,
    );
    await db.enqueuePendingScan(
      _scan('bad-scan', qr: 'x' * 256),
      owner: owner,
    );
    await db.enqueuePendingScan(_scan('good-scan'), owner: owner);

    await sync.flush(manual: true);

    final sent = requests.single.body;
    final items = (jsonDecode(sent)['items'] as List).cast<Map>();
    expect(items.map((i) => i['scan_uuid']), ['good-scan']);
    expect(await db.countPending(owner), 0);
    expect(await db.countFailed(owner), 1);
    final failed = await db.pendingScans(owner: owner, includeFailed: true);
    expect(failed.single.lastError, contains('QR_INVALID'));
  });

  test('un QR mayor a 255 se rechaza antes de llamar al servidor', () async {
    var calls = 0;
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          calls++;
          return http.Response('{}', 200);
        }),
      ),
      db: db,
    );

    await expectLater(
      sync.submitScan(
        qrCode: 'x' * 256,
        action: 'DELIVER',
        location: _location(),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.code, 'code', 'QR_INVALID'),
      ),
    );
    expect(calls, 0);
    expect(await db.countPending(owner), 0);
  });

  test('notas de rechazo mayores a 500 se rechazan localmente', () async {
    var calls = 0;
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          calls++;
          return http.Response('{}', 200);
        }),
      ),
      db: db,
    );

    await expectLater(
      sync.submitScan(
        qrCode: 'QR-1',
        action: 'REJECT',
        location: _location(),
        rejectionReason: 'DAMAGED',
        rejectionNotes: 'n' * 501,
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'REJECTION_NOTES_TOO_LONG'),
      ),
    );
    expect(calls, 0);
    expect(await db.countPending(owner), 0);
  });

  test('un 503 al escanear en vivo encola el escaneo', () async {
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient(
          (request) async => http.Response(
            jsonEncode({'detail': 'No disponible', 'code': 'UNAVAILABLE'}),
            503,
          ),
        ),
      ),
      db: db,
    );

    final outcome = await sync.submitScan(
      qrCode: 'QR-1',
      action: 'DELIVER',
      location: _location(),
    );

    expect(outcome.queued, isTrue);
    expect(await db.countPending(owner), 1);
    expect(await db.countFailed(owner), 0);
  });

  test('un 422 de negocio se propaga y no se encola', () async {
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient(
          (request) async => http.Response(
            jsonEncode({
              'detail': 'Producto fuera del manifiesto.',
              'code': 'ITEM_NOT_IN_MANIFEST',
            }),
            422,
          ),
        ),
      ),
      db: db,
    );

    await expectLater(
      sync.submitScan(
        qrCode: 'QR-1',
        action: 'DELIVER',
        location: _location(),
      ),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'ITEM_NOT_IN_MANIFEST')),
    );
    expect(await db.countPending(owner), 0);
    expect(await db.countFailed(owner), 0);
  });

  test('flush se recupera aunque online quede en false', () async {
    var down = true;
    final requests = <http.Request>[];
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          if (down) throw http.ClientException('sin red');
          requests.add(request);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final items = (body['items'] as List).cast<Map<String, dynamic>>();
          return http.Response(
            jsonEncode({
              'results': [
                for (final item in items)
                  {
                    'scan_uuid': item['scan_uuid'],
                    'qr_code': item['qr_code'],
                    'accepted': true,
                    'duplicate': false,
                    'message': 'ok',
                  },
              ],
            }),
            200,
          );
        }),
      ),
      db: db,
    );

    final queued = await sync.submitScan(
      qrCode: 'QR-1',
      action: 'DELIVER',
      location: _location(),
    );
    expect(queued.queued, isTrue);
    expect(sync.online, isFalse);

    down = false;
    await sync.flush();

    expect(requests, hasLength(1));
    expect(sync.online, isTrue);
    expect(await db.countPending(owner), 0);
  });

  test('un 503 en flush conserva la cola sin marcarla rechazada', () async {
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient(
          (request) async => http.Response(
            jsonEncode({'detail': 'No disponible', 'code': 'UNAVAILABLE'}),
            503,
          ),
        ),
      ),
      db: db,
    );
    await db.enqueuePendingScan(_scan('scan-0001'), owner: owner);

    await sync.flush(manual: true);

    expect(await db.countPending(owner), 1);
    expect(await db.countFailed(owner), 0);
    expect(sync.lastSyncError, isNotNull);
  });

  test('route_id viaja en el escaneo en vivo y en el lote offline', () async {
    final liveBodies = <Map<String, dynamic>>[];
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          if (request.url.path.endsWith('/deliveries/scan')) {
            liveBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response(
              jsonEncode({'accepted': true, 'message': 'ok'}),
              200,
            );
          }
          liveBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
          final items =
              (liveBodies.last['items'] as List).cast<Map<String, dynamic>>();
          return http.Response(
            jsonEncode({
              'results': [
                for (final item in items)
                  {
                    'scan_uuid': item['scan_uuid'],
                    'qr_code': item['qr_code'],
                    'accepted': true,
                    'duplicate': false,
                    'message': 'ok',
                  },
              ],
            }),
            200,
          );
        }),
      ),
      db: db,
    );

    await sync.submitScan(
      qrCode: 'QR-LIVE',
      action: 'DELIVER',
      location: _location(),
      routeId: _routeId,
    );
    await db.enqueuePendingScan(
      _scan('offline-scan', qr: 'QR-OFFLINE', routeId: _routeId),
      owner: owner,
    );
    await sync.flush(manual: true);

    expect(liveBodies.first['route_id'], _routeId);
    final batchItems =
        (liveBodies.last['items'] as List).cast<Map<String, dynamic>>();
    expect(batchItems.single['route_id'], _routeId);
  });

  test('la cola de otro usuario no se cuenta ni se envía', () async {
    final requests = <http.Request>[];
    final sync = SyncEngine(
      api: ApiClient(session, _acceptingClient(requests)),
      db: db,
    );
    await db.enqueuePendingScan(_scan('owner-a-scan'), owner: owner);

    const other = QueueOwner(
      userId: 'user-b',
      licenseKey: 'RUTA-TEST-B',
      serverUrl: 'https://api.test',
    );
    _sessionFor(other);
    await sync.refreshCounters();
    expect(await sync.pendingScans(includeFailed: true), isEmpty);
    await sync.flush(manual: true);

    expect(requests, isEmpty);
    expect(sync.pendingCount, 0);
    expect(await db.countPending(owner), 1);
    expect(await db.countPending(other), 0);

    _sessionFor(owner);
    await sync.refreshCounters();
    expect(
      (await sync.pendingScans(includeFailed: true)).single.scanUuid,
      'owner-a-scan',
    );
  });

  test('si el refresh falla por red, el escaneo se encola en vez de perderse',
      () async {
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          if (request.url.path.endsWith('/deliveries/scan')) {
            return http.Response(
              jsonEncode({'detail': 'Token vencido', 'code': 'TOKEN_EXPIRED'}),
              401,
            );
          }
          if (request.url.path.endsWith('/auth/refresh')) {
            throw http.ClientException('sin red');
          }
          return http.Response('{}', 200);
        }),
      ),
      db: db,
    );

    final outcome = await sync.submitScan(
      qrCode: 'QR-1',
      action: 'DELIVER',
      location: _location(),
    );

    expect(outcome.queued, isTrue);
    expect(await db.countPending(owner), 1);
  });

  final podBytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);

  test('attachPod sin red guarda la evidencia en la cola local', () async {
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          throw http.ClientException('sin red');
        }),
      ),
      db: db,
    );

    final result = await sync.attachPod(
      scanUuid: 'pod-offline-scan',
      kind: 'signature',
      bytes: podBytes,
    );

    expect(result.queuedOffline, isTrue);
    expect(result.storedOnServer, isFalse);
    expect(await db.countPodPending(owner), 1);
  });

  test('attachPod inyecta la URL en el escaneo aún en cola', () async {
    await db.enqueuePendingScan(_scan('pod-inject-scan'), owner: owner);
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          if (request.url.path.endsWith('/pod')) {
            return http.Response(
              jsonEncode({'url': '/api/v1/pod/abc.png', 'kind': 'signature'}),
              200,
            );
          }
          if (request.url.path.endsWith('/pod-attach')) {
            return http.Response(
              jsonEncode(
                  {'detail': 'Escaneo no encontrado', 'code': 'NOT_FOUND'}),
              404,
            );
          }
          return http.Response('{}', 200);
        }),
      ),
      db: db,
    );

    final result = await sync.attachPod(
      scanUuid: 'pod-inject-scan',
      kind: 'signature',
      bytes: podBytes,
    );

    expect(result.storedOnServer, isFalse);
    expect(result.queuedOffline, isFalse);
    final stored = (await db.pendingScans(owner: owner)).single;
    expect(stored.podSignatureUrl, '/api/v1/pod/abc.png');
    expect(await db.countPodPending(owner), 0);
  });

  test('attachPod confirmado por el servidor no deja cola local', () async {
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          if (request.url.path.endsWith('/pod')) {
            return http.Response(
              jsonEncode({'url': '/api/v1/pod/abc.png', 'kind': 'signature'}),
              200,
            );
          }
          return http.Response('{}', 200);
        }),
      ),
      db: db,
    );

    final result = await sync.attachPod(
      scanUuid: 'pod-live-scan',
      kind: 'photo',
      bytes: podBytes,
    );

    expect(result.storedOnServer, isTrue);
    expect(result.queuedOffline, isFalse);
    expect(await db.countPodPending(owner), 0);
  });

  test('un 404 al adjuntar evidencia huérfana borra la fila y el archivo',
      () async {
    final file = File('${supportDir.path}\\pod_404_orphan.png')
      ..writeAsBytesSync(podBytes);
    await db.addPodPending(
      PodPending(
        scanUuid: 'orphan-scan',
        kind: 'signature',
        localPath: file.path,
        createdAt: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
      ),
      owner: owner,
    );
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          if (request.url.path.endsWith('/pod')) {
            return http.Response(
              jsonEncode({
                'url': '/api/v1/pod/orphan.png',
                'kind': 'signature',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'detail': 'Escaneo no encontrado',
              'code': 'NOT_FOUND',
            }),
            404,
          );
        }),
      ),
      db: db,
    );

    await sync.flush(manual: true);

    expect(await db.countPodPending(owner), 0);
    expect(file.existsSync(), isFalse);
  });

  test('un error no transitorio al subir evidencia conserva fila y archivo',
      () async {
    final file = File('${supportDir.path}\\pod_402_keep.png')
      ..writeAsBytesSync(podBytes);
    await db.addPodPending(
      PodPending(
        scanUuid: 'licensed-scan',
        kind: 'photo',
        localPath: file.path,
        createdAt: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
      ),
      owner: owner,
    );
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient(
          (request) async => http.Response(
            jsonEncode({
              'detail': 'Licencia vencida',
              'code': 'SUBSCRIPTION_EXPIRED',
            }),
            402,
          ),
        ),
      ),
      db: db,
    );

    await sync.flush(manual: true);

    expect(await db.countPodPending(owner), 1);
    expect(file.existsSync(), isTrue);
  });

  test('cada intento fallido de sincronización incrementa attempt_count',
      () async {
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient(
          (request) async => http.Response(
            jsonEncode({'detail': 'No disponible', 'code': 'UNAVAILABLE'}),
            503,
          ),
        ),
      ),
      db: db,
    );
    await db.enqueuePendingScan(_scan('attempt-scan'), owner: owner);

    await sync.flush(manual: true);
    await sync.flush(manual: true);

    final stored =
        (await db.pendingScans(owner: owner, includeFailed: true)).single;
    expect(stored.attemptCount, 2);
  });

  test('un rechazo del servidor cuenta intentos y el reintento los acumula',
      () async {
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final items = (body['items'] as List).cast<Map<String, dynamic>>();
          return http.Response(
            jsonEncode({
              'results': [
                for (final item in items)
                  {
                    'scan_uuid': item['scan_uuid'],
                    'qr_code': item['qr_code'],
                    'accepted': false,
                    'duplicate': false,
                    'code': 'ITEM_NOT_IN_MANIFEST',
                    'message': 'Producto fuera.',
                  },
              ],
            }),
            200,
          );
        }),
      ),
      db: db,
    );
    await db.enqueuePendingScan(_scan('reject-scan'), owner: owner);

    await sync.flush(manual: true);
    var stored =
        (await db.pendingScans(owner: owner, includeFailed: true)).single;
    expect(stored.failed, isTrue);
    expect(stored.attemptCount, 1);

    await sync.retryFailedScan('reject-scan');
    stored = (await db.pendingScans(owner: owner, includeFailed: true)).single;
    expect(stored.failed, isTrue);
    expect(stored.attemptCount, 2);
  });

  test('un 402 al escanear avisa al guardia y no encola el escaneo', () async {
    final seen = <ApiException>[];
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient(
          (request) async => http.Response(
            jsonEncode({
              'detail': 'Licencia vencida. Renueve para continuar operando.',
              'code': 'SUBSCRIPTION_EXPIRED',
            }),
            402,
          ),
        ),
      ),
      db: db,
    );
    sync.onLicenseError = seen.add;

    await expectLater(
      sync.submitScan(
        qrCode: 'QR-1',
        action: 'DELIVER',
        location: _location(),
      ),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'SUBSCRIPTION_EXPIRED'),
      ),
    );

    expect(seen, hasLength(1));
    expect(await db.countPending(owner), 0);
  });

  test('sin permiso offline vigente no encola escaneos nuevos', () async {
    session.graceExpiresAt =
        DateTime.now().toUtc().subtract(const Duration(minutes: 1));
    final seen = <ApiException>[];
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient((request) async {
          throw http.ClientException('sin red');
        }),
      ),
      db: db,
    );
    sync.onLicenseError = seen.add;

    await expectLater(
      sync.submitScan(
        qrCode: 'QR-1',
        action: 'DELIVER',
        location: _location(),
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 402)
            .having((e) => e.code, 'code', 'OFFLINE_PERMIT_EXPIRED'),
      ),
    );

    expect(seen, hasLength(1));
    expect(await db.countPending(owner), 0);
  });

  test('un 402 en flush avisa al guardia y conserva la cola', () async {
    final seen = <ApiException>[];
    final sync = SyncEngine(
      api: ApiClient(
        session,
        MockClient(
          (request) async => http.Response(
            jsonEncode({
              'detail': 'Suscripción suspendida.',
              'code': 'SUBSCRIPTION_SUSPENDED',
            }),
            402,
          ),
        ),
      ),
      db: db,
    );
    sync.onLicenseError = seen.add;
    await db.enqueuePendingScan(_scan('scan-402'), owner: owner);

    await sync.flush(manual: true);

    expect(seen, isNotEmpty);
    expect(seen.single.statusCode, 402);
    expect(await db.countPending(owner), 1);
  });

  test('isTransient clasifica red, throttling y errores 5xx', () {
    for (final status in [0, 408, 425, 429, 500, 502, 503, 504]) {
      expect(
        ApiException(statusCode: status, code: 'X', detail: '').isTransient,
        isTrue,
        reason: 'status $status debe ser transitorio',
      );
    }
    for (final status in [400, 401, 403, 404, 409, 422]) {
      expect(
        ApiException(statusCode: status, code: 'X', detail: '').isTransient,
        isFalse,
        reason: 'status $status no debe ser transitorio',
      );
    }
  });
}
