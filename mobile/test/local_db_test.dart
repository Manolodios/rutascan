import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rutiva/data/local_db.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/queue_owner.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

QueueOwner _owner(String user) => QueueOwner(
      userId: user,
      licenseKey: 'RUTA-TEST-$user',
      serverUrl: 'https://api.test',
    );

PendingScan _scan(
  String uuid, {
  String qr = 'QR-1',
  String? routeId,
  String? notes,
  String action = 'DELIVER',
}) =>
    PendingScan(
      scanUuid: uuid,
      qrCode: qr,
      action: action,
      latitude: 10.5,
      longitude: -71.5,
      gpsAccuracy: 5,
      scanTimestampUtc: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
      rejectionReason: action == 'REJECT' ? 'DAMAGED' : null,
      rejectionNotes: notes,
      routeId: routeId,
      createdAt: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
    );

PodPending _pod(String uuid, {String kind = 'signature'}) => PodPending(
      scanUuid: uuid,
      kind: kind,
      localPath: '${Directory.systemTemp.path}\\pod_$uuid.png',
      createdAt: DateTime.utc(2026, 12, 15, 10).toIso8601String(),
    );

const _v1Schema = [
  '''
    CREATE TABLE pending_scans (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      scan_uuid TEXT NOT NULL UNIQUE,
      qr_code TEXT NOT NULL,
      action TEXT NOT NULL,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL,
      gps_accuracy REAL,
      scan_timestamp_utc TEXT NOT NULL,
      rejection_reason TEXT,
      rejection_notes TEXT,
      pod_signature_url TEXT,
      pod_photo_url TEXT,
      failed INTEGER NOT NULL DEFAULT 0,
      last_error TEXT,
      attempt_count INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
  ''',
  '''
    CREATE TABLE pod_pending (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      scan_uuid TEXT NOT NULL,
      kind TEXT NOT NULL,
      local_path TEXT NOT NULL,
      created_at TEXT NOT NULL
    )
  ''',
  '''
    CREATE TABLE manifest_cache (
      id INTEGER PRIMARY KEY,
      payload TEXT NOT NULL,
      cached_at TEXT NOT NULL
    )
  ''',
];

