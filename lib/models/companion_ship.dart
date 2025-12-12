import 'package:get/get.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode;

class CompanionShip {
  final String id;
  final String name;
  final String imagePath;
  final int price;
  final double health;
  final double power;
  final double speed;
  final String description;
  final double fireRate; // معدل إطلاق النار
  final bool isUnlocked;
  final bool isEquipped;
  final String bulletType; // نوع الرصاص
  final double bulletSpeed; // سرعة الرصاص
  final int bulletDamage; // قوة الضرر

  CompanionShip({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.price,
    required this.health,
    required this.power,
    required this.speed,
    required this.description,
    required this.fireRate,
    required this.isUnlocked,
    required this.isEquipped,
    required this.bulletType,
    required this.bulletSpeed,
    required this.bulletDamage,
  });
}

class CompanionShipController extends GetxController {
  final RxList<CompanionShip> availableShips = <CompanionShip>[
    CompanionShip(
      id: 'drone1',
      name: 'المدمر الخفيف',
      imagePath: 'assets/images/companion_drone1.png',
      price: 1000,
      health: 100,
      power: 50,
      speed: 80,
      description: 'مركبة سريعة وخفيفة مع قدرة متوسطة على إطلاق النار',
      fireRate: 0.5,
      isUnlocked: false,
      isEquipped: false,
      bulletType: 'laser',
      bulletSpeed: 300,
      bulletDamage: 20,
    ),
    CompanionShip(
      id: 'drone2',
      name: 'المدمر الثقيل',
      imagePath: 'assets/images/companion_drone2.png',
      price: 2000,
      health: 150,
      power: 80,
      speed: 60,
      description: 'مركبة قوية مع قدرة عالية على الضرر',
      fireRate: 0.8,
      isUnlocked: false,
      isEquipped: false,
      bulletType: 'plasma',
      bulletSpeed: 250,
      bulletDamage: 35,
    ),
    CompanionShip(
      id: 'drone3',
      name: 'المدافع السريع',
      imagePath: 'assets/images/companion_drone3.png',
      price: 3000,
      health: 80,
      power: 40,
      speed: 100,
      description: 'مركبة فائقة السرعة مع معدل إطلاق نار عالي',
      fireRate: 0.3,
      isUnlocked: false,
      isEquipped: false,
      bulletType: 'rapid',
      bulletSpeed: 350,
      bulletDamage: 15,
    ),
    CompanionShip(
      id: 'drone4',
      name: 'المدفعي المتقدم',
      imagePath: 'assets/images/companion_drone4.png',
      price: 4000,
      health: 120,
      power: 90,
      speed: 70,
      description: 'مركبة متوازنة مع قدرة عالية على التدمير',
      fireRate: 0.6,
      isUnlocked: false,
      isEquipped: false,
      bulletType: 'cannon',
      bulletSpeed: 280,
      bulletDamage: 40,
    ),
    CompanionShip(
      id: 'drone5',
      name: 'الحامي الفائق',
      imagePath: 'assets/images/companion_drone5.png',
      price: 5000,
      health: 200,
      power: 60,
      speed: 50,
      description: 'مركبة دفاعية قوية مع قدرة عالية على البقاء',
      fireRate: 1.0,
      isUnlocked: false,
      isEquipped: false,
      bulletType: 'shield',
      bulletSpeed: 200,
      bulletDamage: 25,
    ),
    CompanionShip(
      id: 'drone6',
      name: 'المدمر النخبة',
      imagePath: 'assets/images/companion_drone6.png',
      price: 6000,
      health: 150,
      power: 100,
      speed: 90,
      description: 'مركبة نخبة متطورة تجمع بين القوة والسرعة',
      fireRate: 0.4,
      isUnlocked: false,
      isEquipped: false,
      bulletType: 'elite',
      bulletSpeed: 320,
      bulletDamage: 45,
    ),
  ].obs;

  // الحصول على المركبة المجهزة لليسار
  Rx<CompanionShip?> equippedLeftShip = Rx<CompanionShip?>(null);

