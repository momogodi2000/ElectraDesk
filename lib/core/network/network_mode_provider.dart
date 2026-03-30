import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/data_mode.dart';
import 'package:electradesk/core/network/lan_client_service.dart';
import 'package:electradesk/core/network/network_config_repository.dart';

class NetworkModeStatus {
  const NetworkModeStatus({
    required this.mode,
    required this.connected,
    required this.masterIp,
    required this.masterPort,
  });

  final DataMode mode;
  final bool connected;
  final String masterIp;
  final int masterPort;
}

final networkModeStatusProvider = FutureProvider<NetworkModeStatus>((ref) async {
  final repo = getIt<NetworkConfigRepository>();
  final mode = await repo.getDataMode();
  final masterIp = await repo.getMasterIp();
  final masterPort = await repo.getMasterPort();
  final token = await repo.getSharedToken();

  if (mode == DataMode.localMaster) {
    return NetworkModeStatus(
      mode: mode,
      connected: true,
      masterIp: '',
      masterPort: masterPort,
    );
  }

  if (masterIp.isEmpty || token.isEmpty) {
    return NetworkModeStatus(
      mode: mode,
      connected: false,
      masterIp: masterIp,
      masterPort: masterPort,
    );
  }

  final client = LanClientService(
    masterIp: masterIp,
    masterPort: masterPort,
    sharedToken: token,
  );
  final connected = await client.ping() && await client.validateToken();
  client.dispose();

  return NetworkModeStatus(
    mode: mode,
    connected: connected,
    masterIp: masterIp,
    masterPort: masterPort,
  );
});
