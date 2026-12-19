import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/config.dart';
import '../services/device_clock.dart';
import 'models.dart';

/// Persistent session: license key, device UUID, JWT pair and the cached
/// offline "grace" permit (3 days without connectivity).
///
/// Stored in flutter_secure_storage (Android Keystore / iOS Keychain).
class SessionStore {
  SessionStore._();

  static final SessionStore instance = SessionStore._();

  static const _kLicenseKey = 'rs_license_key';
  static const _kDeviceUuid = 'rs_device_uuid';
  static const _kAccessToken = 'rs_access_token';
  static const _kRefreshToken = 'rs_refresh_token';
  static const _kAccessExpiresAt = 'rs_access_expires_at';
  static const _kUserJson = 'rs_user_json';
  static const _kCompanyName = 'rs_company_name';
  static const _kLicenseStatus = 'rs_license_status';
  static const _kLicenseJson = 'rs_license_json';
  static const _kGraceToken = 'rs_grace_token';
  static const _kGraceExpiresAt = 'rs_grace_expires_at';
  static const _kLastLicenseCheck = 'rs_last_license_check';
  static const _kServerUrl = 'rs_server_url';
  static const _kThemeMode = 'rs_theme_mode';
  static const _kClockServerUtc = 'rs_clock_server_utc';
  static const _kClockElapsedMs = 'rs_clock_elapsed_ms';
  static const _kClockBootCount = 'rs_clock_boot_count';
  static const _kClockOffsetMs = 'rs_clock_offset_ms';
  static const _kClockHighWater = 'rs_clock_high_water';
  static const _kDeviceWallHighWater = 'rs_device_wall_high_water';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? licenseKey;
  String? deviceUuid;
  String? accessToken;
  String? refreshToken;
  DateTime? accessExpiresAt;
  StoredUser? user;
  String? companyName;
  String? licenseStatus; // ACTIVE | SUSPENDED
  String? licenseJson;
  String? graceToken;
  DateTime? graceExpiresAt;
  DateTime? lastLicenseCheckAt;

  /// Clock anchors established by the last successful heartbeat:
  /// * [clockServerUtc] + [clockElapsedMs] + [clockBootCount]: server time at
  ///   a given monotonic reading (valid only while the same boot is running).
  /// * [clockOffsetMs]: server UTC minus device wall clock at that heartbeat.
  /// * [clockHighWaterUtc] / [deviceWallHighWaterUtc]: furthest effective
  ///   server time and device wall time observed, to detect clock rollbacks
  ///   across restarts.
  DateTime? clockServerUtc;
  int? clockElapsedMs;
  int? clockBootCount;
  int? clockOffsetMs;
  DateTime? clockHighWaterUtc;
  DateTime? deviceWallHighWaterUtc;

  /// Custom backend address; `null` means "use the compiled default".
  String? serverUrl;

  /// Appearance preference: `system`, `light` or `dark`.
  String? themeMode;

  bool get isLoggedIn => accessToken != null && user != null;

  /// Address actually used for API calls.
  String get effectiveServerUrl => serverUrl ?? AppConfig.apiBaseUrl;

  /// Whether the cached 3-day offline permit is still valid.
  bool get offlinePermitValid {
    final expires = graceExpiresAt;
    return licenseStatus == 'ACTIVE' &&
        expires != null &&
        DateTime.now().toUtc().isBefore(expires.toUtc());
  }

