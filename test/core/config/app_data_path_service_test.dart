import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/config/app_data_path_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('AppDataPathService', () {
    test('getAppDataDirectory returns a directory', () async {
      final dir = await AppDataPathService.getAppDataDirectory();
      expect(dir.path, isNotEmpty);
      expect(await dir.exists(), isTrue);
    });

    test('getDatabasePath returns path ending with electradesk.db', () async {
      final path = await AppDataPathService.getDatabasePath();
      expect(path, endsWith('electradesk.db'));
    });

    test('getLogoDirectoryPath returns path containing electradesk_logo', () async {
      final path = await AppDataPathService.getLogoDirectoryPath();
      expect(path, contains('electradesk_logo'));
    });

    test('getExportsDirectory returns directory', () async {
      final dir = await AppDataPathService.getExportsDirectory();
      expect(dir.path, isNotEmpty);
    });
  });
}
