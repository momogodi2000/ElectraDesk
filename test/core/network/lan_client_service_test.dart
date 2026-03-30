import 'package:flutter_test/flutter_test.dart';

import 'package:electradesk/core/network/lan_client_service.dart';
import 'package:electradesk/core/network/lan_server_service.dart';
import '../../helpers/test_database.dart';

void main() {
  group('LanClientService', () {
    test('ping and token validation work against LAN server', () async {
      final db = await createTestDatabase();
      addTearDown(() => db.close());

      final server = LanServerService(db);
      await server.start(
        bindHost: '127.0.0.1',
        bindPort: 0,
        sharedToken: 'abc12345',
      );
      addTearDown(server.stop);

      final okClient = LanClientService(
        masterIp: '127.0.0.1',
        masterPort: server.port!,
        sharedToken: 'abc12345',
      );
      addTearDown(okClient.dispose);

      final badClient = LanClientService(
        masterIp: '127.0.0.1',
        masterPort: server.port!,
        sharedToken: 'wrong-token',
      );
      addTearDown(badClient.dispose);

      expect(await okClient.ping(), isTrue);
      expect(await okClient.validateToken(), isTrue);
      expect(await badClient.validateToken(), isFalse);
    });
  });
}
