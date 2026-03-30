import 'package:electradesk/features/setup/services/user_guide_service.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('UserGuideService generates non-empty PDF bytes', () async {
    const service = UserGuideService();
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    final bytes = await service.buildUserGuidePdf(l10n);
    expect(bytes.length, greaterThan(100));
    expect(bytes[0], 0x25);
    expect(bytes[1], 0x50);
    expect(bytes[2], 0x44);
    expect(bytes[3], 0x46);
  });
}
