import 'package:flutter/material.dart';
import 'pages/splash_page.dart';
import 'services/api_service.dart';
import 'theme/app_colors.dart';

void main() {
  runApp(const DebugTikApp());
}

class DebugTikApp extends StatelessWidget {
  const DebugTikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DebugTIK',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey, // global key untuk redirect 401
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: AppColors.slate50,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.sky600),
      ),
      home: const SplashPage(),
    );
  }
}
