import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/network/connectivity_service.dart';

void main() {
  group('ConnectivityService', () {
    test('isOnline reflects lastResults', () {
      final service = ConnectivityService();
      // Before any check, _lastResults defaults to [ConnectivityResult.none]
      expect(service.isOnline, false);
    });
  });
}
