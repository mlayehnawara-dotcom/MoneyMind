import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymind/core/services/security_service.dart';
import 'package:moneymind/core/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SecurityService security;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    security = SecurityService();
  });
  test(
    'PIN is derived with a random salt; plaintext is never stored',
    () async {
      expect(await security.hasPin, isFalse);
      await security.setPin('123456');
      expect(await security.hasPin, isTrue);
      final storage = const FlutterSecureStorage();
      final firstHash = await storage.read(key: 'pin_record');
      expect(firstHash, isNot(contains('123456')));
      expect(await security.verify('123456'), isTrue);
      expect(await security.verify('654321'), isFalse);
      await security.setPin('123456');
      expect(await storage.read(key: 'pin_record'), isNot(firstHash));
      await security.removePin();
      expect(await security.hasPin, isFalse);
    },
  );
  test('five wrong attempts trigger a persistent cooldown', () async {
    await security.setPin('123456');
    for (var i = 0; i < 5; i++) {
      expect(await security.verify('000000'), isFalse);
    }
    await expectLater(security.verify('123456'), throwsFormatException);
    await expectLater(
      SecurityService().verify('123456'),
      throwsFormatException,
    );
  });
  test('invalid PINs rejected', () async {
    for (final pin in ['', '123', '1234567', 'abcdef']) {
      await expectLater(security.setPin(pin), throwsFormatException);
    }
  });
  test('notification identifiers are stable and fit signed Android IDs', () {
    expect(
      NotificationService.identifier('budget:food:70'),
      NotificationService.identifier('budget:food:70'),
    );
    expect(
      NotificationService.identifier('budget:food:70'),
      isNot(NotificationService.identifier('budget:food:90')),
    );
    expect(
      NotificationService.identifier('récurrent'),
      inInclusiveRange(0, 0x7fffffff),
    );
  });
}
