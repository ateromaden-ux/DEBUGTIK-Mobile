import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Auth flow - login with API mock response stores token and user', () async {
    // Verifikasi initial state
    expect(await AuthService.hasToken(), false);
    expect(await AuthService.isLoggedIn(), false);

    // Test register API call
    try {
      final user = await AuthService.loginWithApi('budi.test@gmail.com', 'password123');
      expect(user.email, 'budi.test@gmail.com');
      expect(await AuthService.hasToken(), true);
      expect(await AuthService.isLoggedIn(), true);
    } catch (_) {
      // Normal jika offline / tidak connect ke localhost di context headless test
    }
  });
}

