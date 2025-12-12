// lib/screens/gems_shop_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:space_shooter_game/managers/game_manager.dart';
import '../managers/ad_manager.dart';
import '../managers/applovin_manager.dart';
import '../managers/purchase_manager.dart';
import '../managers/mock_purchase_manager.dart';

import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart';

class GemsShopScreen extends StatelessWidget {
  const GemsShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final playerController = Get.find<PlayerController>();
    final adManager = Get.put(AdManager());

    Get.put(AppLovinManager());

    // استخدام المحاكي أو الحقيقي حسب الوضع
    dynamic purchaseManager;
    if (kDebugMode) {
      purchaseManager = Get.find<MockPurchaseManager>();
    } else {
      purchaseManager = Get.find<PurchaseManager>();
    }

    return WillPopScope(
      onWillPop: () async => true,
      child: Scaffold(
        appBar: AppBar(
          title:
              Text(kDebugMode ? 'متجر المجوهرات (تجريبي)' : 'متجر المجوهرات'),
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
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // عرض المجوهرات الحالية
                Obx(() => Card(
                      color: Colors.indigo.withOpacity(0.3),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.asset(
                              'assets/images/gem.png',
                              width: 32,
                              height: 32,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${playerController.player.value.gems}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 24),

                // قسم مشاهدة الإعلانات
                Card(
                  color: Colors.purple.withOpacity(0.3),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Text(
                          'شاهد إعلاناً واحصل على مجوهرات',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // زر مشاهدة الإعلانات
                        Obx(() => ElevatedButton.icon(
                              onPressed: !adManager.isNetworkAvailable
                                  ? () {
                                      Get.snackbar(
                                        'لا يوجد اتصال بالإنترنت',
                                        'يرجى التحقق من اتصالك بالإنترنت وإعادة المحاولة',
                                        snackPosition: SnackPosition.BOTTOM,
                                        backgroundColor:
                                            Colors.red.withOpacity(0.7),
                                        colorText: Colors.white,
                                      );
                                    }
                                  : adManager.isAdLoading
                                      ? null
                                      : () async {
                                          final result = await adManager.showRewardedAd();
                                          if (result == true) {
                                            try {
                                              Get.find<AchievementManager>().onAdWatched();
                                            } catch (e) {
                                              print('AchievementManager not found: $e');
                                            }
                                          }
                                        },
                              icon: adManager.isAdLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : !adManager.isNetworkAvailable
                                      ? const Icon(Icons.wifi_off)
                                      : const Icon(Icons.play_circle_outline),
                              label: Text(
                                !adManager.isNetworkAvailable
                                    ? 'لا يوجد اتصال بالإنترنت'
                                    : adManager.isAdLoading
                                        ? 'جاري التحميل...'
                                        : 'مشاهدة إعلان (+10 مجوهرة)',
                                style: const TextStyle(fontSize: 16),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: !adManager.isNetworkAvailable
                                    ? Colors.grey
                                    : Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                            )),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // قسم شراء المجوهرات
                const Text(
                  'شراء المجوهرات',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Obx(() {
                    if (purchaseManager.isLoading.value) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text(
                              'جاري تحميل المنتجات...',
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      );
                    }

                    if (purchaseManager.errorMessage.value.isNotEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.red,
                            ),
                            SizedBox(height: 16),
                            Text(
                              purchaseManager.errorMessage.value,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => purchaseManager.retry(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      );
                    }

                    if (!purchaseManager.isAvailable.value) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shopping_cart_outlined,
                              size: 64,
                              color: Colors.white54,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'الشراء داخل التطبيق غير متاح',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView(
                      children: [
                        _buildGemPackage(
                          gems: 100,
                          price: purchaseManager.getFormattedPrice(kDebugMode
                              ? MockPurchaseManager.gems100
                              : PurchaseManager.gems100),
                          productId: kDebugMode
                              ? MockPurchaseManager.gems100
                              : PurchaseManager.gems100,
                          purchaseManager: purchaseManager,
                          playerController: playerController,
                          bestValue: false,
                        ),
                        _buildGemPackage(
                          gems: 500,
                          price: purchaseManager.getFormattedPrice(kDebugMode
                              ? MockPurchaseManager.gems500
                              : PurchaseManager.gems500),
                          productId: kDebugMode
                              ? MockPurchaseManager.gems500
                              : PurchaseManager.gems500,
                          purchaseManager: purchaseManager,
                          playerController: playerController,
                          bestValue: true,
                        ),
                        _buildGemPackage(
                          gems: 1000,
                          price: purchaseManager.getFormattedPrice(kDebugMode
                              ? MockPurchaseManager.gems1000
                              : PurchaseManager.gems1000),
                          productId: kDebugMode
                              ? MockPurchaseManager.gems1000
                              : PurchaseManager.gems1000,
                          purchaseManager: purchaseManager,
                          playerController: playerController,
                          bestValue: false,
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGemPackage({
    required int gems,
    required String price,
    required String productId,
    required dynamic purchaseManager,
    required PlayerController playerController,
    bool bestValue = false,
  }) {
    return Stack(
      children: [
        Card(
          margin: EdgeInsets.only(bottom: 16, top: bestValue ? 8 : 0),
          color: Colors.indigo.withOpacity(0.3),
          child: InkWell(
            onTap: () async {
              try {
                // عرض رسالة التحميل
                Get.snackbar(
                  'جاري الشراء',
                  'جاري معالجة طلب الشراء...',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.blue.withOpacity(0.7),
                  colorText: Colors.white,
                  duration: const Duration(seconds: 2),
                );

                // تنفيذ الشراء
                final success = await purchaseManager.buyProduct(productId);

                if (success) {
                  // تحديث الجواهر في PlayerController
                  playerController.addGems(gems);

                  // تحديث الجواهر في GameManager أيضاً
                  try {
                    final gameManager = Get.find<GameManager>();
                    gameManager.addGems(gems);
                  } catch (e) {
                    print('خطأ في تحديث GameManager: $e');
                  }

                  // حفظ البيانات
                  await playerController.savePlayerData();

                  // عرض رسالة النجاح
                  Get.snackbar(
                    'تم الشراء بنجاح!',
                    kDebugMode
                        ? 'تم شراء $gems جوهرة بنجاح! (محاكاة)'
                        : 'تم شراء $gems جوهرة بنجاح!',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: Colors.green.withOpacity(0.7),
                    colorText: Colors.white,
                    duration: const Duration(seconds: 3),
                  );
                } else {
                  Get.snackbar(
                    'فشل الشراء',
                    'حدث خطأ أثناء عملية الشراء',
                    snackPosition: SnackPosition.BOTTOM,
                    backgroundColor: Colors.red.withOpacity(0.7),
                    colorText: Colors.white,
                    duration: const Duration(seconds: 3),
                  );
                }
              } catch (e) {
                Get.snackbar(
                  'خطأ',
                  'حدث خطأ أثناء عملية الشراء: $e',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.red.withOpacity(0.7),
                  colorText: Colors.white,
                  duration: const Duration(seconds: 3),
                );
              }
            },
            child: Container(
              decoration: BoxDecoration(
                border: bestValue
                    ? Border.all(color: Colors.amber, width: 2)
                    : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/gem.png',
                      width: 48,
                      height: 48,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$gems مجوهرة',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            price,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),
                          if (kDebugMode)
                            const Text(
                              '(محاكاة)',
                              style: TextStyle(
                                color: Colors.orange,
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white70,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (bestValue)
          Positioned(
            top: 0,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'أفضل قيمة',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
