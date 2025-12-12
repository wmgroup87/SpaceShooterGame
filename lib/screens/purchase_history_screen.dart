import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../managers/purchase_manager.dart';

class PurchaseHistoryScreen extends StatelessWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final purchaseManager = Get.find<PurchaseManager>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل المشتريات'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            onPressed: () => purchaseManager.restorePurchases(),
            tooltip: 'استعادة المشتريات',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0B0B2D),
              Color(0xFF1A1A4F),
            ],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shopping_bag,
                size: 80,
                color: Colors.white54,
              ),
              SizedBox(height: 20),
              Text(
                'سيتم إضافة سجل المشتريات قريباً',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
