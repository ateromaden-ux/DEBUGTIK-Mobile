import 'package:flutter/material.dart';

import 'pages/splash_page.dart';
import 'services/api_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeService.init();
  runApp(const DebugTikApp());
}

class DebugTikApp extends StatelessWidget {
  const DebugTikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.themeModeNotifier,
      builder: (context, currentMode, _) {
        return MaterialApp(
          title: 'DebugTIK',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey, // global key untuk redirect 401
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          themeAnimationDuration: const Duration(milliseconds: 220),
          home: const SplashPage(),
        );
      },
    );
  }
}
