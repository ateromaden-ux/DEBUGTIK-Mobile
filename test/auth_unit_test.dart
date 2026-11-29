import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Auth state starts logged out when storage is empty', () async {
    expect(await AuthService.hasToken(), false);
    expect(await AuthService.isLoggedIn(), false);
  });
}
