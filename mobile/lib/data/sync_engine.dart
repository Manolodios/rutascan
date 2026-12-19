import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/config.dart';
import '../services/device_clock.dart';
import '../services/location_service.dart';
import 'api_client.dart';
import 'local_db.dart';
import 'models.dart';
import 'permit_verifier.dart';
import 'queue_owner.dart';

/// Offline-first synchronization engine.
///
/// * live scans go straight to the server when connectivity looks good
/// * otherwise (or when the request fails mid-flight) they are queued in the
///   local database with their client-generated `scan_uuid`
/// * the queue is drained in batches (`sync-batch`), item by item
/// * PoD artifacts are uploaded and attached afterwards (`pod` +
///   `pod-attach`), or injected into still-queued scans
///
/// Queue rows are scoped to the authenticated [QueueOwner]; switching users
/// on the same phone never reads, counts or uploads another driver's scans.
class SyncEngine extends ChangeNotifier {
  SyncEngine({required this.api, required this.db});

  final ApiClient api;
  final LocalDb db;
  final Connectivity _connectivity = Connectivity();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _autoTimer;
  Timer? _retryTimer;

  bool _started = false;
  bool _online = true;
  bool _syncing = false;
  int _retryIndex = 0;

  bool get online => _online;
  bool get syncing => _syncing;
  int pendingCount = 0;
  int failedCount = 0;
  int podPendingCount = 0;
  DateTime? lastSyncAt;
  String? lastSyncError;

  /// Called whenever a license error surfaces while scanning or syncing, so
  /// the global UI guard can block the app immediately.
  void Function(ApiException error)? onLicenseError;

  bool get hasPending => pendingCount > 0 || podPendingCount > 0;

  QueueOwner? get _owner => QueueOwner.fromSession(api.session);

