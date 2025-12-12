import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ErrorHandler {
  static void handleGameError(String error, {VoidCallback? onRetry}) {
    Get.snackbar(
      'خطأ في اللعبة',
      error,
      backgroundColor: Colors.red.withOpacity(0.8),
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
      mainButton: onRetry != null
          ? TextButton(
              onPressed: onRetry,
              child: const Text('إعادة المحاولة',
                  style: TextStyle(color: Colors.white)),
            )
          : null,
    );
  }
}
