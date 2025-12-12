import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../controllers/player_controller.dart';

class PurchaseManager extends GetxController {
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

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  final RxBool isLoading = true.obs;
  final RxBool isAvailable = false.obs;
  final RxString errorMessage = ''.obs;

  List<ProductDetails> _products = [];
  Map<String, ProductDetails> _productMap = {};

  @override
  void onInit() {
    super.onInit();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // تحقق من توفر خدمة الشراء
      final bool available = await _inAppPurchase.isAvailable();
      if (!available) {
        isAvailable.value = false;
        errorMessage.value = 'خدمة الشراء غير متاحة';
        return;
      }

      // تحميل المنتجات
      const Set<String> productIds = {
        gems100,
        gems500,
        gems1000,
        ship2,
        ship3,
        ship4,
        ship5,
        ship6,
        ship7,
        ship8,
      };

      final ProductDetailsResponse response =
          await _inAppPurchase.queryProductDetails(productIds);

      if (response.error != null) {
        errorMessage.value =
            'خطأ في تحميل المنتجات: ${response.error!.message}';
        return;
      }

      _products = response.productDetails;
      _productMap = {for (var product in _products) product.id: product};

      if (_products.isEmpty) {
        errorMessage.value = 'لا توجد منتجات متاحة';
        return;
      }

      // الاستماع للمشتريات
      _inAppPurchase.purchaseStream.listen(_onPurchaseUpdate);

      isAvailable.value = true;
    } catch (e) {
      errorMessage.value = 'خطأ في التهيئة: $e';
    } finally {
      isLoading.value = false;
    }
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      _handlePurchase(purchaseDetails);
    }
  }

  Future<void> _handlePurchase(PurchaseDetails purchaseDetails) async {
    if (purchaseDetails.status == PurchaseStatus.purchased) {
      // معالجة الشراء الناجح
      await _processPurchase(purchaseDetails.productID);

      Get.snackbar(
        'نجح الشراء',
        'تم الشراء بنجاح!',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } else if (purchaseDetails.status == PurchaseStatus.error) {
      Get.snackbar(
        'خطأ في الشراء',
        purchaseDetails.error?.message ?? 'حدث خطأ غير معروف',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }

    // إنهاء المعاملة
    if (purchaseDetails.pendingCompletePurchase) {
      await _inAppPurchase.completePurchase(purchaseDetails);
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

  String getFormattedPrice(String productId) {
    final product = _productMap[productId];
    return product?.price ?? '\$0.00';
  }

  Future<void> buyProduct(String productId) async {
    try {
      final product = _productMap[productId];
      if (product == null) {
        throw Exception('المنتج غير موجود');
      }

      final PurchaseParam purchaseParam =
          PurchaseParam(productDetails: product);
      await _inAppPurchase.buyConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      Get.snackbar(
        'خطأ في الشراء',
        'فشل في بدء عملية الشراء: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> restorePurchases() async {
    try {
      await _inAppPurchase.restorePurchases();
      Get.snackbar(
        'استعادة المشتريات',
        'تم استعادة المشتريات بنجاح',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'خطأ',
        'فشل في استعادة المشتريات: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void retry() {
    _initialize();
  }
}
