import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/accent_color_provider.dart';
import '../core/theme/theme_provider.dart';
import '../core/locale/locale_provider.dart';
import '../core/security/session_service.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';

class ElectraDeskApp extends ConsumerWidget {
  const ElectraDeskApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final accent = ref.watch(accentColorProvider);

    return Listener(
      onPointerDown: (_) => SessionService.markActivity(),
      onPointerMove: (_) => SessionService.markActivity(),
      onPointerUp: (_) => SessionService.markActivity(),
      child: MaterialApp.router(
        title: 'ElectraDesk',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(seedColor: accent),
        darkTheme: AppTheme.darkTheme(seedColor: accent),
        themeMode: themeMode,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }
}
