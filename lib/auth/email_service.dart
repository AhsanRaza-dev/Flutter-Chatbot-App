// email_verification_service.dart
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Service class to handle email verification functionality
class EmailVerificationService extends GetxService {
  static EmailVerificationService get instance => Get.find();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Observables
  final RxBool _isEmailVerified = false.obs;
  final RxBool _isCheckingVerification = false.obs;
  final RxBool _canResendEmail = true.obs;
  final RxInt _resendCooldown = 0.obs;
  final RxString _lastError = ''.obs;

  // Timers
  Timer? _verificationCheckTimer;
  Timer? _resendCooldownTimer;

  // Configuration
  static const int _verificationCheckInterval = 5; // seconds
  static const int _resendCooldownDuration = 60; // seconds

  // Getters
  bool get isEmailVerified => _isEmailVerified.value;
  bool get isCheckingVerification => _isCheckingVerification.value;
  bool get canResendEmail => _canResendEmail.value;
  int get resendCooldown => _resendCooldown.value;
  String get lastError => _lastError.value;

  // Reactive getters
  RxBool get isEmailVerifiedRx => _isEmailVerified;
  RxBool get isCheckingVerificationRx => _isCheckingVerification;
  RxBool get canResendEmailRx => _canResendEmail;
  RxInt get resendCooldownRx => _resendCooldown;

  @override
  void onInit() {
    super.onInit();
    _initializeVerificationStatus();
  }

  @override
  void onClose() {
    _stopAllTimers();
    super.onClose();
  }

  /// Initialize the verification status based on current user
  void _initializeVerificationStatus() {
    User? currentUser = _auth.currentUser;
    if (currentUser != null) {
      _isEmailVerified.value = currentUser.emailVerified;
      if (!currentUser.emailVerified) {
        startAutoVerificationCheck();
      }
    }
  }

  /// Start automatic verification checking
  void startAutoVerificationCheck() {
    _stopVerificationTimer();

    if (_auth.currentUser == null || _auth.currentUser!.emailVerified) {
      return;
    }

    _verificationCheckTimer = Timer.periodic(
      Duration(seconds: _verificationCheckInterval),
      (timer) async {
        await _performVerificationCheck();
      },
    );

    if (kDebugMode) {
      print('EmailVerificationService: Started auto verification check');
    }
  }

  /// Stop automatic verification checking
  void stopAutoVerificationCheck() {
    _stopVerificationTimer();
    if (kDebugMode) {
      print('EmailVerificationService: Stopped auto verification check');
    }
  }

