import 'package:flutter_test/flutter_test.dart';
import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppDatabase schema and seeds', () {
    test('creates seeded categories and default warehouse', () async {
      final db = await createTestDatabase();
      addTearDown(() => db.close());

      expect(db.schemaVersion, 12);
      expect(db.migration, isNotNull);

      final cats = await db.select(db.categories).get();
      final whs = await db.select(db.warehouses).get();

      expect(cats.length, greaterThanOrEqualTo(6));
      expect(cats.any((c) => c.name.contains('Téléphones')), isTrue);
      expect(whs.where((w) => w.isDefault == 1).length, 1);
      expect(whs.first.name, isNotEmpty);
    });
  });
}