void main() {
  sqfliteFfiInit();

  test('cada dueño solo ve y borra su propia cola', () async {
    final db = LocalDb.forTesting(databaseFactoryFfi);
    addTearDown(db.close);
    final a = _owner('a');
    final b = _owner('b');

    await db.enqueuePendingScan(_scan('scan-a'), owner: a);
    await db.enqueuePendingScan(_scan('scan-b'), owner: b);
    await db.addPodPending(_pod('scan-a'), owner: a);
    await db.addPodPending(_pod('scan-b', kind: 'photo'), owner: b);

    expect(
      (await db.pendingScans(owner: a)).map((s) => s.scanUuid),
      ['scan-a'],
    );
    expect(
      (await db.pendingScans(owner: b)).map((s) => s.scanUuid),
      ['scan-b'],
    );
    expect(await db.countPending(a), 1);
    expect(await db.countPodPending(a), 1);
    expect((await db.podPendings(owner: a)).single.scanUuid, 'scan-a');

    await db.deleteScan('scan-b', owner: a);
    expect(await db.countPending(b), 1);

    final podA = (await db.podPendings(owner: a)).single;
    await db.deletePodPending(podA.id!, owner: b);
    expect(await db.countPodPending(a), 1);
    await db.deletePodPending(podA.id!, owner: a);
    expect(await db.countPodPending(a), 0);

    await db.deleteScan('scan-a', owner: a);
    await db.deleteScan('scan-b', owner: b);
  });

  test('route_id se guarda y se recupera de la cola', () async {
    final db = LocalDb.forTesting(databaseFactoryFfi);
    addTearDown(db.close);
    final owner = _owner('a');

    await db.enqueuePendingScan(
      _scan('scan-route', routeId: 'f2b6a7c8-1234-4abc-9def-0123456789ab'),
      owner: owner,
    );

    final stored = (await db.pendingScans(owner: owner)).single;
    expect(stored.routeId, 'f2b6a7c8-1234-4abc-9def-0123456789ab');
    expect(
      stored.toScanItemJson()['route_id'],
      'f2b6a7c8-1234-4abc-9def-0123456789ab',
    );
  });

  test('markScanFailed incrementa attempt_count y clearScanFailure lo conserva',
      () async {
    final db = LocalDb.forTesting(databaseFactoryFfi);
    addTearDown(db.close);
    final a = _owner('a');
    final b = _owner('b');
    await db.enqueuePendingScan(_scan('scan-a'), owner: a);
    await db.enqueuePendingScan(_scan('scan-b'), owner: b);

    await db.markScanFailed('scan-a', 'QR_INVALID: malo', owner: a);
    expect(
      (await db.pendingScans(owner: a, includeFailed: true))
          .single
          .attemptCount,
      1,
    );
    expect(
      (await db.pendingScans(owner: b, includeFailed: true))
          .single
          .attemptCount,
      0,
    );

    await db.markScanFailed('scan-a', 'QR_INVALID: malo', owner: a);
    await db.clearScanFailure('scan-a', owner: a);
    final stored = (await db.pendingScans(owner: a)).single;
    expect(stored.failed, isFalse);
    expect(stored.lastError, isNull);
    expect(stored.attemptCount, 2);
  });

  test('incrementScanAttempts solo toca filas del dueño', () async {
    final db = LocalDb.forTesting(databaseFactoryFfi);
    addTearDown(db.close);
    final a = _owner('a');
    final b = _owner('b');
    await db.enqueuePendingScan(_scan('scan-a1'), owner: a);
    await db.enqueuePendingScan(_scan('scan-a2'), owner: a);
    await db.enqueuePendingScan(_scan('scan-b1'), owner: b);

    await db.incrementScanAttempts(['scan-a1', 'scan-a2', 'scan-b1'], owner: a);

    expect(
      (await db.pendingScans(owner: a)).map((s) => s.attemptCount),
      [1, 1],
    );
    expect(
      (await db.pendingScans(owner: b)).single.attemptCount,
      0,
    );
  });

  test('la caché del manifiesto solo se ve para su dueño', () async {
    final db = LocalDb.forTesting(databaseFactoryFfi);
    addTearDown(db.close);
    final a = _owner('a');
    final b = _owner('b');

    await db.cacheManifest('payload-a', owner: a);
    await db.cacheManifest('payload-b', owner: b);

    expect(await db.cachedManifest(owner: a), 'payload-a');
    expect(await db.cachedManifest(owner: b), 'payload-b');

    await db.cacheManifest('payload-a2', owner: a);
    expect(await db.cachedManifest(owner: a), 'payload-a2');
    expect(await db.cachedManifest(owner: b), 'payload-b');
  });

  test('la caché heredada sin dueño no se adopta al migrar', () async {
    final dir = await Directory.systemTemp.createTemp('rutiva_db_');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'rutascan_local.db');

    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE manifest_cache (
              id INTEGER PRIMARY KEY,
              payload TEXT NOT NULL,
              cached_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    await legacy.insert('manifest_cache', {
      'id': 1,
      'payload': '{"route":{"id":"route-legacy"}}',
      'cached_at': DateTime.utc(2026, 12, 14, 9).toIso8601String(),
    });
    await legacy.close();

    final db = LocalDb.forTesting(databaseFactoryFfi, path: path);
    addTearDown(db.close);

    expect(await db.cachedManifest(owner: _owner('a')), isNull);
  });

  test('migra una base v1 y adopta la cola heredada', () async {
    final dir = await Directory.systemTemp.createTemp('rutiva_db_');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'rutascan_local.db');

    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          for (final sql in _v1Schema) {
            await db.execute(sql);
          }
        },
      ),
    );
    await legacy.insert('pending_scans', {
      'scan_uuid': 'legacy-scan',
      'qr_code': 'QR-LEGACY',
      'action': 'DELIVER',
      'latitude': 10.0,
      'longitude': -71.0,
      'scan_timestamp_utc': DateTime.utc(2026, 12, 14, 9).toIso8601String(),
      'created_at': DateTime.utc(2026, 12, 14, 9).toIso8601String(),
    });
    await legacy.insert('pod_pending', {
      'scan_uuid': 'legacy-scan',
      'kind': 'signature',
      'local_path': 'legacy.png',
      'created_at': DateTime.utc(2026, 12, 14, 9).toIso8601String(),
    });
    await legacy.close();

    final db = LocalDb.forTesting(databaseFactoryFfi, path: path);
    addTearDown(db.close);
    final owner = _owner('a');

    await db.claimLegacyQueue(owner);

    final scans = await db.pendingScans(owner: owner);
    expect(scans.single.scanUuid, 'legacy-scan');
    expect(scans.single.routeId, isNull);
    expect(await db.countPodPending(owner), 1);

    await db.enqueuePendingScan(
      _scan('new-scan', routeId: 'f2b6a7c8-1234-4abc-9def-0123456789ab'),
      owner: owner,
    );
    expect(
      (await db.pendingScans(owner: owner))
          .firstWhere((s) => s.scanUuid == 'new-scan')
          .routeId,
      'f2b6a7c8-1234-4abc-9def-0123456789ab',
    );
  });
}
