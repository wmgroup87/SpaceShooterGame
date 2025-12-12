import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:space_shooter_game/managers/missile_manager.dart';
import '../models/player_model.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';

class PlayerController extends GetxController {
  final player = PlayerModel().obs;
  final RxInt _coins = 0.obs;
  int get coins => _coins.value;

  /// Initializes the PlayerController
  Future<void> init() async {
    await loadPlayerData();
  }

  Future<void> loadPlayerData() async {
    final firebaseUpdateManager = Get.find<FirebaseUpdateManager>();
    // ننتظر حتى تكتمل تهيئة Firebase قبل تحميل بيانات اللاعب
    await firebaseUpdateManager.isInitialized.stream.firstWhere((isReady) => isReady);

    try {
      final prefs = await SharedPreferences.getInstance();
      final playerJson = prefs.getString('player_data');
      final remoteShips = firebaseUpdateManager.availableShips;
      final remoteShipsMap = {for (var ship in remoteShips) ship.id: ship};

      if (playerJson != null && playerJson.isNotEmpty) {
        try {
          final Map<String, dynamic> decodedJson = jsonDecode(playerJson);
          final loadedModel = PlayerModel.fromJson(decodedJson);

          // Synchronize ship data
          for (var shipId in remoteShipsMap.keys) {
            if (loadedModel.ships.containsKey(shipId)) {
              final localShip = loadedModel.ships[shipId]!;
              final remoteShip = remoteShipsMap[shipId]!;
              loadedModel.ships[shipId] = remoteShip.copyWith(
                isUnlocked: localShip.isUnlocked,
                isEquipped: localShip.isEquipped,
                level: localShip.level,
                health: localShip.health,
                bulletDamage: localShip.bulletDamage,
                speed: localShip.speed,
                fireRate: localShip.fireRate,
              );
            } else {
              loadedModel.ships[shipId] = remoteShipsMap[shipId]!;
            }
          }

          player.value = loadedModel;
        } catch (e) {
          player.value = PlayerModel(ships: remoteShipsMap);
          await savePlayerData();
        }
      } else {
        player.value = PlayerModel(ships: remoteShipsMap);
        await savePlayerData();
      }
    } catch (e) {
      final remoteShips = firebaseUpdateManager.availableShips;
      final remoteShipsMap = {for (var ship in remoteShips) ship.id: ship};
      player.value = PlayerModel(ships: remoteShipsMap);
    }
  }

  Future<void> addGems(int amount) async {
    if (amount <= 0) return;

    if (kDebugMode) {
      print('PlayerController.addGems called with $amount gems');
      print('Current gems before update: ${player.value.gems}');
    }

    player.update((val) {
      if (val != null) {
        val.gems = (val.gems + amount).clamp(0, 999999);
        if (kDebugMode) {
          print('Gems after update: ${val.gems}');
        }
      }
    });

    await savePlayerData();
    update(); // Notify listeners
  }

  /// Updates the player's gems to a specific value
  Future<void> updateGems(int newValue) async {
    if (newValue < 0) {
      return;
    }

    player.update((val) {
      if (val != null) {
        val.gems = newValue.clamp(0, 999999);
      }
    });

    await savePlayerData();
    update(); // Notify listeners
  }

  Future<void> addScore(int points) async {
    if (points <= 0) return;

    if (kDebugMode) {
      print('PlayerController.addScore called with $points points');
      print('Current score before update: ${player.value.score}');
    }

    player.update((val) {
      if (val != null) {
        val.score += points;
        if (kDebugMode) {
          print('Score after update: ${val.score}');
        }
      }
    });

    await savePlayerData();
    update(); // Notify listeners
  }

  /// Updates the player's level
  Future<void> updateLevel(int newLevel) async {
    player.update((val) {
      if (val != null) {
        val.level = newLevel;
      }
    });
    await savePlayerData();
    update(); // Trigger UI update
  }

  /// Marks a level as completed and unlocks the next level if needed
  Future<void> completeLevel(int levelNumber) async {
    final currentPlayer = player.value;

    // Check if already completed
    if (currentPlayer.completedLevels.contains(levelNumber)) {
      return; // Already completed
    }

    // Create a new player instance with updated completed levels
    final updatedPlayer = currentPlayer.copyWith(
      completedLevels: [...currentPlayer.completedLevels, levelNumber],
    );

    // Unlock next level if this was the current level
    if (levelNumber == currentPlayer.level) {
      updatedPlayer.level = levelNumber + 1;
    }

    // Update the player and save
    player.value = updatedPlayer;
    await savePlayerData();
  }

