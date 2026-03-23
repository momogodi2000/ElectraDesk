import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/constants/app_constants.dart';

void main() {
  test('AppConstants expose expected values', () {
    expect(AppConstants.appName, 'ElectraDesk');
    expect(AppConstants.defaultVatRate, greaterThan(0));
    expect(AppConstants.defaultCurrency, 'XAF');
    expect(AppConstants.productStatuses, contains('actif'));
    expect(AppConstants.paymentModes, contains('especes'));
    expect(AppConstants.userRoles, contains('ADMIN'));
  });
}

