import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/config/secure_credentials_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final store = <String, String>{};

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'write') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        store[args['key'] as String] = args['value'] as String;
        return null;
      }
      if (call.method == 'read') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        return store[args['key'] as String];
      }
      if (call.method == 'delete') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        store.remove(args['key'] as String);
        return null;
      }
      return null;
    });
  });

  tearDown(() {
    store.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('set/get/delete smtp password', () async {
    final svc = SecureCredentialsService();

    await svc.setSmtpPassword('secret');
    expect(await svc.getSmtpPassword(), 'secret');

    await svc.deleteSmtpPassword();
    expect(await svc.getSmtpPassword(), isNull);
  });
}

