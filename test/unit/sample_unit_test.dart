import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockHttpClient extends Mock {}

void main() {
  group('Sample Unit Tests', () {
    test('standard math assertion', () {
      int result = 2 + 2;
      expect(result, equals(4));
    });

    test('mock class interaction', () {
      final client = MockHttpClient();
      when(() => client.toString()).thenReturn('MockedHttpClient');
      expect(client.toString(), equals('MockedHttpClient'));
    });
  });
}
