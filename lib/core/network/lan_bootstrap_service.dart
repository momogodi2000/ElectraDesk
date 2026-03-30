import 'package:electradesk/core/network/data_mode.dart';
import 'package:electradesk/core/network/lan_server_service.dart';
import 'package:electradesk/core/network/network_config_repository.dart';

class LanBootstrapService {
  LanBootstrapService({
    required NetworkConfigRepository configRepository,
    required LanServerService lanServerService,
  })  : _configRepository = configRepository,
        _lanServerService = lanServerService;

  final NetworkConfigRepository _configRepository;
  final LanServerService _lanServerService;

  Future<void> startIfMaster() async {
    final mode = await _configRepository.getDataMode();
    if (mode != DataMode.localMaster) {
      return;
    }

    final port = await _configRepository.getMasterPort();
    final token = await _configRepository.getSharedToken();
    await _lanServerService.start(
      bindHost: '0.0.0.0',
      bindPort: port,
      sharedToken: token,
    );
  }
}
