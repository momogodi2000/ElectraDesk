import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app/app.dart';
import 'core/di/injection.dart';
import 'core/network/lan_bootstrap_service.dart';
import 'core/network/lan_server_service.dart';
import 'core/network/network_config_repository.dart';
import 'core/observability/sentry_service.dart';
import 'core/observability/posthog_service.dart';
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

  final sentryDsn = dotenv.env['SENTRY_DSN'] ?? '';
  final pkg = await PackageInfo.fromPlatform();
  await SentryService.initIfConfigured(
    dsn: sentryDsn,
    release: 'electradesk@${pkg.version}+${pkg.buildNumber}',
    environment: kReleaseMode ? 'production' : 'development',
  );

  await PosthogService.init(
    apiKey: dotenv.env['POSTHOG_API_KEY'] ?? '',
    host: dotenv.env['POSTHOG_HOST'] ?? 'https://app.posthog.com',
  );
  await PosthogService.capture(
    'app_start',
    properties: {
      'release': '${pkg.version}+${pkg.buildNumber}',
    },
  );

  runApp(const ProviderScope(child: ElectraDeskApp()));
}
