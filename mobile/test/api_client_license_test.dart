import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rutiva/data/api_client.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/data/session_store.dart';

void main() {
  test('un 402 avisa al callback de licencia antes de lanzar el error',
      () async {
    final errors = <ApiException>[];
    final api = ApiClient(
      SessionStore.instance,
      MockClient(
        (request) async => http.Response(
          jsonEncode({
            'detail': 'Licencia vencida. Renueve para continuar operando.',
            'code': 'SUBSCRIPTION_EXPIRED',
          }),
          402,
        ),
      ),
    );
    api.onLicenseError = errors.add;

    await expectLater(
      api.getJson('/api/v1/mobile/routes/today'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'SUBSCRIPTION_EXPIRED',
        ),
      ),
    );

    expect(errors, hasLength(1));
    expect(errors.single.statusCode, 402);
    expect(errors.single.detail, contains('Licencia vencida'));
  });

  test('un 403 de demo o un 422 común no avisan como licencia', () async {
    final errors = <ApiException>[];
    for (final status in [403, 422]) {
      final api = ApiClient(
        SessionStore.instance,
        MockClient(
          (request) async => http.Response(
            jsonEncode({'detail': 'otro', 'code': 'DEMO_READ_ONLY'}),
            status,
          ),
        ),
      );
      api.onLicenseError = errors.add;

      await expectLater(
        api.getJson('/api/v1/mobile/routes/today'),
        throwsA(isA<ApiException>()),
      );
    }

    expect(errors, isEmpty);
  });

  test('una respuesta exitosa no dispara el callback', () async {
    final errors = <ApiException>[];
    final api = ApiClient(
      SessionStore.instance,
      MockClient(
        (request) async => http.Response(jsonEncode({'ok': true}), 200),
      ),
    );
    api.onLicenseError = errors.add;

    await api.getJson('/api/v1/mobile/routes/today');

    expect(errors, isEmpty);
  });
}
