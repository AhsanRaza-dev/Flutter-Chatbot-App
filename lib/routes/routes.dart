import 'package:get/get.dart';
import 'package:task/auth/auth.dart';
import 'package:task/auth/email_verification_screen.dart';
import 'package:task/home_screen.dart';
import 'package:task/profile/profile.dart';

class AppRoutes {
  static const String auth = '/auth';
  static const String emailVerification = '/email-verification';
  static const String home = '/home';
  static const String profile = '/profile';
}

class AppPages {
  static final routes = [
    GetPage(
      name: AppRoutes.auth,
      page: () => const AuthScreen(), // Your auth screen
    ),
    GetPage(
      name: AppRoutes.emailVerification,
      page: () => const EmailVerificationScreen(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const GenAIHomeScreen(), // Your home screen
    ),
    GetPage(name: AppRoutes.profile, page: () => const ProfileScreen()),
  ];
}
