import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const _onboardedKey = 'onboarded';
  static const _pinHashKey = 'pin_hash';
  static const _bioKey = 'biometric_enabled';

  final _localAuth = LocalAuthentication();

  Future<bool> isOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardedKey) ?? false;
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardedKey, true);
  }

  Future<bool> hasPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinHashKey)?.isNotEmpty ?? false;
  }

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      throw const FormatException('PIN 4-6 rakamdan oluşmalıdır.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinHashKey, _hash(pin));
  }

  Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinHashKey) == _hash(pin);
  }

  Future<bool> biometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_bioKey) ?? false;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_bioKey, enabled);
  }

  Future<bool> tryBiometric() async {
    try {
      final enabled = await biometricEnabled();
      if (!enabled) {
        return false;
      }
      final canAuth =
          await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
      if (!canAuth) {
        return false;
      }
      return await _localAuth.authenticate(
        localizedReason: 'Hesapça verilerini aç',
      );
    } catch (_) {
      // Biyometrik servis kullanılamıyorsa PIN ekranına güvenli biçimde düş.
      return false;
    }
  }

  Future<bool> canUseBiometric() async {
    try {
      return await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> changePin({
    required String? currentPin,
    required String newPin,
    bool allowBiometric = false,
  }) async {
    final hasExistingPin = await hasPin();
    var authorized = !hasExistingPin;

    if (hasExistingPin && currentPin != null && currentPin.isNotEmpty) {
      authorized = await verifyPin(currentPin);
    }

    if (!authorized && allowBiometric) {
      authorized = await tryBiometric();
    }

    if (!authorized) {
      return false;
    }

    await setPin(newPin);
    return true;
  }

  String _hash(String pin) {
    return sha256.convert(utf8.encode('hesapca:$pin')).toString();
  }
}
