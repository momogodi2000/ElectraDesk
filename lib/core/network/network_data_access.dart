import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/data_mode.dart';
import 'package:electradesk/core/network/lan_client_service.dart';
import 'package:electradesk/core/network/network_config_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NetworkDataAccess {
  NetworkDataAccess({NetworkConfigRepository? configRepository})
      : _configRepository =
            configRepository ??
            (getIt.isRegistered<NetworkConfigRepository>()
                ? getIt<NetworkConfigRepository>()
                : null);

  final NetworkConfigRepository? _configRepository;

  static const _currentUserRoleKey = 'current_user_role';

  Future<String> _currentRoleHeader() async {
    String raw = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      raw = prefs.getString(_currentUserRoleKey) ?? '';
    } catch (_) {
      // In pure Dart/unit tests, bindings may not be initialized; default safely.
      return 'ADMIN';
    }
    final v = raw.trim().toUpperCase();
    if (v.isEmpty) return 'ADMIN';
    // Persisted enum names are lowercase; normalize.
    if (v == 'MASTER') return 'MASTER';
    if (v == 'ADMIN') return 'ADMIN';
    if (v == 'CAISSIER') return 'CAISSIER';
    if (v == 'VENDEUR') return 'VENDEUR';
    if (v == 'COMPTABLE') return 'COMPTABLE';
    return 'ADMIN';
  }

  Future<DataMode> mode() async {
    final repo = _configRepository;
    if (repo == null) return DataMode.localMaster;
    return repo.getDataMode();
  }

  Future<LanClientService?> client({
    String? role,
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
    final effectiveRole = role ?? await _currentRoleHeader();
    return LanClientService(
      masterIp: ip,
      masterPort: port,
      sharedToken: token,
      role: effectiveRole,
    );
  }
}
