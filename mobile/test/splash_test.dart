import 'package:flutter_test/flutter_test.dart';
import 'package:rutiva/data/models.dart';
import 'package:rutiva/ui/splash_screen.dart';

ApiException _error(int status, {String code = 'X'}) => ApiException(
      statusCode: status,
      code: code,
      detail: 'detalle',
    );

void main() {
  test('splash clasifica el bloqueo según la causa real', () {
    expect(
      splashBlockReasonFor(_error(401, code: 'TOKEN_EXPIRED')),
      SplashBlockReason.sessionExpired,
    );
    expect(
      splashBlockReasonFor(_error(0, code: 'NETWORK_ERROR')),
      SplashBlockReason.offlineNoPermit,
    );
    expect(
      splashBlockReasonFor(_error(402, code: 'SUBSCRIPTION_EXPIRED')),
      SplashBlockReason.license,
    );
    expect(
      splashBlockReasonFor(_error(402, code: 'INVALID_LICENSE_KEY')),
      SplashBlockReason.license,
    );
  });

  test('un servidor caído no se muestra como problema de licencia', () {
    for (final status in [408, 425, 429, 500, 502, 503, 504]) {
      expect(
        splashBlockReasonFor(_error(status)),
        SplashBlockReason.serverUnavailable,
        reason: 'status $status debe verse como servidor no disponible',
      );
    }
  });

  test('un 4xx inesperado tampoco se disfraza de licencia', () {
    expect(
      splashBlockReasonFor(_error(403)),
      SplashBlockReason.serverUnavailable,
    );
    expect(
      splashBlockReasonFor(_error(404)),
      SplashBlockReason.serverUnavailable,
    );
  });
}
