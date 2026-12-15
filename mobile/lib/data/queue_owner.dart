import 'session_store.dart';

/// Identity of the queue rows: scans and PoD files belong to one user, one
/// license and one backend. Rows from another owner are never counted, shown
/// or uploaded with the current session.
class QueueOwner {
  const QueueOwner({
    required this.userId,
    required this.licenseKey,
    required this.serverUrl,
  });

  final String userId;
  final String licenseKey;
  final String serverUrl;

  /// Returns `null` when there is no authenticated mobile session yet.
  static QueueOwner? fromSession(SessionStore session) {
    final user = session.user;
    final license = session.licenseKey;
    if (user == null || user.id.isEmpty || license == null || license.isEmpty) {
      return null;
    }
    return QueueOwner(
      userId: user.id,
      licenseKey: license,
      serverUrl: session.effectiveServerUrl,
    );
  }

  String get key => '$userId|$licenseKey|$serverUrl';

  String get whereClause =>
      'owner_user_id = ? AND owner_license_key = ? AND owner_server_url = ?';

  List<Object?> get whereArgs => [userId, licenseKey, serverUrl];

  Map<String, Object?> toColumns() => {
        'owner_user_id': userId,
        'owner_license_key': licenseKey,
        'owner_server_url': serverUrl,
      };
}
