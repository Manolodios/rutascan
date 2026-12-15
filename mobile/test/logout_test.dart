import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rutiva/data/api_client.dart';
import 'package:rutiva/data/session_store.dart';

void main() {
  SessionStore loggedSession() {
    final session = SessionStore.instance;
    session.licenseKey = 'RUTA-TEST-0001';
    session.deviceUuid = 'device-1';
    session.accessToken = 'access-123';
    session.refreshToken = 'refresh-456';
    session.accessExpiresAt = DateTime.now().toUtc().add(
      const Duration(hours: 1),
    );
    session.serverUrl = 'https://api.test';
    return session;
  }

  test('logout avisa al servidor y envía el refresh token', () async {
    http.Request? captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(jsonEncode({'detail': 'ok'}), 200);
    });
    final api = ApiClient(loggedSession(), client);

    expect(await api.logout(), isTrue);
    expect(captured, isNotNull);
    expect(captured!.method, 'POST');
    expect(captured!.url.path, '/auth/logout');
    expect(captured!.headers['Authorization'], 'Bearer access-123');
    expect(jsonDecode(captured!.body)['refresh_token'], 'refresh-456');
  });

  test('logout sin red no lanza: devuelve false para limpiar igual', () async {
    final client = MockClient((request) async {
      throw http.ClientException('sin conexión');
    });
    final api = ApiClient(loggedSession(), client);

    expect(await api.logout(), isFalse);
  });

  test('logout sin sesión no llama al servidor', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      return http.Response('{}', 200);
    });
    final session = loggedSession()
      ..accessToken = null
      ..refreshToken = null;
    final api = ApiClient(session, client);

    expect(await api.logout(), isFalse);
    expect(calls, 0);
  });
}
