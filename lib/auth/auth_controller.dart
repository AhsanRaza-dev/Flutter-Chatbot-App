// auth_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:async';

class AuthController extends GetxController {
  static AuthController get instance => Get.find();

  // Firebase Auth instance
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Observables
  final Rx<User?> _firebaseUser = Rx<User?>(null);
  final RxBool isLoading = false.obs;
  final RxBool isUpdatingProfile = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isEmailVerified = false.obs;
  final RxBool isCheckingVerification = false.obs;
  final RxBool canResendEmail = true.obs;
  final RxInt resendCooldown = 0.obs;
  final RxString localProfileImagePath = ''.obs;
  final RxBool isInitialized = false.obs;

  // Timer for verification checking and resend cooldown
  Timer? _verificationTimer;
  Timer? _resendTimer;

  // Getters
  User? get user => _firebaseUser.value;
  bool get isLoggedIn => _firebaseUser.value != null;
  String? get profileImagePath =>
      localProfileImagePath.value.isEmpty ? null : localProfileImagePath.value;

  @override
  void onInit() {
    super.onInit();
    _initializeController();
  }

  @override
  void onClose() {
    _verificationTimer?.cancel();
    _resendTimer?.cancel();
    super.onClose();
  }

  // Initialize controller with error handling
  void _initializeController() {
    try {
      // Set initial user state
      _firebaseUser.value = _auth.currentUser;

      // Bind the firebase user to the controller with error handling
      _firebaseUser.bindStream(
        _auth.authStateChanges().handleError((error) {
          debugPrint('Auth state change error: $error');
          return null;
        }),
      );

      // Listen to auth state changes with error handling
      ever(_firebaseUser, (User? user) {
        try {
          _handleAuthStateChange(user);
        } catch (e) {
          debugPrint('Error handling auth state change: $e');
          // Fallback: try to recover after a delay
          Future.delayed(const Duration(seconds: 1), () {
            try {
              _handleAuthStateChange(user);
            } catch (e) {
              debugPrint('Fallback auth state handling failed: $e');
            }
          });
        }
      });

      // Load local profile image path
      _loadLocalProfileImagePath();

      isInitialized.value = true;
    } catch (e) {
      debugPrint('AuthController initialization error: $e');
      isInitialized.value = true; // Set to true to prevent infinite loading
    }
  }

