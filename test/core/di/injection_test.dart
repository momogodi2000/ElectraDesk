import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/config/secure_credentials_service.dart';
import 'package:electradesk/core/di/injection.dart';

void main() {
  test('initDependencies registers db and secure credentials service', () async {
    await getIt.reset(dispose: true);
    await initDependencies();

    expect(getIt.isRegistered<AppDatabase>(), isTrue);
    expect(getIt.isRegistered<SecureCredentialsService>(), isTrue);

    await getIt.reset(dispose: true);
  });
}

