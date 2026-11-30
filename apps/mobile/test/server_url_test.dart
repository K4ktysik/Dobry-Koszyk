import 'package:dobry_koszyk/core/api.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('normalises user-typed server addresses', () {
    expect(normalizeServerUrl('192.168.1.10:8000'), 'http://192.168.1.10:8000');
    expect(normalizeServerUrl(' http://192.168.1.10:8000/ '), 'http://192.168.1.10:8000');
    expect(normalizeServerUrl('https://api.example.com/api/v1'), 'https://api.example.com');
  });

  test('ApiClient switches base URL at runtime', () {
    final api = fakeApi(FakeAdapter({}));
    api.setBaseUrl('10.0.0.5:8000');
    expect(api.baseUrl, 'http://10.0.0.5:8000');
    expect(api.dio.options.baseUrl, 'http://10.0.0.5:8000/api/v1');
  });
}
