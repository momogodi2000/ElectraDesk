import 'package:flutter_test/flutter_test.dart';

import 'package:electradesk/features/auth/data/services/security_service.dart';

void main() {
  const service = SecurityService();

  group('SecurityService', () {
    test('enforces three distinct questions', () {
      expect(
        service.hasThreeDistinctQuestions(['Q1', 'Q2', 'Q3']),
        isTrue,
      );
      expect(
        service.hasThreeDistinctQuestions(['Q1', 'Q1', 'Q3']),
        isFalse,
      );
    });

    test('normalizes and hashes answers deterministically', () {
      final a = service.hashSecurityAnswer('  Paris  ');
      final b = service.hashSecurityAnswer('paris');
      expect(a, equals(b));
    });
  });
}
