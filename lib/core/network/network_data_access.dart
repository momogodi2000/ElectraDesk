import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/data_mode.dart';
import 'package:electradesk/core/network/lan_client_service.dart';
import 'package:electradesk/core/network/network_config_repository.dart';

class NetworkDataAccess {
  NetworkDataAccess({NetworkConfigRepository? configRepository})
      : _configRepository =
            configRepository ??
            (getIt.isRegistered<NetworkConfigRepository>()
                ? getIt<NetworkConfigRepository>()
                : null);

  final NetworkConfigRepository? _configRepository;

  Future<DataMode> mode() async {
    final repo = _configRepository;
    if (repo == null) return DataMode.localMaster;
    return repo.getDataMode();
  }

  Future<LanClientService?> client({
    String role = 'ADMIN',
    bool enforceRemoteReadOnly = false,
  }) async {
    final repo = _configRepository;
    if (repo == null) {
      if (enforceRemoteReadOnly) {
        throw StateError('Missing network configuration repository.');
      }
      return null;
    }
    final currentMode = await mode();
    if (currentMode != DataMode.remoteClient) return null;
    final ip = await repo.getMasterIp();
    final port = await repo.getMasterPort();
    final token = await repo.getSharedToken();
    if (ip.isEmpty || token.isEmpty) {
      if (enforceRemoteReadOnly) {
        throw StateError('CLIENT mode requires a reachable MASTER configuration.');
      }
      return null;
    }
    return LanClientService(
      masterIp: ip,
      masterPort: port,
      sharedToken: token,
      role: role,
    );
  }
}
