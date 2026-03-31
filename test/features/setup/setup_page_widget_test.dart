import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/setup/presentation/pages/setup_page.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'use_app_keyboard': false});
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  Widget buildTestApp() {
    return ProviderScope(
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SetupPage(),
      ),
    );
  }

  testWidgets('Setup page shows help icon in header', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);
  });

  testWidgets('Setup step 2 exposes printing configuration', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pump(const Duration(milliseconds: 600));

    await tester.enterText(find.byType(TextFormField).first, 'My Store');
    // Phone is required now (country + national number).
    await tester.enterText(find.byType(TextFormField).at(2), '699123456');
    await tester.tap(find.text('Next'));
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text('Printing configuration'), findsOneWidget);
    expect(find.text('Default thermal printer'), findsOneWidget);
    expect(find.text('Default A4 printer'), findsOneWidget);
  });
}
