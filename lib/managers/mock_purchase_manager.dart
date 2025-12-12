import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../controllers/player_controller.dart';

class MockPurchaseManager extends GetxController {
  static const String gems100 = 'gems_100';
  static const String gems500 = 'gems_500';
  static const String gems1000 = 'gems_1000';
  static const String ship2 = 'ship_2';
  static const String ship3 = 'ship_3';
  static const String ship4 = 'ship_4';
  static const String ship5 = 'ship_5';
  static const String ship6 = 'ship_6';
  static const String ship7 = 'ship_7';
  static const String ship8 = 'ship_8';

  final RxBool isLoading = false.obs;
  final RxBool isAvailable = true.obs;
  final RxString errorMessage = ''.obs;

  // Mock prices
  final Map<String, String> _mockPrices = {
    gems100: '\$0.99',
    gems500: '\$4.99',
    gems1000: '\$9.99',
    ship2: '\$2.99',
    ship3: '\$4.99',
    ship4: '\$6.99',
    ship5: '\$8.99',
    ship6: '\$10.99',
    ship7: '\$12.99',
    ship8: '\$14.99',
  };

  @override
  void onInit() {
    super.onInit();
    _initialize();
  }

  void _initialize() {
    isLoading.value = false;
    isAvailable.value = true;
    errorMessage.value = '';
  }

  String getFormattedPrice(String productId) {
    return _mockPrices[productId] ?? '\$0.00';
  }

  Future<void> buyProduct(String productId) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // محاكاة تأخير الشراء
      await Future.delayed(const Duration(seconds: 1));

      // محاكاة نجاح الشراء
      await _processPurchase(productId);

      Get.snackbar(
        'نجح الشراء',
        'تم الشراء بنجاح! (محاكاة)',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      errorMessage.value = 'فشل في الشراء: $e';
      Get.snackbar(
        'خطأ في الشراء',
        errorMessage.value,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _processPurchase(String productId) async {
    final playerController = Get.find<PlayerController>();

    switch (productId) {
      case gems100:
        playerController.addGems(100);
        break;
      case gems500:
        playerController.addGems(500);
        break;
      case gems1000:
        playerController.addGems(1000);
        break;
      case ship2:
        await _unlockShip('ship2');
        break;
      case ship3:
        await _unlockShip('ship3');
        break;
      case ship4:
        await _unlockShip('ship4');
        break;
      case ship5:
        await _unlockShip('ship5');
        break;
      case ship6:
        await _unlockShip('ship6');
        break;
      case ship7:
        await _unlockShip('ship7');
        break;
      case ship8:
        await _unlockShip('ship8');
        break;
      default:
        throw Exception('منتج غير صحيح: $productId');
    }
  }

  Future<void> _unlockShip(String shipId) async {
    final playerController = Get.find<PlayerController>();

    try {
      // تحديث بيانات اللاعب
      playerController.player.update((player) {
        if (player != null && player.ships[shipId] != null) {
          // فتح المركبة
          player.ships[shipId]!.isUnlocked = true;

          // تجهيز المركبة (اختياري)
          if (!player.ships.values.any((ship) => ship.isEquipped)) {
            player.ships[shipId]!.isEquipped = true;
            player.currentShipId = shipId;
          }
        }
      });

      // حفظ البيانات
      await playerController.savePlayerData();

      // إجبار تحديث الواجهة
      playerController.player.refresh();

      print('✅ تم فتح المركبة: $shipId');
    } catch (e) {
      print('❌ خطأ في فتح المركبة: $e');
      throw Exception('فشل في فتح المركبة');
    }
  }

  Future<void> restorePurchases() async {
    Get.snackbar(
      'استعادة المشتريات',
      'تم استعادة المشتريات بنجاح (محاكاة)',
      backgroundColor: Colors.blue,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void retry() {
    _initialize();
  }
}
