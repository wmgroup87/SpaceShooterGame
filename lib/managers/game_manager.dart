import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart'
    as achievement_manager;
import '../models/player_data.dart';
import '../controllers/player_controller.dart';

class GameManager extends GetxController {
  static GameManager get to => Get.find();

  final PlayerData _playerData = PlayerData();

  // Reactive values
  final RxInt _score = 0.obs;
  final RxInt _gems = 0.obs;
  final RxInt _remainingAds = 3.obs;
  int _enemiesDestroyed = 0;

  // Getters
  int get score => _score.value;
  int get gems => _gems.value;
  int get remainingAds => _remainingAds.value;
  int get maxDailyAds => _playerData.maxDailyAds;
  RxInt get scoreRx => _score;
  RxInt get gemsRx => _gems;
  RxInt get remainingAdsRx => _remainingAds;
  PlayerData get playerData => _playerData;
  final achievement_manager.AchievementManager _achievementManager =
      Get.put(achievement_manager.AchievementManager());

  // متغيرات تتبع الوقت
  DateTime? _gameStartTime;
  Timer? _playTimeTimer;
  int _playTimeSeconds = 0; // إضافة متغير لتتبع الوقت بالثواني

  @override
  void onInit() {
    super.onInit();
    if (kDebugMode) {
      print('GameManager: Initializing...');
    }
    _loadSavedData();
  }

  // Reset daily ads if it's a new day
  Future<void> _checkAndResetDailyAds() async {
    final prefs = await SharedPreferences.getInstance();
    final lastResetDate = prefs.getString('last_ad_reset_date') ?? '';
    final today = DateTime.now().toIso8601String().split('T')[0];

    if (lastResetDate != today) {
      if (kDebugMode) {
        print('GameManager: Resetting daily ads counter');
      }
      await _playerData.resetDailyAds();
      await prefs.setString('last_ad_reset_date', today);
    }
  }

  Future<void> _loadSavedData() async {
    try {
      // Check and reset daily ads if needed
      await _checkAndResetDailyAds();

      // Load from PlayerController
      if (Get.isRegistered<PlayerController>()) {
        final playerController = Get.find<PlayerController>();
        await playerController.loadPlayerData();
        _score.value = playerController.player.value.score;
        _gems.value = playerController.player.value.gems;
        _remainingAds.value = _playerData.remainingAds;

        if (kDebugMode) {
          print('GameManager: Loaded from PlayerController');
          print('GameManager: Score: ${_score.value}');
          print('GameManager: Gems: ${_gems.value}');
        }
      } else {
        // Fallback to PlayerData
        await _playerData.load();
        _score.value = _playerData.score;
        _gems.value = _playerData.gems;
        _remainingAds.value = _playerData.remainingAds;

        if (kDebugMode) {
          print('GameManager: Loaded from PlayerData');
          print('GameManager: Score: ${_score.value}');
          print('GameManager: Gems: ${_gems.value}');
        }
      }
      update();
    } catch (e) {
      if (kDebugMode) {
        print('GameManager: Error loading saved data: $e');
      }
    }
  }

  // Add score (current game)
  void addScore(int points) {
    if (points <= 0) return;

    if (kDebugMode) {
      print('GameManager: Adding $points points');
      print('GameManager: Current score before update: ${_score.value}');
    }

    // Update score in PlayerController
    if (Get.isRegistered<PlayerController>()) {
      final playerController = Get.find<PlayerController>();
      playerController.addScore(points).then((_) {
        // Update local state from PlayerController
        _score.value = playerController.player.value.score;

        if (kDebugMode) {
          print('GameManager: Score after update: ${_score.value}');
        }

        // Update score-related achievements
        _achievementManager.onScoreEarned(points);

        // Save game state
        saveGame();
        update();
      });
    }
  }

  // Add gems (current game)
  void addGems(int amount) {
    if (amount <= 0) return;

    if (kDebugMode) {
      print('GameManager: Adding $amount gems');
      print('GameManager: Current gems before update: ${_gems.value}');
    }

    // Update gems in PlayerController
    if (Get.isRegistered<PlayerController>()) {
      final playerController = Get.find<PlayerController>();
      playerController.addGems(amount).then((_) {
        // Update local state from PlayerController
        _gems.value = playerController.player.value.gems;

        if (kDebugMode) {
          print('GameManager: Gems after update: ${_gems.value}');
        }

        // Update gem-related achievements
        _achievementManager.onGemCollected(amount);

        // Save game state
        saveGame();
        update();
      });
    }
  }

  // Called when an enemy is destroyed
  void enemyDestroyed() {
    _enemiesDestroyed++;

    if (kDebugMode) {
      print('Enemy destroyed! Total: $_enemiesDestroyed');
    }

    // Update all achievements that track enemy kills
    _achievementManager.onEnemyKilled();

    // Save game after updating achievements
    saveGame();
  }

  // Helper method to update achievements based on action type

