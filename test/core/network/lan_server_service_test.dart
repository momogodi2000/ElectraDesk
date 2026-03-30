import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/network/lan_server_service.dart';
import '../../helpers/test_database.dart';

void main() {
  group('LanServerService', () {
    test('health is public and settings require token', () async {
      final db = await createTestDatabase();
      addTearDown(() => db.close());

      await db.into(db.settings).insert(
            SettingsCompanion.insert(key: 'shop_name', value: 'Test Shop'),
          );

      final server = LanServerService(db);
      await server.start(
        bindHost: '127.0.0.1',
        bindPort: 0,
        sharedToken: 'super-secret',
      );
      addTearDown(server.stop);

      final health = await http.get(
        Uri.parse('http://127.0.0.1:${server.port}/api/v1/health'),
      );
      expect(health.statusCode, 200);

      final unauthorized = await http.get(
        Uri.parse('http://127.0.0.1:${server.port}/api/v1/settings/shop_name'),
      );
      expect(unauthorized.statusCode, 401);

      final authorized = await http.get(
        Uri.parse('http://127.0.0.1:${server.port}/api/v1/settings/shop_name'),
        headers: {'x-electradesk-token': 'super-secret'},
      );
      expect(authorized.statusCode, 200);
      final body = jsonDecode(authorized.body) as Map<String, dynamic>;
      expect(body['value'], 'Test Shop');
    });
  });
}