  LicenseInfo? get cachedLicense {
    final raw = licenseJson;
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return LicenseInfo.fromJson(decoded);
    } catch (_) {
      // ignore
    }
    return null;
  }

  Future<void> load() async {
    licenseKey = await _read(_kLicenseKey);
    deviceUuid = await _read(_kDeviceUuid);
    accessToken = await _read(_kAccessToken);
    refreshToken = await _read(_kRefreshToken);
    accessExpiresAt = _parseDate(await _read(_kAccessExpiresAt));
    user = StoredUser.tryParse(await _read(_kUserJson));
    companyName = await _read(_kCompanyName);
    licenseStatus = await _read(_kLicenseStatus);
    licenseJson = await _read(_kLicenseJson);
    graceToken = await _read(_kGraceToken);
    graceExpiresAt = _parseDate(await _read(_kGraceExpiresAt));
    lastLicenseCheckAt = _parseDate(await _read(_kLastLicenseCheck));
    serverUrl = await _read(_kServerUrl);
    themeMode = await _read(_kThemeMode);
    clockServerUtc = _parseDate(await _read(_kClockServerUtc));
    clockElapsedMs = _parseInt(await _read(_kClockElapsedMs));
    clockBootCount = _parseInt(await _read(_kClockBootCount));
    clockOffsetMs = _parseInt(await _read(_kClockOffsetMs));
    clockHighWaterUtc = _parseDate(await _read(_kClockHighWater));
    deviceWallHighWaterUtc = _parseDate(await _read(_kDeviceWallHighWater));
  }

  Future<void> setLicenseKey(String value) async {
    licenseKey = value.trim().toUpperCase();
    await _write(_kLicenseKey, licenseKey);
  }

  Future<void> setDeviceUuid(String value) async {
    deviceUuid = value;
    await _write(_kDeviceUuid, value);
  }

  /// Overrides the backend address. Empty/null restores the compiled default.
  ///
  /// Changing to a different backend closes the local session: the tokens,
  /// user and cached license belong to the previous server and must never be
  /// sent to (or trusted from) the new one. License key and device UUID are
  /// kept so the next login is one PIN away.
  Future<void> setServerUrl(String? value) async {
    final next = normalizeServerUrl(value);
    final addressChanged = (next ?? AppConfig.apiBaseUrl) != effectiveServerUrl;
    serverUrl = next;
    await _write(_kServerUrl, serverUrl);
    if (addressChanged && (accessToken != null || user != null)) {
      await logout();
    }
  }

  /// Persists the appearance preference (`system`, `light` or `dark`).
  Future<void> setThemeMode(String value) async {
    themeMode = value;
    await _write(_kThemeMode, value);
  }

  /// Accepts `192.168.1.5`, `192.168.1.5:8000`, `http://host:8000/` or a full
  /// https URL. Returns `null` when the input is empty or not a URL (meaning
  /// "use the compiled default").
  static String? normalizeServerUrl(String? raw) {
    var value = (raw ?? '').trim();
    if (value.isEmpty) return null;
    if (value.contains(RegExp(r'\s'))) return null;

    final hadScheme = value.contains('://');
    if (!hadScheme) value = 'http://$value';
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return null;
    // A bare LAN IP almost always means the demo server on port 8000.
    if (!hadScheme && !uri.hasPort && _ipv4.hasMatch(uri.host)) {
      return '${uri.scheme}://${uri.host}:8000';
    }
    return value;
  }

  static final RegExp _ipv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');

  /// Applies the body of POST /auth/login (a TokenPair).
  Future<void> saveLogin(Map<String, dynamic> response) async {
    await _applyTokenPair(response);
    final userRaw = response['user'];
    if (userRaw is Map<String, dynamic>) {
      user = StoredUser.fromJson(userRaw);
      await _write(_kUserJson, user!.toJsonString());
    }
    final companyRaw = response['company'];
    if (companyRaw is Map<String, dynamic>) {
      companyName = companyRaw['name'] as String?;
      await _write(_kCompanyName, companyName);
    }
  }

  /// Applies the body of POST /auth/refresh (rotation: new token pair).
  Future<void> updateTokens(Map<String, dynamic> response) async {
    await _applyTokenPair(response);
    final licRaw = response['license'];
    if (licRaw is Map<String, dynamic>) {
      licenseStatus = licRaw['subscription_status'] as String?;
      licenseJson = jsonEncode(licRaw);
      lastLicenseCheckAt = DateTime.now().toUtc();
      await _write(_kLicenseStatus, licenseStatus);
      await _write(_kLicenseJson, licenseJson);
      await _write(_kLastLicenseCheck, lastLicenseCheckAt!.toIso8601String());
    }
  }

  /// Applies the body of POST /api/v1/mobile/heartbeat.
  ///
  /// [deviceNow] and [reading] anchor the server clock: the server's
  /// `server_time_utc` is paired with the device's wall clock and monotonic
  /// clock so offline expiry cannot be stretched by moving the clock.
  Future<void> saveHeartbeat(
    Map<String, dynamic> response, {
    MonotonicReading? reading,
    DateTime? deviceNow,
  }) async {
    final licRaw = response['license'];
    if (licRaw is Map<String, dynamic>) {
      licenseStatus = licRaw['subscription_status'] as String?;
      licenseJson = jsonEncode(licRaw);
      await _write(_kLicenseStatus, licenseStatus);
      await _write(_kLicenseJson, licenseJson);
    }
    final token = response['grace_token'] as String?;
    final expiresAt = response['grace_expires_at'] as String?;
    if (token != null && token.isNotEmpty) {
      graceToken = token;
      graceExpiresAt = DateTime.tryParse(expiresAt ?? '')?.toUtc();
      await _write(_kGraceToken, token);
      if (graceExpiresAt != null) {
        await _write(_kGraceExpiresAt, graceExpiresAt!.toIso8601String());
      }
    }
    final serverTime =
        _parseDate((response['server_time_utc'] ?? '') as String);
    if (serverTime != null) {
      final device = (deviceNow ?? DateTime.now()).toUtc();
      clockServerUtc = serverTime;
      clockElapsedMs = reading?.elapsedMs;
      clockBootCount = reading?.bootCount;
      clockOffsetMs = serverTime.difference(device).inMilliseconds;
      clockHighWaterUtc = serverTime;
      deviceWallHighWaterUtc = device;
      await _write(_kClockServerUtc, serverTime.toIso8601String());
      await _write(_kClockElapsedMs, clockElapsedMs?.toString());
      await _write(_kClockBootCount, clockBootCount?.toString());
      await _write(_kClockOffsetMs, clockOffsetMs?.toString());
      await _write(_kClockHighWater, serverTime.toIso8601String());
      await _write(_kDeviceWallHighWater, device.toIso8601String());
    }
    lastLicenseCheckAt = DateTime.now().toUtc();
    await _write(_kLastLicenseCheck, lastLicenseCheckAt!.toIso8601String());
  }

  /// Persists the highest server/device times observed so a later clock
  /// rollback (even after a reboot) is detected offline.
  Future<void> recordClockHighWater({
    DateTime? serverUtc,
    DateTime? deviceWallUtc,
  }) async {
    if (serverUtc != null &&
        (clockHighWaterUtc == null ||
            serverUtc.toUtc().isAfter(clockHighWaterUtc!.toUtc()))) {
      clockHighWaterUtc = serverUtc.toUtc();
      await _write(
        _kClockHighWater,
        clockHighWaterUtc!.toIso8601String(),
      );
    }
    if (deviceWallUtc != null &&
        (deviceWallHighWaterUtc == null ||
            deviceWallUtc
                .toUtc()
                .isAfter(deviceWallHighWaterUtc!.toUtc()))) {
      deviceWallHighWaterUtc = deviceWallUtc.toUtc();
      await _write(
        _kDeviceWallHighWater,
        deviceWallHighWaterUtc!.toIso8601String(),
      );
    }
  }

  /// Clears the authenticated session but keeps license key + device UUID so
  /// the next login is one PIN away.
  Future<void> logout() async {
    accessToken = null;
    refreshToken = null;
    accessExpiresAt = null;
    user = null;
    graceToken = null;
    graceExpiresAt = null;
    licenseStatus = null;
    licenseJson = null;
    clockServerUtc = null;
    clockElapsedMs = null;
    clockBootCount = null;
    clockOffsetMs = null;
    clockHighWaterUtc = null;
    deviceWallHighWaterUtc = null;
    await _delete(_kAccessToken);
    await _delete(_kRefreshToken);
    await _delete(_kAccessExpiresAt);
    await _delete(_kUserJson);
    await _delete(_kGraceToken);
    await _delete(_kGraceExpiresAt);
    await _delete(_kLicenseStatus);
    await _delete(_kLicenseJson);
    await _delete(_kClockServerUtc);
    await _delete(_kClockElapsedMs);
    await _delete(_kClockBootCount);
    await _delete(_kClockOffsetMs);
    await _delete(_kClockHighWater);
    await _delete(_kDeviceWallHighWater);
  }

  Future<void> _applyTokenPair(Map<String, dynamic> response) async {
    accessToken = response['access_token'] as String?;
    refreshToken = response['refresh_token'] as String?;
    final expiresIn = ((response['expires_in'] as num?) ?? 3600).toInt();
    accessExpiresAt = DateTime.now().toUtc().add(Duration(seconds: expiresIn));
    await _write(_kAccessToken, accessToken);
    await _write(_kRefreshToken, refreshToken);
    await _write(_kAccessExpiresAt, accessExpiresAt!.toIso8601String());

    final grace = response['grace_token'] as String?;
    final graceExp = response['grace_expires_at'] as String?;
    if (grace != null && grace.isNotEmpty) {
      graceToken = grace;
      graceExpiresAt = DateTime.tryParse(graceExp ?? '')?.toUtc();
      await _write(_kGraceToken, grace);
      if (graceExpiresAt != null) {
        await _write(_kGraceExpiresAt, graceExpiresAt!.toIso8601String());
      }
    }
    final licRaw = response['license'];
    if (licRaw is Map<String, dynamic>) {
      licenseStatus = licRaw['subscription_status'] as String?;
      licenseJson = jsonEncode(licRaw);
      await _write(_kLicenseStatus, licenseStatus);
      await _write(_kLicenseJson, licenseJson);
    }
    lastLicenseCheckAt = DateTime.now().toUtc();
    await _write(_kLastLicenseCheck, lastLicenseCheckAt!.toIso8601String());
  }

  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, String? value) async {
    try {
      if (value == null) {
        await _storage.delete(key: key);
      } else {
        await _storage.write(key: key, value: value);
      }
    } catch (_) {
      // Secure storage hiccups must never crash a scan.
    }
  }

  Future<void> _delete(String key) => _write(key, null);

  static DateTime? _parseDate(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  static int? _parseInt(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return int.tryParse(raw);
  }
}
