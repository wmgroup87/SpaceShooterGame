import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PurchaseTestHelper {
  static void showTestInstructions() {
    Get.dialog(
      AlertDialog(
        title: const Text('تعليمات اختبار المشتريات'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'للاختبار على الأجهزة الحقيقية:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('1. تأكد من إعداد المنتجات في Google Play Console'),
              Text('2. استخدم حساب اختبار مرخص'),
              Text('3. اختبر في وضع الإنتاج (release build)'),
              SizedBox(height: 16),
              Text(
                'للاختبار في المحاكي:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('1. سيتم استخدام وضع المحاكاة تلقائياً'),
              Text('2. جميع المشتريات وهمية'),
              Text('3. لا يتم خصم أموال حقيقية'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('فهمت'),
          ),
        ],
      ),
    );
  }
}
