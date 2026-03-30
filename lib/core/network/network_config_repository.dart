import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/network/data_mode.dart';

class NetworkConfigRepository {
  NetworkConfigRepository(this._db);

  final AppDatabase _db;

  Future<String?> _setting(String key) async {
    final row = await (_db.select(_db.settings)..where((s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<DataMode> getDataMode() async {
    final mode = await _setting('network_mode');
    return DataModeX.fromStorage(mode);
  }

  Future<String> getMasterIp() async {
    return (await _setting('master_ip'))?.trim() ?? '';
  }

  Future<int> getMasterPort() async {
    final raw = await _setting('master_port');
    final parsed = int.tryParse(raw ?? '');
    if (parsed == null || parsed < 1 || parsed > 65535) {
      return 8787;
    }
    return parsed;
  }

  Future<String> getSharedToken() async {
    final token = (await _setting('shared_token'))?.trim() ?? '';
    return token;
  }

  Future<String> getDeviceName() async {
    return (await _setting('device_name'))?.trim() ?? '';
  }
}