  /// Send email verification
  Future<EmailVerificationResult> sendEmailVerification() async {
    try {
      // Check cooldown
      if (!_canResendEmail.value) {
        return EmailVerificationResult.failure(
          'Please wait ${_resendCooldown.value} seconds before resending.',
        );
      }

      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return EmailVerificationResult.failure(
          'No user is currently signed in',
        );
      }

      // Check if already verified
      if (currentUser.emailVerified) {
        _isEmailVerified.value = true;
        return EmailVerificationResult.success('Email is already verified');
      }

      // Send verification email
      await currentUser.sendEmailVerification();

      // Start cooldown
      _startResendCooldown();

      // Clear any previous errors
      _lastError.value = '';

      if (kDebugMode) {
        print(
          'EmailVerificationService: Verification email sent to ${currentUser.email}',
        );
      }

      return EmailVerificationResult.success(
        'Verification email sent to ${currentUser.email}',
      );
    } on FirebaseAuthException catch (e) {
      String errorMessage = _getFirebaseErrorMessage(e);
      _lastError.value = errorMessage;

      if (kDebugMode) {
        print(
          'EmailVerificationService: Firebase error - ${e.code}: $errorMessage',
        );
      }

      return EmailVerificationResult.failure(errorMessage);
    } catch (e) {
      String errorMessage =
          'Failed to send verification email: ${e.toString()}';
      _lastError.value = errorMessage;

      if (kDebugMode) {
        print('EmailVerificationService: General error - $errorMessage');
      }

      return EmailVerificationResult.failure(errorMessage);
    }
  }

  /// Manually check email verification status
  Future<EmailVerificationResult> checkEmailVerification() async {
    if (_isCheckingVerification.value) {
      return EmailVerificationResult.failure(
        'Verification check already in progress',
      );
    }

    try {
      _isCheckingVerification.value = true;

      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return EmailVerificationResult.failure(
          'No user is currently signed in',
        );
      }

      // Reload user to get latest verification status
      await currentUser.reload();
      User? refreshedUser = _auth.currentUser;

      if (refreshedUser != null) {
        bool wasVerified = _isEmailVerified.value;
        _isEmailVerified.value = refreshedUser.emailVerified;

        if (refreshedUser.emailVerified) {
          // Stop auto-checking when verified
          stopAutoVerificationCheck();

          if (!wasVerified) {
            if (kDebugMode) {
              print('EmailVerificationService: Email verification confirmed!');
            }
            return EmailVerificationResult.success(
              'Email verified successfully!',
            );
          } else {
            return EmailVerificationResult.success('Email is already verified');
          }
        } else {
          return EmailVerificationResult.failure('Email is not verified yet');
        }
      }

      return EmailVerificationResult.failure(
        'Failed to check verification status',
      );
    } catch (e) {
      String errorMessage = 'Failed to check verification: ${e.toString()}';
      _lastError.value = errorMessage;

      if (kDebugMode) {
        print(
          'EmailVerificationService: Check verification error - $errorMessage',
        );
      }

      return EmailVerificationResult.failure(errorMessage);
    } finally {
      _isCheckingVerification.value = false;
    }
  }

  /// Get the current verification status without checking
  EmailVerificationStatus getVerificationStatus() {
    User? currentUser = _auth.currentUser;

    if (currentUser == null) {
      return EmailVerificationStatus.noUser;
    }

    if (currentUser.emailVerified) {
      return EmailVerificationStatus.verified;
    }

    return EmailVerificationStatus.pending;
  }

  /// Reset the service state
  void reset() {
    _stopAllTimers();
    _isEmailVerified.value = false;
    _isCheckingVerification.value = false;
    _canResendEmail.value = true;
    _resendCooldown.value = 0;
    _lastError.value = '';

    if (kDebugMode) {
      print('EmailVerificationService: Service reset');
    }
  }

  /// Update verification status based on user changes
  void updateVerificationStatus(User? user) {
    if (user == null) {
      _isEmailVerified.value = false;
      stopAutoVerificationCheck();
    } else {
      bool wasVerified = _isEmailVerified.value;
      _isEmailVerified.value = user.emailVerified;

      if (user.emailVerified && !wasVerified) {
        stopAutoVerificationCheck();
        if (kDebugMode) {
          print(
            'EmailVerificationService: User verification status updated to verified',
          );
        }
      } else if (!user.emailVerified &&
          !_verificationCheckTimer!.isActive == true) {
        startAutoVerificationCheck();
      }
    }
  }

  /// Private method to perform verification check
  Future<void> _performVerificationCheck() async {
    if (_isCheckingVerification.value) return;

    try {
      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        stopAutoVerificationCheck();
        return;
      }

      await currentUser.reload();
      User? refreshedUser = _auth.currentUser;

      if (refreshedUser != null && refreshedUser.emailVerified) {
        _isEmailVerified.value = true;
        stopAutoVerificationCheck();

        if (kDebugMode) {
          print(
            'EmailVerificationService: Auto-check detected email verification!',
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('EmailVerificationService: Auto-check error - ${e.toString()}');
      }
    }
  }

  /// Start resend cooldown timer
  void _startResendCooldown() {
    _canResendEmail.value = false;
    _resendCooldown.value = _resendCooldownDuration;

    _resendCooldownTimer?.cancel();
    _resendCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCooldown.value > 0) {
        _resendCooldown.value--;
      } else {
        _canResendEmail.value = true;
        timer.cancel();
      }
    });
  }

  /// Stop verification timer
  void _stopVerificationTimer() {
    _verificationCheckTimer?.cancel();
    _verificationCheckTimer = null;
  }

  /// Stop all timers
  void _stopAllTimers() {
    _stopVerificationTimer();
    _resendCooldownTimer?.cancel();
    _resendCooldownTimer = null;
  }

  /// Get user-friendly error message from Firebase error
  String _getFirebaseErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'too-many-requests':
        return 'Too many verification emails sent. Please wait before trying again.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
        return 'User account not found.';
      case 'network-request-failed':
        return 'Network error. Please check your connection and try again.';
      default:
        return e.message ??
            'An error occurred while sending verification email.';
    }
  }
}

/// Enum representing different verification statuses
enum EmailVerificationStatus { noUser, pending, verified }

/// Result class for email verification operations
class EmailVerificationResult {
  final bool isSuccess;
  final String message;

  const EmailVerificationResult._(this.isSuccess, this.message);

  factory EmailVerificationResult.success(String message) {
    return EmailVerificationResult._(true, message);
  }

  factory EmailVerificationResult.failure(String message) {
    return EmailVerificationResult._(false, message);
  }

  @override
  String toString() {
    return 'EmailVerificationResult(isSuccess: $isSuccess, message: $message)';
  }
}
