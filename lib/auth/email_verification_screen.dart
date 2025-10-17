// email_verification_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:task/auth/auth_controller.dart';

class EmailVerificationScreen extends StatelessWidget {
  const EmailVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find();

    return Scaffold(
      backgroundColor: const Color(0xFF6B73FF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Email icon with animation
                Obx(
                  () => AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color:
                          authController.isEmailVerified.value
                              ? const Color(0xFF4ECDC4).withOpacity(0.3)
                              : Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(60),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          authController.isEmailVerified.value
                              ? Icons.verified_outlined
                              : Icons.email_outlined,
                          size: 60,
                          color: Colors.white,
                        ),
                        if (authController.isCheckingVerification.value)
                          const Positioned(
                            bottom: 10,
                            right: 10,
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Title
                Obx(
                  () => Text(
                    authController.isEmailVerified.value
                        ? 'Email Verified!'
                        : 'Verify Your Email',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 16),

                // Description
                Obx(
                  () => Text(
                    authController.isEmailVerified.value
                        ? 'Your email has been successfully verified.\nRedirecting to home...'
                        : 'We\'ve sent a verification link to\n${authController.user?.email ?? 'your email'}',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white.withOpacity(0.8),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 32),

                // Verification status indicator
                Obx(
                  () => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color:
                          authController.isEmailVerified.value
                              ? const Color(0xFF4ECDC4).withOpacity(0.2)
                              : Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color:
                            authController.isEmailVerified.value
                                ? const Color(0xFF4ECDC4)
                                : Colors.orange,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          authController.isEmailVerified.value
                              ? Icons.check_circle
                              : Icons.pending,
                          size: 16,
                          color:
                              authController.isEmailVerified.value
                                  ? const Color(0xFF4ECDC4)
                                  : Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          authController.isEmailVerified.value
                              ? 'Verified'
                              : 'Pending Verification',
                          style: TextStyle(
                            color:
                                authController.isEmailVerified.value
                                    ? const Color(0xFF4ECDC4)
                                    : Colors.orange,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Poppins',
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Auto-checking notification
                Obx(
                  () =>
                      authController.isCheckingVerification.value
                          ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'Checking verification status...',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          )
                          : const SizedBox.shrink(),
                ),
                const SizedBox(height: 24),

                // Action buttons
                if (!authController.isEmailVerified.value) ...[
                  // Resend email button
                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed:
                            authController.canResendEmail.value
                                ? () => authController.sendEmailVerification()
                                : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4ECDC4),
                          disabledBackgroundColor: Colors.grey,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: Text(
                          authController.canResendEmail.value
                              ? 'Resend Verification Email'
                              : 'Resend in ${authController.resendCooldown.value}s',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Manual check button
                  Obx(
                    () => SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed:
                            authController.isCheckingVerification.value
                                ? null
                                : () => authController.checkEmailVerification(),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white, width: 2),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child:
                            authController.isCheckingVerification.value
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                                : const Text(
                                  'I\'ve Verified My Email',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Help text
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.white.withOpacity(0.8),
                          size: 20,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Can\'t find the email?',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Check your spam folder or try resending the verification email.',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Bottom actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Sign out button
                    TextButton(
                      onPressed: () => authController.signOut(),
                      child: Text(
                        'Sign Out',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ),

                    // Skip button (for development/testing - remove in production)
                    if (!authController.isEmailVerified.value)
                      TextButton(
                        onPressed: () => authController.skipEmailVerification(),
                        child: Text(
                          'Skip for Now',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.4),
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
