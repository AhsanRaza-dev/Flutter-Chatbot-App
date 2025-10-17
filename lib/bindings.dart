// auth_binding.dart
import 'package:get/get.dart';
import 'package:task/auth/auth_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthController>(
      () => AuthController(),
      fenix: true, // Keep the controller alive even when not in use
    );
  }
}