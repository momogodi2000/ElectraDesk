import 'package:electradesk/core/locale/locale_provider.dart';
import 'package:electradesk/features/onboarding/presentation/pages/welcome_language_page.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shows language onboarding when not done', (tester) async {
    SharedPreferences.setMockInitialValues({});

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: '/welcome-language',
      routes: [
        GoRoute(
          path: '/welcome-language',
          builder: (c, s) => const WelcomeLanguagePage(),
        ),
        GoRoute(
          path: '/splash',
          builder: (c, s) => const Scaffold(body: SizedBox()),
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: [
            // Keep minimal: WelcomeLanguagePage relies on AppLocalizations.
            ...AppLocalizations.localizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(WelcomeLanguagePage), findsOneWidget);
  });

  testWidgets('choosing French sets locale to fr and navigates to splash', (tester) async {
    SharedPreferences.setMockInitialValues({});

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: '/welcome-language',
      routes: [
        GoRoute(
          path: '/welcome-language',
          builder: (c, s) => const WelcomeLanguagePage(),
        ),
        GoRoute(
          path: '/splash',
          builder: (c, s) => const Scaffold(body: Text('SPLASH')),
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 250));

    // Tap the French card then continue.
    final frCard = find.text('Français');
    final frenchCard = frCard.evaluate().isNotEmpty ? frCard : find.text('French');
    expect(frenchCard, findsWidgets);
    await tester.tap(frenchCard.first);
    await tester.pump();

    // Continue.
    final chooseButton = find.byType(FilledButton);
    expect(chooseButton, findsOneWidget);
    await tester.tap(chooseButton);
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle(const Duration(milliseconds: 1200));

    expect(container.read(localeProvider)?.languageCode, 'fr');
    expect(find.text('SPLASH'), findsOneWidget);
  });
}

