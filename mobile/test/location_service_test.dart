import 'package:flutter_test/flutter_test.dart';
import 'package:rutiva/services/location_service.dart';

void main() {
  test('una precisión GPS válida se conserva', () {
    expect(LocationService.normalizeAccuracy(0), 0);
    expect(LocationService.normalizeAccuracy(8.5), 8.5);
    expect(LocationService.normalizeAccuracy(10000), 10000);
  });

  test('precisión desconocida o imposible se trata como nula', () {
    expect(LocationService.normalizeAccuracy(null), isNull);
    expect(LocationService.normalizeAccuracy(-1), isNull);
    expect(LocationService.normalizeAccuracy(double.nan), isNull);
    expect(LocationService.normalizeAccuracy(double.infinity), isNull);
    expect(LocationService.normalizeAccuracy(10000.1), isNull);
  });
}
