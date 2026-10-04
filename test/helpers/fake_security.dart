import 'package:medrecords/features/security/data/device_authenticator.dart';
import 'package:medrecords/features/security/data/secure_window.dart';

class FakeAuthenticator implements DeviceAuthenticator {
  bool available = true;
  DeviceAuthResult next = DeviceAuthResult.success;
  int calls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<DeviceAuthResult> authenticate(String reason) async {
    calls++;
    return next;
  }
}

class FakeSecureWindow implements SecureWindow {
  bool? secure;

  @override
  Future<void> setSecure(bool secure) async => this.secure = secure;
}
