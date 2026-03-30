import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/di/injection.dart';
import 'core/network/lan_bootstrap_service.dart';
import 'core/network/lan_server_service.dart';
import 'core/network/network_config_repository.dart';
import 'features/reports/services/scheduled_report_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // .env optional - use defaults
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
    DeviceOrientation.portraitUp,
  ]);

  await initDependencies();
  await LanBootstrapService(
    configRepository: getIt<NetworkConfigRepository>(),
    lanServerService: getIt<LanServerService>(),
  ).startIfMaster();

  ScheduledReportService().start();

  runApp(
    const ProviderScope(
      child: ElectraDeskApp(),
    ),
  );
}
