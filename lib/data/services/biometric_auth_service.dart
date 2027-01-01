import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

enum BiometricAuthStatus {
  authenticated,
  simulatedForDesktopWeb,
  cancelledOrFailed,
}

/// Wraps iOS Face ID / Touch ID and Android biometrics via `local_auth`,
/// with a graceful visual-preview fallback when running on Web or simulators.
class BiometricAuthService {
  BiometricAuthService({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  Future<bool> isHardwareAvailable() async {
    if (kIsWeb) return false;
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<BiometricAuthStatus> authenticate({
    String reason = 'Mở khóa két tài chính Kova',
  }) async {
    if (kIsWeb) {
      return BiometricAuthStatus.simulatedForDesktopWeb;
    }
    final isMobile =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    try {
      final available = await isHardwareAvailable();
      if (!available) {
        return isMobile
            ? BiometricAuthStatus.cancelledOrFailed
            : BiometricAuthStatus.simulatedForDesktopWeb;
      }
      final didAuth = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      return didAuth
          ? BiometricAuthStatus.authenticated
          : BiometricAuthStatus.cancelledOrFailed;
    } catch (_) {
      return isMobile
          ? BiometricAuthStatus.cancelledOrFailed
          : BiometricAuthStatus.simulatedForDesktopWeb;
    }
  }
}
