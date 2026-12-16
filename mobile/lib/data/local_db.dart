import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';
import 'queue_owner.dart';

/// Local SQLite database: offline scan queue, pending proof-of-delivery files
/// and the last known manifest (so drivers can work with zero signal).
///
/// Every queue row carries its owner (user + license + backend). The same
/// phone can be used by different drivers without leaking or syncing each
/// other's scans.
class LocalDb {
  LocalDb._()
      : _factory = null,
        _path = null;

  /// Test-only constructor: allows an FFI factory and an isolated database
  /// path instead of the Android sqflite plugin.
  LocalDb.forTesting(DatabaseFactory factory, {String? path})
      : _factory = factory,
        _path = path ?? inMemoryDatabasePath;

  static final LocalDb instance = LocalDb._();

  static const _schemaVersion = 3;

  final DatabaseFactory? _factory;
  final String? _path;
  Database? _db;

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = _path ?? join(await getDatabasesPath(), 'rutascan_local.db');
    final options = OpenDatabaseOptions(
      version: _schemaVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return (_factory ?? databaseFactory).openDatabase(path, options: options);
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    await db?.close();
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE pending_scans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        scan_uuid TEXT NOT NULL UNIQUE,
        qr_code TEXT NOT NULL,
        action TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        gps_accuracy REAL,
        scan_timestamp_utc TEXT NOT NULL,
        route_id TEXT,
        rejection_reason TEXT,
        rejection_notes TEXT,
        pod_signature_url TEXT,
        pod_photo_url TEXT,
        failed INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        attempt_count INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        owner_user_id TEXT NOT NULL DEFAULT '',
        owner_license_key TEXT NOT NULL DEFAULT '',
        owner_server_url TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE pod_pending (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        scan_uuid TEXT NOT NULL,
        kind TEXT NOT NULL,
        local_path TEXT NOT NULL,
        created_at TEXT NOT NULL,
        owner_user_id TEXT NOT NULL DEFAULT '',
        owner_license_key TEXT NOT NULL DEFAULT '',
        owner_server_url TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute(_manifestCacheDdl('manifest_cache'));
    await _createOwnerIndexes(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      for (final table in ['pending_scans', 'pod_pending']) {
        await db.execute(
          "ALTER TABLE $table ADD COLUMN owner_user_id TEXT NOT NULL DEFAULT ''",
        );
        await db.execute(
          "ALTER TABLE $table ADD COLUMN owner_license_key TEXT NOT NULL DEFAULT ''",
        );
        await db.execute(
          "ALTER TABLE $table ADD COLUMN owner_server_url TEXT NOT NULL DEFAULT ''",
        );
      }
      await db.execute('ALTER TABLE pending_scans ADD COLUMN route_id TEXT');
      await _createOwnerIndexes(db);
    }
    if (oldVersion < 3) {
      // The cached manifest had no owner: its driver is unknown, so it is
      // discarded instead of being adopted by whoever logs in next.
      await db.execute('DROP TABLE IF EXISTS manifest_cache_new');
      await db.execute(_manifestCacheDdl('manifest_cache_new'));
      await db.execute('DROP TABLE manifest_cache');
      await db.execute(
        'ALTER TABLE manifest_cache_new RENAME TO manifest_cache',
      );
    }
  }

  static String _manifestCacheDdl(String table) => '''
      CREATE TABLE $table (
        owner_user_id TEXT NOT NULL,
        owner_license_key TEXT NOT NULL,
        owner_server_url TEXT NOT NULL,
        payload TEXT NOT NULL,
        cached_at TEXT NOT NULL,
        PRIMARY KEY (owner_user_id, owner_license_key, owner_server_url)
      )
    ''';

  Future<void> _createOwnerIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX idx_pending_scans_owner
      ON pending_scans(
        owner_user_id, owner_license_key, owner_server_url, failed, id
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_pod_pending_owner
      ON pod_pending(owner_user_id, owner_license_key, owner_server_url, id)
    ''');
  }

  // ------------------------------------------------------------ scan queue --
  Future<void> enqueuePendingScan(
    PendingScan scan, {
    required QueueOwner owner,
  }) async {
    final db = await _database;
    await db.insert(
      'pending_scans',
      {...scan.toRow(), ...owner.toColumns()},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<PendingScan>> pendingScans({
    required QueueOwner owner,
    bool includeFailed = false,
    int? limit,
  }) async {
    final db = await _database;
    final where = includeFailed
        ? owner.whereClause
        : '${owner.whereClause} AND failed = 0';
    final rows = await db.query(
      'pending_scans',
      where: where,
      whereArgs: owner.whereArgs,
      orderBy: 'id ASC',
      limit: limit,
    );
    return rows.map(PendingScan.fromRow).toList(growable: false);
  }

  Future<int> countPending(QueueOwner owner) async {
    final db = await _database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM pending_scans '
      'WHERE ${owner.whereClause} AND failed = 0',
      owner.whereArgs,
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<int> countFailed(QueueOwner owner) async {
    final db = await _database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM pending_scans '
      'WHERE ${owner.whereClause} AND failed = 1',
      owner.whereArgs,
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<void> deleteScan(
    String scanUuid, {
    required QueueOwner owner,
  }) async {
    final db = await _database;
    await db.delete(
      'pending_scans',
      where: 'scan_uuid = ? AND ${owner.whereClause}',
      whereArgs: [scanUuid, ...owner.whereArgs],
    );
  }

  Future<void> markScanFailed(
    String scanUuid,
    String error, {
    required QueueOwner owner,
  }) async {
    final db = await _database;
    await db.rawUpdate(
      'UPDATE pending_scans SET failed = 1, last_error = ?, '
      'attempt_count = attempt_count + 1 '
      'WHERE scan_uuid = ? AND ${owner.whereClause}',
      [error, scanUuid, ...owner.whereArgs],
    );
  }

  /// Counts one failed send attempt for each scan still in the queue.
  Future<void> incrementScanAttempts(
    Iterable<String> scanUuids, {
    required QueueOwner owner,
  }) async {
    final uuids = scanUuids.toList(growable: false);
    if (uuids.isEmpty) return;
    final db = await _database;
    final placeholders = List.filled(uuids.length, '?').join(', ');
    await db.rawUpdate(
      'UPDATE pending_scans SET attempt_count = attempt_count + 1 '
      'WHERE scan_uuid IN ($placeholders) AND ${owner.whereClause}',
      [...uuids, ...owner.whereArgs],
    );
  }

  Future<void> clearScanFailure(
    String scanUuid, {
    required QueueOwner owner,
  }) async {
    final db = await _database;
    await db.update(
      'pending_scans',
      {'failed': 0, 'last_error': null},
      where: 'scan_uuid = ? AND ${owner.whereClause}',
      whereArgs: [scanUuid, ...owner.whereArgs],
    );
  }

  /// Injects a previously uploaded PoD URL into a queued scan so it travels
  /// with the offline batch. Returns false when the scan is no longer queued.
  Future<bool> injectPodUrl(
    String scanUuid,
    String kind,
    String url, {
    required QueueOwner owner,
  }) async {
    final db = await _database;
    final column = kind == 'signature' ? 'pod_signature_url' : 'pod_photo_url';
    final updated = await db.update(
      'pending_scans',
      {column: url},
      where: 'scan_uuid = ? AND failed = 0 AND ${owner.whereClause}',
      whereArgs: [scanUuid, ...owner.whereArgs],
    );
    return updated > 0;
  }

  /// Rows created before schema v2 have no owner. They are adopted by the
  /// first authenticated session that opens the queue, exactly once.
  Future<void> claimLegacyQueue(QueueOwner owner) async {
    final db = await _database;
    for (final table in ['pending_scans', 'pod_pending']) {
      await db.update(
        table,
        owner.toColumns(),
        where: "owner_user_id = ''",
      );
    }
  }

  // ------------------------------------------------------------- pod queue --
  Future<void> addPodPending(
    PodPending pod, {
    required QueueOwner owner,
  }) async {
    final db = await _database;
    await db.insert('pod_pending', {...pod.toRow(), ...owner.toColumns()});
  }

  Future<List<PodPending>> podPendings({required QueueOwner owner}) async {
    final db = await _database;
    final rows = await db.query(
      'pod_pending',
      where: owner.whereClause,
      whereArgs: owner.whereArgs,
      orderBy: 'id ASC',
    );
    return rows.map(PodPending.fromRow).toList(growable: false);
  }

  Future<int> countPodPending(QueueOwner owner) async {
    final db = await _database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM pod_pending WHERE ${owner.whereClause}',
      owner.whereArgs,
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<void> deletePodPending(
    int id, {
    required QueueOwner owner,
  }) async {
    final db = await _database;
    await db.delete(
      'pod_pending',
      where: 'id = ? AND ${owner.whereClause}',
      whereArgs: [id, ...owner.whereArgs],
    );
  }

  // -------------------------------------------------------- manifest cache --
  Future<void> cacheManifest(
    String payload, {
    required QueueOwner owner,
  }) async {
    final db = await _database;
    await db.insert(
      'manifest_cache',
      {
        ...owner.toColumns(),
        'payload': payload,
        'cached_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> cachedManifest({required QueueOwner owner}) async {
    final db = await _database;
    final rows = await db.query(
      'manifest_cache',
      where: owner.whereClause,
      whereArgs: owner.whereArgs,
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['payload'] as String?;
  }
}
