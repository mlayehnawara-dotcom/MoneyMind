import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class SecurityService {
  SecurityService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  final _algorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 120000,
    bits: 256,
  );
  final _auth = LocalAuthentication();
  Future<bool> get hasPin async =>
      await _storage.read(key: 'pin_record') != null;

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw const FormatException('Choisissez exactement 6 chiffres.');
    }
    final salt = SecretKeyData.random(length: 32).bytes;
    final key = await _algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    await _storage.write(
      key: 'pin_record',
      value: jsonEncode({
        'salt': base64Encode(salt),
        'hash': base64Encode(await key.extractBytes()),
      }),
    );
    await _storage.delete(key: 'pin_attempts');
    await _storage.delete(key: 'pin_blocked_until');
  }

  Future<bool> verify(String pin) async {
    final blocked =
        int.tryParse(await _storage.read(key: 'pin_blocked_until') ?? '') ?? 0;
    if (DateTime.now().millisecondsSinceEpoch < blocked) {
      throw const FormatException(
        'Trop de tentatives. Réessayez dans une minute.',
      );
    }
    final record = await _storage.read(key: 'pin_record');
    if (record == null) return false;
    final decoded = jsonDecode(record) as Map<String, dynamic>;
    final salt = decoded['salt'] as String;
    final expected = decoded['hash'] as String;
    final key = await _algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: base64Decode(salt),
    );
    final actual = await key.extractBytes();
    final bytes = base64Decode(expected);
    var difference = actual.length ^ bytes.length;
    for (var i = 0; i < actual.length && i < bytes.length; i++) {
      difference |= actual[i] ^ bytes[i];
    }
    if (difference == 0) {
      await _storage.delete(key: 'pin_attempts');
      return true;
    }
    final attempts =
        (int.tryParse(await _storage.read(key: 'pin_attempts') ?? '') ?? 0) + 1;
    await _storage.write(key: 'pin_attempts', value: '$attempts');
    if (attempts >= 5) {
      await _storage.write(
        key: 'pin_blocked_until',
        value:
            '${DateTime.now().add(const Duration(minutes: 1)).millisecondsSinceEpoch}',
      );
      await _storage.delete(key: 'pin_attempts');
    }
    return false;
  }

  Future<bool> get biometricsAvailable async =>
      await _auth.canCheckBiometrics &&
      (await _auth.getAvailableBiometrics()).isNotEmpty;
  Future<bool> unlockBiometric() => _auth.authenticate(
    localizedReason: 'Déverrouillez votre espace MoneyMind',
    biometricOnly: true,
  );
  Future<void> removePin() async {
    for (final key in ['pin_record', 'pin_attempts', 'pin_blocked_until']) {
      await _storage.delete(key: key);
    }
  }
}