  void purchaseShip(String shipId) {
    if (player.value.ships[shipId] == null) return;

    final ship = player.value.ships[shipId]!;
    if (player.value.gems >= ship.price && !ship.isUnlocked) {
      player.update((val) {
        val?.gems = (val.gems - ship.price);
        val?.ships[shipId]?.isUnlocked = true;
      });
      savePlayerData();
      Get.snackbar(
        'تم الشراء',
        'تم شراء ${ship.name} بنجاح',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void equipShip(String shipId) {
    if (player.value.ships[shipId] == null ||
        !player.value.ships[shipId]!.isUnlocked) {
      return;
    }

    // Create a new map to ensure the update is detected
    final newShips = Map<String, ShipModel>.from(player.value.ships);

    // Update the ships map directly
    for (var entry in newShips.entries) {
      entry.value.isEquipped = (entry.key == shipId);
    }

    // Update the player state
    player.update((val) {
      if (val != null) {
        val.ships = newShips;
        val.currentShipId = shipId;
      }
    });

    // Force update the player value to trigger UI rebuild
    final currentPlayer = player.value;
    player.value = currentPlayer;

    savePlayerData();

    Get.snackbar(
      'تم التثبيت',
      'تم تثبيت ${player.value.ships[shipId]!.name} بنجاح',
      backgroundColor: Colors.blue,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void upgradeShip() {
    final currentShip = player.value.currentShip;
    final upgradeCost = currentShip.level * 50;

    if (player.value.gems >= upgradeCost) {
      player.update((val) {
        val?.gems = (val.gems - upgradeCost);
        val?.ships[val.currentShipId]?.level++;
        // Improve ship stats with each level
        val?.ships[val.currentShipId]?.health += 10;
        val?.ships[val.currentShipId]?.bulletDamage += 1;
        val?.ships[val.currentShipId]?.speed += 0.05;
        val?.ships[val.currentShipId]?.fireRate += 0.03;
      });
      savePlayerData();

      Get.snackbar(
        'تم الترقية',
        'تم ترقية ${player.value.currentShip.name} إلى المستوى ${player.value.currentShip.level}',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } else {
      Get.snackbar(
        'خطأ',
        'لا تمتلك جواهر كافية للترقية',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void unlockAssistantShips() {
    if (player.value.gems >= 500 && !player.value.hasAssistantShips) {
      player.update((val) {
        val?.gems = (val.gems - 500);
        val?.hasAssistantShips = true;
      });
      savePlayerData();
    }
  }

  Future<void> savePlayerData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('player_data', jsonEncode(player.value.toJson()));

      // Trigger UI update
      update();
    } catch (e) {
      if (kDebugMode) {
        print('Error saving player data: $e');
      }
    }
  }

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _coins.value = prefs.getInt('coins') ?? 1000; // نبدأ بـ 1000 عملة
  }

  Future<void> saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('coins', _coins.value);
  }

  Future<void> addCoins(int amount) async {
    _coins.value += amount;
    await saveData();
  }

  Future<bool> deductCoins(int amount) async {
    if (_coins.value >= amount) {
      _coins.value -= amount;
      await saveData();
      return true;
    }
    return false;
  }

  // إضافة مركبة مساعدة للمركبات النشطة
  void addCompanion(String droneId) {
    if (!player.value.activeCompanions.contains(droneId)) {
      player.update((val) {
        val?.activeCompanions.add(droneId);
      });
      savePlayerData();
    }
  }

  // إزالة مركبة مساعدة من المركبات النشطة
  void removeCompanion(String droneId) {
    player.update((val) {
      val?.activeCompanions.remove(droneId);
    });
    savePlayerData();
  }

  // تحديث قائمة المركبات المساعدة النشطة
  void updateActiveCompanions(List<String> companions) {
    player.update((val) {
      val?.activeCompanions = companions;
    });
    savePlayerData();
  }

  // الحصول على قائمة المركبات المساعدة النشطة
  List<String> getActiveCompanions() {
    return player.value.activeCompanions;
  }

  // تحديث قائمة المركبات المساعدة المفتوحة
  void updateCompanionShips(List<String> unlockedShips) {
    player.update((val) {
      if (val != null) {
        // تحديث قائمة المركبات المفتوحة في بيانات اللاعب
        val.hasAssistantShips = unlockedShips.isNotEmpty;

        // إضافة المركبات المفتوحة الجديدة إلى القائمة النشطة إذا كان هناك مساحة
        for (String shipId in unlockedShips) {
          if (!val.activeCompanions.contains(shipId) &&
              val.activeCompanions.length < 2) {
            val.activeCompanions.add(shipId);
          }
        }
      }
    });
    savePlayerData();
  }

  Future<void> loadMissiles() async {
    final missileManager = Get.find<MissileManager>();
    await missileManager.reloadMissiles();
  }
}