  // الحصول على المركبة المجهزة لليمين
  Rx<CompanionShip?> equippedRightShip = Rx<CompanionShip?>(null);

  @override
  void onInit() {
    super.onInit();
    loadCompanionData();
  }

  Future<void> loadCompanionData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final companionData = prefs.getString('companion_ships_data');

      if (companionData != null) {
        final List<dynamic> decoded = jsonDecode(companionData);
        final List<CompanionShip> loadedShips = decoded.map((shipData) {
          return CompanionShip(
            id: shipData['id'],
            name: shipData['name'],
            imagePath: shipData['imagePath'],
            price: shipData['price'],
            health: shipData['health'],
            power: shipData['power'],
            speed: shipData['speed'],
            description: shipData['description'],
            fireRate: shipData['fireRate'],
            isUnlocked: shipData['isUnlocked'],
            isEquipped: shipData['isEquipped'],
            bulletType: shipData['bulletType'],
            bulletSpeed: shipData['bulletSpeed'],
            bulletDamage: shipData['bulletDamage'],
          );
        }).toList();

        availableShips.assignAll(loadedShips);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading companion data: $e');
      }
    }
  }

  Future<void> saveCompanionData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Map<String, dynamic>> shipsData = availableShips
          .map((ship) => {
                'id': ship.id,
                'name': ship.name,
                'imagePath': ship.imagePath,
                'price': ship.price,
                'health': ship.health,
                'power': ship.power,
                'speed': ship.speed,
                'description': ship.description,
                'fireRate': ship.fireRate,
                'isUnlocked': ship.isUnlocked,
                'isEquipped': ship.isEquipped,
                'bulletType': ship.bulletType,
                'bulletSpeed': ship.bulletSpeed,
                'bulletDamage': ship.bulletDamage,
              })
          .toList();

      await prefs.setString('companion_ships_data', jsonEncode(shipsData));
    } catch (e) {
      if (kDebugMode) {
        print('Error saving companion data: $e');
      }
    }
  }

  Future<bool> purchaseShip(String shipId) async {
    final ship = availableShips.firstWhere((ship) => ship.id == shipId);
    final playerController = Get.find<PlayerController>();

    if (playerController.player.value.gems >= ship.price) {
      // خصم السعر من جواهر اللاعب
      await playerController.addGems(-ship.price);

      // تحديث حالة المركبة
      final index = availableShips.indexWhere((s) => s.id == shipId);
      availableShips[index] = CompanionShip(
        id: ship.id,
        name: ship.name,
        imagePath: ship.imagePath,
        price: ship.price,
        health: ship.health,
        power: ship.power,
        speed: ship.speed,
        description: ship.description,
        fireRate: ship.fireRate,
        isUnlocked: true,
        isEquipped: false,
        bulletType: ship.bulletType,
        bulletSpeed: ship.bulletSpeed,
        bulletDamage: ship.bulletDamage,
      );

      // حفظ البيانات
      await saveCompanionData();

      // تحديث PlayerController
      playerController.updateCompanionShips(availableShips
          .where((ship) => ship.isUnlocked)
          .map((ship) => ship.id)
          .toList());

      update();

      Get.snackbar(
        'تم الشراء',
        'تم شراء ${ship.name} بنجاح',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );

      return true;
    } else {
      Get.snackbar(
        'خطأ',
        'لا تمتلك جواهر كافية لشراء ${ship.name}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  // تجهيز مركبة
  void equipShip(String shipId, bool isLeftSide) {
    final ship = availableShips.firstWhere((ship) => ship.id == shipId);
    if (!ship.isUnlocked) return;

    if (isLeftSide) {
      equippedLeftShip.value = ship;
    } else {
      equippedRightShip.value = ship;
    }

    update();
  }

  // حفظ البيانات
  Future<void> saveData() async {
    // TODO: Implement save data
  }

  // تحميل البيانات
  Future<void> loadData() async {
    // TODO: Implement load data
  }
}
