import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_strings.dart';
import '../core/services/push_notification_service.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/splash_screen.dart';
import 'theme.dart';

class CampusCashApp extends ConsumerStatefulWidget {
  const CampusCashApp({super.key});

  @override
  ConsumerState<CampusCashApp> createState() => _CampusCashAppState();
}

class _CampusCashAppState extends ConsumerState<CampusCashApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(pushNotificationServiceProvider).initialize(navKey: _navigatorKey);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (previous, next) {
      final user = next.value;
      if (user != null) {
        ref.read(pushNotificationServiceProvider).syncUserFcmToken(user.uid);
      }
    });

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