  // Set gems to a specific value
  Future<void> setGems(int value) async {
    if (value < 0) {
      if (kDebugMode) {
        print('GameManager: Cannot set gems to negative value: $value');
      }
      return;
    }

    if (kDebugMode) {
      print('GameManager: Setting gems to $value (was: ${_gems.value})');
    }

    // Update local state
    _gems.value = value;

    // Update PlayerController if available
    if (Get.isRegistered<PlayerController>()) {
      final playerController = Get.find<PlayerController>();
      await playerController.updateGems(value);
      if (kDebugMode) {
        print('GameManager: Updated PlayerController gems to: $value');
      }
    } else {
      // If no PlayerController, update PlayerData directly
      await _playerData.setGems(value);
      if (kDebugMode) {
        print('GameManager: Updated PlayerData gems to: $value');
      }
    }

    // Save the updated state
    await saveGame();
  }

  // Reset current game (without saving)
  void resetCurrentGame() {
    if (kDebugMode) {
      print('GameManager: Resetting current game');
      print('GameManager: Loading saved data before reset...');
    }

    // Reload saved data instead of resetting to zero
    _loadSavedData();
  }

  // Decrement remaining ads
  Future<void> decrementRemainingAds() async {
    if (_remainingAds.value > 0) {
      _remainingAds.value--;
      await _playerData.decrementRemainingAds();

      if (Get.isRegistered<PlayerController>()) {
        final playerController = Get.find<PlayerController>();
        await playerController.savePlayerData();
      } else {
        await _playerData.save();
      }

      if (kDebugMode) {
        print(
            'GameManager: Decremented remaining ads to ${_remainingAds.value}');
      }
    }
  }

  // Save game state
  Future<void> saveGame() async {
    if (kDebugMode) {
      print('GameManager: Saving game state');
      print('GameManager: Current score: ${_score.value}');
      print('GameManager: Current gems: ${_gems.value}');
    }

    try {
      // Update PlayerController
      if (Get.isRegistered<PlayerController>()) {
        final playerController = Get.find<PlayerController>();
        await playerController.savePlayerData();
      }

      // Save to PlayerData as backup
      await _playerData.save();

      if (kDebugMode) {
        print('GameManager: Game state saved successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('GameManager: Error saving game state: $e');
      }
    }
  }

  // Refresh data from storage
  Future<void> refreshData() async {
    if (kDebugMode) {
      print('GameManager: Refreshing data from storage');
    }

    try {
      // First try to get data from PlayerController
      if (Get.isRegistered<PlayerController>()) {
        final playerController = Get.find<PlayerController>();
        await playerController.loadPlayerData();
        _score.value = playerController.player.value.score;
        _gems.value = playerController.player.value.gems;
      } else {
        // Fallback to PlayerData
        await _playerData.load();
        _score.value = _playerData.score;
        _gems.value = _playerData.gems;
      }

      if (kDebugMode) {
        print(
            'GameManager: Data refreshed - Score: ${_score.value}, Gems: ${_gems.value}');
      }
      update();
    } catch (e) {
      if (kDebugMode) {
        print('GameManager: Error refreshing data: $e');
      }
    }
  }

  // Clear all saved data
  Future<void> resetAllData() async {
    await _playerData.reset();
    _score.value = 0;
    _gems.value = 0;
    _remainingAds.value = _playerData.maxDailyAds;
    update();
  }

  // Start tracking play time
  void startPlayTimeTracking() {
    _gameStartTime = DateTime.now();
    _playTimeSeconds = 0;

    // Cancel any existing timer
    _playTimeTimer?.cancel();

    // Start a new timer to track play time every second
    _playTimeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // Increment play time counter
      _playTimeSeconds++;

      // Update play time achievement every second
      _achievementManager.onPlayTimeIncreased(1);

      if (kDebugMode && _playTimeSeconds % 10 == 0) {
        print('Play time: $_playTimeSeconds seconds');
      }

      // Autosave every 30 seconds
      if (_playTimeSeconds % 30 == 0) {
        saveGame();
      }
    });

    if (kDebugMode) {
      print('GameManager: Started play time tracking at: $_gameStartTime');
    }
  }

  // Stop tracking play time
  void stopPlayTimeTracking() {
    _playTimeTimer?.cancel();
    _playTimeTimer = null;
    _gameStartTime = null;

    if (kDebugMode) {
      print(
          'GameManager: Stopped play time tracking. Total seconds: $_playTimeSeconds');
    }
  }

  // Add this method to your GameManager class
  void deductGems(int amount) {
    if (_gems.value >= amount) {
      _gems.value -= amount;

      saveGame(); // Save the updated gems count
      update(); // Notify listeners about the change
    } else {
      throw Exception('Insufficient gems');
    }
  }

  // أضف هذه الدالة في GameManager
  void updateGameConfig(Map<String, dynamic> config) {
    try {
      // تحديث الإعدادات حسب الحاجة
      print('🎮 تحديث إعدادات اللعبة في GameManager: $config');

      // مثال: تحديث معدل سقوط الجواهر
      if (config.containsKey('gem_drop_rate')) {
        // تحديث المعدل في اللعبة
      }

      // مثال: تحديث مضاعف النقاط
      if (config.containsKey('score_multiplier')) {
        // تحديث المضاعف
      }
    } catch (e) {
      print('❌ خطأ في تحديث إعدادات اللعبة: $e');
    }
  }

  // إضافة دالة إنفاق الجواهر
  Future<bool> spendGems(int amount) async {
    if (_gems.value < amount) {
      return false; // لا توجد جواهر كافية
    }

    _gems.value -= amount;
    await saveGame();
    return true;
  }
}
