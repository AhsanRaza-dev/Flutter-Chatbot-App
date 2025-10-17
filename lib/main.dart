import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:task/auth/auth_controller.dart';
import 'package:task/auth/email_verification_screen.dart';
import 'package:task/bindings.dart';
import 'package:task/home_screen.dart';
import 'package:task/routes/routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'AI Chat Assistant',
      initialBinding: AuthBinding(),
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Color(0xFF0A0E1A),
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Poppin',
      ),
      home: AuthWrapper(),
      initialRoute: AppRoutes.auth,
      getPages: AppPages.routes,

      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<AuthController>(
      init: AuthController(),
      builder: (controller) {
        // Show loading while determining auth state
        if (controller.user == null) {
          // Check if we're still determining the auth state
          return const Scaffold(
            backgroundColor: Color(0xFF6B73FF),
            body: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          );
        }

        // User is signed in
        if (!controller.isEmailVerified.value) {
          return const EmailVerificationScreen();
        }
        // User is verified, show home
        return const GenAIHomeScreen(); // Replace with your home screen
      },
    );
  }
}