  Future<void> start() async {
    if (_started) return;
    _started = true;

    await onSessionChanged();

    try {
      final results = await _connectivity.checkConnectivity();
      _online = _isConnected(results);
    } catch (_) {
      _online = true; // assume online; live scan will fall back to the queue
    }

    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      final wasOffline = !_online;
      _online = _isConnected(results);
      notifyListeners();
      if (_online && wasOffline) flush();
    });

    _autoTimer = Timer.periodic(AppConfig.autoFlushInterval, (_) {
      if (_online && hasPending && !_syncing) flush();
    });
  }

  /// Must be called after login/logout so counters, PoD files and the legacy
  /// queue follow the session that is actually active.
  Future<void> onSessionChanged() async {
    final owner = _owner;
    if (owner != null) {
      await db.claimLegacyQueue(owner);
    }
    await refreshCounters();
  }

  bool _isConnected(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  // -------------------------------------------------------------- submitScan --

  /// Registers one physical scan. Returns the outcome (live or queued).
  /// Business errors (409/422/404) are re-thrown as [ApiException].
  Future<ScanOutcome> submitScan({
    required String qrCode,
    required String action,
    required ScanLocation location,
    String? routeId,
    String? rejectionReason,
    String? rejectionNotes,
  }) async {
    if (location.isMocked) {
      throw ApiException(
        statusCode: 422,
        code: 'MOCK_LOCATION_DETECTED',
        detail: 'Ubicación simulada detectada. Desactive el GPS falso.',
      );
    }

    final pending = PendingScan(
      scanUuid: const Uuid().v4(),
      qrCode: qrCode,
      action: action,
      latitude: location.latitude,
      longitude: location.longitude,
      gpsAccuracy: location.accuracy,
      scanTimestampUtc: location.capturedAtUtc.toIso8601String(),
      routeId: routeId,
      rejectionReason: rejectionReason,
      rejectionNotes: rejectionNotes,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );

    final validationError = pending.validationError;
    if (validationError != null) {
      throw _validationException(validationError);
    }

    final owner = _owner;
    if (owner == null) {
      throw ApiException(
        statusCode: 401,
        code: 'SESSION_REQUIRED',
        detail: 'Inicie sesión para registrar escaneos.',
      );
    }

    if (_online) {
      try {
        final response = await api.postJson(
          '/api/v1/mobile/deliveries/scan',
          pending.toScanItemJson(),
        );
        return ScanOutcome(
          scanUuid: pending.scanUuid,
          ok: true,
          queued: false,
          duplicate: response['duplicate'] == true,
          routeCompleted: response['route_completed'] == true,
          message: (response['message'] as String?) ?? 'Escaneo registrado.',
          code: response['code'] as String?,
          productDescription: response['product_description'] as String?,
        );
      } on ApiException catch (e) {
        if (e.isLicense) {
          _reportLicenseError(e);
          rethrow;
        }
        // Business rule errors must reach the UI; connectivity, throttling
        // and 5xx errors are retried through the local queue.
        if (!e.isTransient) rethrow;
        if (e.isNetwork) {
          _online = false;
          notifyListeners();
        }
      }
    }

    await _ensureOfflinePermit();
    await db.enqueuePendingScan(pending, owner: owner);
    await refreshCounters();
    _scheduleRetry();
    return ScanOutcome(
      scanUuid: pending.scanUuid,
      ok: true,
      queued: true,
      duplicate: false,
      routeCompleted: false,
      message: 'Guardado sin conexión. Se sincronizará automáticamente.',
    );
  }

  // --------------------------------------------------------------- attachPod --

  /// Uploads a PoD artifact (signature/photo) and attaches it to [scanUuid].
  /// Queues it locally when offline.
  Future<PodAttachResult> attachPod({
    required String scanUuid,
    required String kind,
    required Uint8List bytes,
  }) async {
    final owner = _owner;
    if (owner == null) {
      throw ApiException(
        statusCode: 401,
        code: 'SESSION_REQUIRED',
        detail: 'Inicie sesión para guardar evidencias.',
      );
    }

    if (_online) {
      try {
        final upload = await api.uploadPod(
          bytes: bytes,
          kind: kind,
          filename: kind == 'signature' ? 'signature.png' : 'evidence.jpg',
        );
        final url = upload['url'] as String?;
        if (url == null || url.isEmpty) {
          throw ApiException(
            statusCode: 500,
            code: 'UPLOAD_FAILED',
            detail: 'El servidor no devolvió la URL de la evidencia.',
          );
        }
        try {
          await api.postJson('/api/v1/mobile/deliveries/pod-attach', {
            'scan_uuid': scanUuid,
            if (kind == 'signature') 'pod_signature_url': url,
            if (kind == 'photo') 'pod_photo_url': url,
          });
          return PodAttachResult(storedOnServer: true, queuedOffline: false);
        } on ApiException catch (e) {
          if (e.statusCode == 404) {
            // Scan still queued locally: carry the URL with the batch.
            final injected =
                await db.injectPodUrl(scanUuid, kind, url, owner: owner);
            if (injected) {
              return PodAttachResult(
                storedOnServer: false,
                queuedOffline: false,
              );
            }
          }
          rethrow;
        }
      } on ApiException catch (e) {
        if (e.isLicense) {
          _reportLicenseError(e);
          rethrow;
        }
        if (!e.isTransient) rethrow;
        if (e.isNetwork) {
          _online = false;
          notifyListeners();
        }
      }
    }

    await _ensureOfflinePermit();
    final path = await _storePodFile(scanUuid, kind, bytes);
    if (path == null) {
      throw ApiException(
        statusCode: 500,
        code: 'POD_STORAGE_ERROR',
        detail: 'No se pudo guardar la evidencia localmente.',
      );
    }
    await db.addPodPending(
      PodPending(
        scanUuid: scanUuid,
        kind: kind,
        localPath: path,
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
      owner: owner,
    );
    await refreshCounters();
    _scheduleRetry();
    return PodAttachResult(storedOnServer: false, queuedOffline: true);
  }

  // ------------------------------------------------------------------- flush --

  /// Drains the offline queue. Scans first (batched), then PoD files.
  ///
  /// This is also the "probe": it is safe to call while [online] is false,
  /// because a previous network failure must not freeze the queue forever.
  Future<void> flush({bool manual = false}) async {
    if (_syncing) {
      if (manual) notifyListeners();
      return;
    }
    final owner = _owner;
    if (owner == null) {
      await refreshCounters();
      if (manual) notifyListeners();
      return;
    }
    _syncing = true;
    lastSyncError = null;
    notifyListeners();

    try {
      final scansContacted = await _drainScanBatches(owner);
      if (scansContacted) _online = true;
      final podsContacted = await _drainPods(owner);
      if (podsContacted) _online = true;
      lastSyncAt = DateTime.now();
      _cancelRetry();
    } on ApiException catch (e) {
      _recordServerError(e);
      if (e.isLicense) _reportLicenseError(e);
      if (e.isNetwork) {
        _online = false;
      }
      if (e.isTransient) {
        _scheduleRetry();
      }
    } finally {
      _syncing = false;
      await refreshCounters();
    }
  }

  Future<bool> _drainScanBatches(QueueOwner owner) async {
    var contacted = false;
    while (true) {
      final pending = await db.pendingScans(
        owner: owner,
        limit: AppConfig.syncBatchSize,
      );
      if (pending.isEmpty) break;

      final valid = <PendingScan>[];
      for (final scan in pending) {
        final error = scan.validationError;
        if (error != null) {
          // Keep the bad row for the driver to review/delete, but never let
          // it poison the whole batch.
          await db.markScanFailed(scan.scanUuid, error, owner: owner);
        } else {
          valid.add(scan);
        }
      }
      if (valid.isEmpty) continue;

      final Map<String, dynamic> response;
      try {
        response = await api.postJson(
          '/api/v1/mobile/deliveries/sync-batch',
          {
            'items': valid.map((s) => s.toScanItemJson()).toList(),
            'batch_reference':
                'flutter-${DateTime.now().microsecondsSinceEpoch}',
          },
        );
      } on ApiException {
        await db.incrementScanAttempts(
          valid.map((s) => s.scanUuid),
          owner: owner,
        );
        rethrow;
      }
      contacted = true;

      final results = response['results'];
      if (results is! List) {
        lastSyncError =
            'El servidor devolvió una respuesta de sincronización incompleta.';
        break;
      }

      final batchUuids = valid.map((s) => s.scanUuid).toSet();
      var processed = 0;
      for (final raw in results) {
        if (raw is! Map<String, dynamic>) continue;
        final scanUuid = raw['scan_uuid'] as String?;
        if (scanUuid == null || !batchUuids.contains(scanUuid)) continue;
        final accepted = raw['accepted'] == true || raw['duplicate'] == true;
        if (accepted) {
          await db.deleteScan(scanUuid, owner: owner);
        } else {
          final code = (raw['code'] as String?) ?? 'REJECTED';
          final message =
              (raw['message'] as String?) ?? 'Rechazado por el servidor.';
          await db.markScanFailed(scanUuid, '$code: $message', owner: owner);
        }
        processed++;
      }
      if (processed == 0) {
        lastSyncError = 'El servidor no confirmó ningún escaneo del lote.';
        break;
      }
      lastSyncAt = DateTime.now();
    }
    return contacted;
  }

  Future<bool> _drainPods(QueueOwner owner) async {
    var contacted = false;
    final pods = await db.podPendings(owner: owner);
    for (final pod in pods) {
      final id = pod.id;
      if (id == null) continue;
      final file = File(pod.localPath);
      if (!await file.exists()) {
        await db.deletePodPending(id, owner: owner);
        continue;
      }
      try {
        final bytes = await file.readAsBytes();
        final upload = await api.uploadPod(
          bytes: bytes,
          kind: pod.kind,
          filename: pod.kind == 'signature' ? 'signature.png' : 'evidence.jpg',
        );
        contacted = true;
        final url = upload['url'] as String?;
        if (url == null || url.isEmpty) {
          throw ApiException(
            statusCode: 500,
            code: 'UPLOAD_FAILED',
            detail: 'El servidor no devolvió la URL de la evidencia.',
          );
        }
        await api.postJson('/api/v1/mobile/deliveries/pod-attach', {
          'scan_uuid': pod.scanUuid,
          if (pod.kind == 'signature') 'pod_signature_url': url,
          if (pod.kind == 'photo') 'pod_photo_url': url,
        });
        await db.deletePodPending(id, owner: owner);
        try {
          await file.delete();
        } catch (_) {
          // Non-fatal: stale file cleaned up on a later pass.
        }
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          // Orphan pod (scan never landed on the server): drop the row and
          // its local artifact so it does not linger forever.
          await db.deletePodPending(id, owner: owner);
          try {
            await file.delete();
          } catch (_) {
            // Non-fatal: nothing else references this file.
          }
          continue;
        }
        if (e.isTransient) rethrow;
        // License/other server error: stop draining, keep the file.
        if (e.isLicense) _reportLicenseError(e);
        _recordServerError(e);
        break;
      }
    }
    return contacted;
  }

  /// Refuses to keep working offline once the grace permit is no longer
  /// valid (expired or based on a tampered clock). Online calls are still
  /// validated directly by the server.
  Future<void> _ensureOfflinePermit() async {
    final permit = await PermitVerifier(
      session: api.session,
      clock: DeviceClock.system(),
    ).check();
    if (permit.isValid) return;
    final error = ApiException(
      statusCode: 402,
      code: 'OFFLINE_PERMIT_EXPIRED',
      detail: permit.failure == PermitFailure.clockTampered
          ? 'El reloj del dispositivo fue alterado. Conéctese a internet para revalidar la licencia.'
          : 'Sin conexión y sin permiso offline vigente. Conéctese a internet para validar la licencia.',
    );
    _reportLicenseError(error);
    throw error;
  }

  void _reportLicenseError(ApiException error) {
    if (!error.isLicense) return;
    onLicenseError?.call(error);
  }

  void _recordServerError(ApiException e) {
    if (e.isNetwork) {
      lastSyncError = 'Sin conexión con el servidor. Reintentando…';
    } else {
      lastSyncError = e.detail;
    }
  }

  ApiException _validationException(String error) {
    final separator = error.indexOf(': ');
    if (separator == -1) {
      return ApiException(
        statusCode: 422,
        code: 'INVALID_SCAN',
        detail: error,
      );
    }
    return ApiException(
      statusCode: 422,
      code: error.substring(0, separator),
      detail: error.substring(separator + 2),
    );
  }

  // ------------------------------------------------------------ queue helpers --

  Future<List<PendingScan>> pendingScans({
    bool includeFailed = false,
  }) async {
    final owner = _owner;
    if (owner == null) return const [];
    return db.pendingScans(
      owner: owner,
      includeFailed: includeFailed,
    );
  }

  Future<void> retryFailedScan(String scanUuid) async {
    final owner = _owner;
    if (owner == null) return;
    await db.clearScanFailure(scanUuid, owner: owner);
    await refreshCounters();
    await flush(manual: true);
  }

  Future<void> deletePendingScan(String scanUuid) async {
    final owner = _owner;
    if (owner == null) return;
    await db.deleteScan(scanUuid, owner: owner);
    await refreshCounters();
  }

  Future<void> refreshCounters() async {
    final owner = _owner;
    if (owner == null) {
      pendingCount = 0;
      failedCount = 0;
      podPendingCount = 0;
    } else {
      pendingCount = await db.countPending(owner);
      failedCount = await db.countFailed(owner);
      podPendingCount = await db.countPodPending(owner);
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- internals --

  void _scheduleRetry() {
    _retryTimer?.cancel();
    final seconds = AppConfig.retryBackoffSeconds[
        math.min(_retryIndex, AppConfig.retryBackoffSeconds.length - 1)];
    _retryIndex =
        math.min(_retryIndex + 1, AppConfig.retryBackoffSeconds.length - 1);
    _retryTimer = Timer(Duration(seconds: seconds), () {
      // Deliberately ignores `_online`: the flag may be stale after a network
      // failure, and this probe is what recovers the queue without waiting
      // for a connectivity event.
      if (hasPending && !_syncing) flush();
    });
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryIndex = 0;
  }

  Future<String?> _storePodFile(
    String scanUuid,
    String kind,
    Uint8List bytes,
  ) async {
    try {
      final dir = await getApplicationSupportDirectory();
      final podDir = Directory(p.join(dir.path, 'pod_queue'));
      if (!await podDir.exists()) {
        await podDir.create(recursive: true);
      }
      final extension = kind == 'signature' ? 'png' : 'jpg';
      final file = File(
        p.join(
          podDir.path,
          '${kind}_${scanUuid}_${DateTime.now().millisecondsSinceEpoch}.$extension',
        ),
      );
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _autoTimer?.cancel();
    _retryTimer?.cancel();
    super.dispose();
  }
}