  // Load local profile image path from SharedPreferences
  Future<void> _loadLocalProfileImagePath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId != null) {
        final imagePath = prefs.getString('profile_image_$currentUserId') ?? '';
        if (imagePath.isNotEmpty && await File(imagePath).exists()) {
          localProfileImagePath.value = imagePath;
        } else {
          // Clean up invalid path
          await prefs.remove('profile_image_$currentUserId');
          localProfileImagePath.value = '';
        }
      }
    } catch (e) {
      debugPrint('Error loading local profile image path: $e');
      localProfileImagePath.value = '';
    }
  }

  // Save local profile image path to SharedPreferences
  Future<void> _saveLocalProfileImagePath(String path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId != null) {
        await prefs.setString('profile_image_$currentUserId', path);
        localProfileImagePath.value = path;
      }
    } catch (e) {
      debugPrint('Error saving local profile image path: $e');
    }
  }

  // Clear local profile image path
  Future<void> _clearLocalProfileImagePath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUserId = _auth.currentUser?.uid;
      if (currentUserId != null) {
        await prefs.remove('profile_image_$currentUserId');
      }
      localProfileImagePath.value = '';
    } catch (e) {
      debugPrint('Error clearing local profile image path: $e');
    }
  }

  // Safe navigation method to prevent crashes - UPDATED
  void _safeNavigate(String route) {
    if (!isInitialized.value) return;

    // Only navigate if we're not already on a valid route
    // Don't force navigation when user is on profile or other valid screens
    List<String> validRoutes = ['/home', '/profile'];

    // Use WidgetsBinding to ensure navigation happens after current frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Only navigate if current route is not valid or if we're going to auth/verification
      if (route == '/auth' ||
          route == '/email-verification' ||
          !validRoutes.contains(Get.currentRoute)) {
        if (Get.currentRoute != route) {
          try {
            Get.offAllNamed(route);
          } catch (e) {
            debugPrint('Navigation error: $e');
            // Fallback navigation with delay
            Future.delayed(const Duration(milliseconds: 100), () {
              try {
                if (Get.currentRoute != route) {
                  Get.offAllNamed(route);
                }
              } catch (e) {
                debugPrint('Fallback navigation failed: $e');
              }
            });
          }
        }
      }
    });
  }

  // Handle authentication state changes
  void _handleAuthStateChange(User? user) {
    if (user == null) {
      // User signed out
      _stopVerificationTimer();
      isEmailVerified.value = false;
      localProfileImagePath.value = '';
      _safeNavigate('/auth');
    } else {
      // User signed in
      isEmailVerified.value = user.emailVerified;
      _loadLocalProfileImagePath(); // Load profile image for the current user
      _setInitialScreen(user);
    }
  }

  // Set initial screen based on auth state - UPDATED
  void _setInitialScreen(User? user) {
    if (user == null) {
      _safeNavigate('/auth');
    } else if (!user.emailVerified) {
      // Only navigate to email verification if not already there or on a valid screen
      if (Get.currentRoute != '/email-verification') {
        _safeNavigate('/email-verification');
      }
      _startVerificationTimer();
    } else {
      _stopVerificationTimer();
      // Only navigate to home if user is on auth or email verification screen
      if (Get.currentRoute == '/auth' ||
          Get.currentRoute == '/email-verification') {
        _safeNavigate('/home');
      }
    }
  }

  // Start automatic verification checking
  void _startVerificationTimer() {
    _stopVerificationTimer(); // Stop any existing timer

    _verificationTimer = Timer.periodic(const Duration(seconds: 5), (
      timer,
    ) async {
      await _checkEmailVerification();
    });
  }

  // Stop verification timer
  void _stopVerificationTimer() {
    _verificationTimer?.cancel();
    _verificationTimer = null;
  }

  // Check email verification status
  Future<void> _checkEmailVerification() async {
    if (isCheckingVerification.value) return;

    try {
      isCheckingVerification.value = true;
      User? currentUser = _auth.currentUser;

      if (currentUser != null) {
        await currentUser.reload();
        User? refreshedUser = _auth.currentUser;

        if (refreshedUser != null && refreshedUser.emailVerified) {
          isEmailVerified.value = true;
          _stopVerificationTimer();

          _showSnackbar(
            'Success',
            'Email verified successfully!',
            const Color(0xFF4ECDC4),
          );

          // Navigate to home after verification
          _safeNavigate('/home');
        }
      }
    } catch (e) {
      // Silently handle errors during automatic checking
      debugPrint('Error checking email verification: $e');
    } finally {
      isCheckingVerification.value = false;
    }
  }

  // Start resend cooldown timer
  void _startResendCooldown() {
    canResendEmail.value = false;
    resendCooldown.value = 60; // 60 seconds cooldown

    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendCooldown.value > 0) {
        resendCooldown.value--;
      } else {
        canResendEmail.value = true;
        timer.cancel();
      }
    });
  }

  // Safe snackbar method
  void _showSnackbar(String title, String message, Color backgroundColor) {
    try {
      Get.snackbar(
        title,
        message,
        snackPosition: SnackPosition.TOP,
        backgroundColor: backgroundColor,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    } catch (e) {
      debugPrint('Error showing snackbar: $e');
    }
  }

  // Clear error message
  void clearError() {
    errorMessage.value = '';
  }

  // Email and Password Registration
  Future<void> registerWithEmailAndPassword(
    String email,
    String password,
    String name,
  ) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // Validate inputs
      if (email.trim().isEmpty || password.isEmpty || name.trim().isEmpty) {
        throw Exception('All fields are required');
      }

      if (!GetUtils.isEmail(email.trim())) {
        throw Exception('Please enter a valid email address');
      }

      if (password.length < 6) {
        throw Exception('Password must be at least 6 characters long');
      }

      // Create user with email and password
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );

      // Update display name
      await userCredential.user?.updateDisplayName(name.trim());
      await userCredential.user?.reload();

      // Send email verification
      await userCredential.user?.sendEmailVerification();
      _startResendCooldown();

      _showSnackbar(
        'Success',
        'Account created successfully! Please verify your email.',
        const Color(0xFF4ECDC4),
      );
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
      _showSnackbar('Error', errorMessage.value, const Color(0xFFFF6B6B));
    } finally {
      isLoading.value = false;
    }
  }

  // Email and Password Login
  Future<void> loginWithEmailAndPassword(String email, String password) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // Validate inputs
      if (email.trim().isEmpty || password.isEmpty) {
        throw Exception('Email and password are required');
      }

      if (!GetUtils.isEmail(email.trim())) {
        throw Exception('Please enter a valid email address');
      }

      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Check if email is verified
      if (userCredential.user != null && !userCredential.user!.emailVerified) {
        _showSnackbar(
          'Email Not Verified',
          'Please verify your email before signing in.',
          const Color(0xFFFFA726),
        );
        // Don't navigate here, let _handleAuthStateChange handle it
        return;
      }

      _showSnackbar('Success', 'Welcome back!', const Color(0xFF4ECDC4));

      // Navigation will be handled by _handleAuthStateChange
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
      _showSnackbar('Error', errorMessage.value, const Color(0xFFFF6B6B));
    } finally {
      isLoading.value = false;
    }
  }

  // Send Email Verification
  Future<void> sendEmailVerification() async {
    if (!canResendEmail.value) {
      _showSnackbar(
        'Please Wait',
        'You can resend the email again in ${resendCooldown.value} seconds.',
        const Color(0xFFFFA726),
      );
      return;
    }

    try {
      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('No user is currently signed in');
      }

      if (currentUser.emailVerified) {
        _showSnackbar(
          'Already Verified',
          'Your email is already verified!',
          const Color(0xFF4ECDC4),
        );
        return;
      }

      await currentUser.sendEmailVerification();
      _startResendCooldown();

      _showSnackbar(
        'Success',
        'Verification email sent to ${currentUser.email}',
        const Color(0xFF4ECDC4),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'too-many-requests') {
        _showSnackbar(
          'Too Many Requests',
          'Too many verification emails sent. Please wait before trying again.',
          const Color(0xFFFF6B6B),
        );
      } else {
        _handleFirebaseAuthError(e);
      }
    } catch (e) {
      _showSnackbar(
        'Error',
        e.toString().replaceAll('Exception: ', ''),
        const Color(0xFFFF6B6B),
      );
    }
  }

  // Manual check for email verification
  Future<void> checkEmailVerification() async {
    try {
      isCheckingVerification.value = true;
      User? currentUser = _auth.currentUser;

      if (currentUser == null) {
        throw Exception('No user is currently signed in');
      }

      await currentUser.reload();
      User? refreshedUser = _auth.currentUser;

      if (refreshedUser != null) {
        isEmailVerified.value = refreshedUser.emailVerified;

        if (refreshedUser.emailVerified) {
          _stopVerificationTimer();
          _showSnackbar(
            'Success',
            'Email verified successfully!',
            const Color(0xFF4ECDC4),
          );
          _safeNavigate('/home');
        } else {
          _showSnackbar(
            'Not Verified',
            'Email is not verified yet. Please check your inbox.',
            const Color(0xFFFFA726),
          );
        }
      }
    } catch (e) {
      _showSnackbar(
        'Error',
        'Failed to check verification status. Please try again.',
        const Color(0xFFFF6B6B),
      );
    } finally {
      isCheckingVerification.value = false;
    }
  }

  // Skip email verification (for testing purposes - not recommended for production)
  void skipEmailVerification() {
    Get.dialog(
      AlertDialog(
        title: const Text('Skip Verification?'),
        content: const Text(
          'Skipping email verification is not recommended. Your account may have limited functionality.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Get.back();
              _stopVerificationTimer();
              _safeNavigate('/home');
            },
            child: const Text('Skip', style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
  }

  // Reset Password
  Future<void> resetPassword(String email) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      if (email.trim().isEmpty) {
        throw Exception('Email is required');
      }

      if (!GetUtils.isEmail(email.trim())) {
        throw Exception('Please enter a valid email address');
      }

      await _auth.sendPasswordResetEmail(email: email.trim());

      _showSnackbar(
        'Success',
        'Password reset email sent! Check your inbox.',
        const Color(0xFF4ECDC4),
      );
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
    } catch (e) {
      errorMessage.value = e.toString().replaceAll('Exception: ', '');
      _showSnackbar('Error', errorMessage.value, const Color(0xFFFF6B6B));
    } finally {
      isLoading.value = false;
    }
  }

  // Update Display Name
  Future<bool> updateDisplayName(String newName) async {
    try {
      isUpdatingProfile.value = true;

      if (newName.trim().isEmpty) {
        throw Exception('Display name cannot be empty');
      }

      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('No user is currently signed in');
      }

      await currentUser.updateDisplayName(newName.trim());
      await currentUser.reload();

      // Update the observable
      _firebaseUser.value = _auth.currentUser;

      return true;
    } on FirebaseAuthException catch (e) {
      _handleFirebaseAuthError(e);
      return false;
    } catch (e) {
      _showSnackbar(
        'Error',
        e.toString().replaceAll('Exception: ', ''),
        const Color(0xFFFF6B6B),
      );
      return false;
    } finally {
      isUpdatingProfile.value = false;
    }
  }

  // Update Email
  Future<bool> updateEmail(String newEmail) async {
    try {
      isUpdatingProfile.value = true;

      if (newEmail.trim().isEmpty) {
        throw Exception('Email cannot be empty');
      }

      if (!GetUtils.isEmail(newEmail.trim())) {
        throw Exception('Please enter a valid email address');
      }

      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('No user is currently signed in');
      }

      // Check if email is different
      if (currentUser.email == newEmail.trim()) {
        throw Exception('New email is the same as current email');
      }

      // Use verifyBeforeUpdateEmail instead of updateEmail
      await currentUser.verifyBeforeUpdateEmail(newEmail.trim());

      _showSnackbar(
        'Success',
        'Verification email sent to ${newEmail.trim()}. Please verify to complete the email update.',
        const Color(0xFF4ECDC4),
      );

      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        _showSnackbar(
          'Error',
          'Please sign in again before updating your email',
          const Color(0xFFFF6B6B),
        );
      } else {
        _handleFirebaseAuthError(e);
      }
      return false;
    } catch (e) {
      _showSnackbar(
        'Error',
        e.toString().replaceAll('Exception: ', ''),
        const Color(0xFFFF6B6B),
      );
      return false;
    } finally {
      isUpdatingProfile.value = false;
    }
  }

  // Update Profile Image (Store Locally)
  Future<bool> updateProfileImage(File imageFile) async {
    try {
      isUpdatingProfile.value = true;

      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('No user is currently signed in');
      }

      // Validate file
      if (!await imageFile.exists()) {
        throw Exception('Selected image file does not exist');
      }

      // Get app documents directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final Directory profileImagesDir = Directory(
        '${appDocDir.path}/profile_images',
      );

      // Create directory if it doesn't exist
      if (!await profileImagesDir.exists()) {
        await profileImagesDir.create(recursive: true);
      }

      // Create new file name
      final String fileName =
          '${currentUser.uid}_profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final String newPath = '${profileImagesDir.path}/$fileName';

      // Delete old profile image if exists
      if (localProfileImagePath.value.isNotEmpty) {
        try {
          final File oldFile = File(localProfileImagePath.value);
          if (await oldFile.exists()) {
            await oldFile.delete();
          }
        } catch (e) {
          debugPrint('Error deleting old profile image: $e');
        }
      }

      // Copy the selected image to app directory
      await imageFile.copy(newPath);

      // Save the path
      await _saveLocalProfileImagePath(newPath);

      _showSnackbar(
        'Success',
        'Profile image updated successfully!',
        const Color(0xFF4ECDC4),
      );

      return true;
    } catch (e) {
      _showSnackbar(
        'Error',
        'Failed to update profile image: ${e.toString()}',
        const Color(0xFFFF6B6B),
      );
      return false;
    } finally {
      isUpdatingProfile.value = false;
    }
  }

  // Update Complete Profile (name, email, and optionally image)
  Future<bool> updateProfile({
    String? displayName,
    String? email,
    File? profileImage,
  }) async {
    try {
      isUpdatingProfile.value = true;
      bool allUpdatesSuccessful = true;

      // Update display name if provided
      if (displayName != null && displayName.trim().isNotEmpty) {
        bool nameUpdateSuccess = await updateDisplayName(displayName);
        if (!nameUpdateSuccess) allUpdatesSuccessful = false;
      }

      // Update email if provided
      if (email != null && email.trim().isNotEmpty) {
        bool emailUpdateSuccess = await updateEmail(email);
        if (!emailUpdateSuccess) allUpdatesSuccessful = false;
      }

      // Update profile image if provided
      if (profileImage != null) {
        bool imageUpdateSuccess = await updateProfileImage(profileImage);
        if (!imageUpdateSuccess) allUpdatesSuccessful = false;
      }

      if (allUpdatesSuccessful) {
        _showSnackbar(
          'Success',
          'Profile updated successfully!',
          const Color(0xFF4ECDC4),
        );
      }

      return allUpdatesSuccessful;
    } catch (e) {
      _showSnackbar(
        'Error',
        'Failed to update profile: ${e.toString()}',
        const Color(0xFFFF6B6B),
      );
      return false;
    } finally {
      isUpdatingProfile.value = false;
    }
  }

  // Delete Profile Image
  Future<bool> deleteProfileImage() async {
    try {
      isUpdatingProfile.value = true;

      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('No user is currently signed in');
      }

      // Delete local image file
      if (localProfileImagePath.value.isNotEmpty) {
        try {
          final File imageFile = File(localProfileImagePath.value);
          if (await imageFile.exists()) {
            await imageFile.delete();
          }
        } catch (e) {
          debugPrint('Error deleting profile image file: $e');
        }
      }

      // Clear the path
      await _clearLocalProfileImagePath();

      _showSnackbar(
        'Success',
        'Profile image removed successfully',
        const Color(0xFF4ECDC4),
      );

      return true;
    } catch (e) {
      _showSnackbar(
        'Error',
        'Failed to remove profile image: ${e.toString()}',
        const Color(0xFFFF6B6B),
      );
      return false;
    } finally {
      isUpdatingProfile.value = false;
    }
  }

  // Sign Out
  Future<void> signOut() async {
    try {
      _stopVerificationTimer();
      await _auth.signOut();

      _showSnackbar(
        'Success',
        'Signed out successfully',
        const Color(0xFF4ECDC4),
      );
    } catch (e) {
      _showSnackbar(
        'Error',
        'Failed to sign out. Please try again.',
        const Color(0xFFFF6B6B),
      );
    }
  }

  // Delete Account
  Future<void> deleteAccount() async {
    try {
      isLoading.value = true;

      // Show confirmation dialog
      bool confirmed =
          await Get.dialog<bool>(
            AlertDialog(
              title: const Text('Delete Account'),
              content: const Text(
                'Are you sure you want to delete your account? This action cannot be undone.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Get.back(result: false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Get.back(result: true),
                  child: const Text(
                    'Delete',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ) ??
          false;

      if (!confirmed) {
        isLoading.value = false;
        return;
      }

      // Delete local profile image
      await deleteProfileImage();

      // Delete the user account
      _stopVerificationTimer();
      await _auth.currentUser?.delete();

      _showSnackbar(
        'Success',
        'Account deleted successfully',
        const Color(0xFF4ECDC4),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        _showSnackbar(
          'Error',
          'Please sign in again before deleting your account',
          const Color(0xFFFF6B6B),
        );
      } else {
        _handleFirebaseAuthError(e);
      }
    } catch (e) {
      _showSnackbar(
        'Error',
        'Failed to delete account. Please try again.',
        const Color(0xFFFF6B6B),
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Enhanced error handling for Firebase Auth errors
  void _handleFirebaseAuthError(FirebaseAuthException e) {
    String errorMessage;

    switch (e.code) {
      case 'weak-password':
        errorMessage = 'The password provided is too weak.';
        break;
      case 'email-already-in-use':
        errorMessage = 'An account already exists for that email.';
        break;
      case 'user-not-found':
        errorMessage = 'No user found for that email.';
        break;
      case 'wrong-password':
        errorMessage = 'Wrong password provided.';
        break;
      case 'invalid-email':
        errorMessage = 'The email address is not valid.';
        break;
      case 'user-disabled':
        errorMessage = 'This user account has been disabled.';
        break;
      case 'too-many-requests':
        errorMessage = 'Too many requests. Try again later.';
        break;
      case 'operation-not-allowed':
        errorMessage = 'Signing in with Email and Password is not enabled.';
        break;
      case 'requires-recent-login':
        errorMessage = 'Please sign in again to perform this action.';
        break;
      case 'network-request-failed':
        errorMessage = 'Network error. Please check your connection.';
        break;
      case 'invalid-credential':
        errorMessage = 'The provided credentials are invalid.';
        break;
      case 'account-exists-with-different-credential':
        errorMessage =
            'An account already exists with a different sign-in method.';
        break;
      case 'credential-already-in-use':
        errorMessage =
            'This credential is already associated with a different user account.';
        break;
      default:
        errorMessage = e.message ?? 'An unknown error occurred.';
        debugPrint('Unhandled Firebase Auth Error: ${e.code} - ${e.message}');
    }

    this.errorMessage.value = errorMessage;
    _showSnackbar('Error', errorMessage, const Color(0xFFFF6B6B));
  }

  // Reload user data
  Future<void> reloadUser() async {
    try {
      await _auth.currentUser?.reload();
      _firebaseUser.value = _auth.currentUser;
      isEmailVerified.value = _auth.currentUser?.emailVerified ?? false;
    } catch (e) {
      debugPrint('Error reloading user: $e');
    }
  }

  // Re-authenticate user (needed for sensitive operations)
  Future<bool> reauthenticateUser(String password) async {
    try {
      User? currentUser = _auth.currentUser;
      if (currentUser == null || currentUser.email == null) return false;

      AuthCredential credential = EmailAuthProvider.credential(
        email: currentUser.email!,
        password: password,
      );

      await currentUser.reauthenticateWithCredential(credential);
      return true;
    } catch (e) {
      _showSnackbar(
        'Error',
        'Failed to verify password. Please try again.',
        const Color(0xFFFF6B6B),
      );
      return false;
    }
  }

  // Get user display name with fallback
  String getUserDisplayName() {
    return user?.displayName ?? 'User';
  }

  // Get user email
  String? getUserEmail() {
    return user?.email;
  }

  // Check if user has profile image
  bool hasProfileImage() {
    return localProfileImagePath.value.isNotEmpty;
  }

  // Reset controller state
  void resetState() {
    isLoading.value = false;
    isUpdatingProfile.value = false;
    errorMessage.value = '';
    isEmailVerified.value = false;
    isCheckingVerification.value = false;
    canResendEmail.value = true;
    resendCooldown.value = 0;
    localProfileImagePath.value = '';
    _stopVerificationTimer();
    _resendTimer?.cancel();
  }
}
