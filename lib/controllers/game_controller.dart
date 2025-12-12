import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:space_shooter_game/game/space_shooter_game.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart';
import 'package:space_shooter_game/models/game_stats.dart';

class GameController extends GetxController {
  final PlayerController playerController = Get.find<PlayerController>();
  final int? selectedLevel;
  final int originalLevel;
  final bool isReplayingLevel;

  Rx<SpaceShooterGame?> game = Rx<SpaceShooterGame?>(null);
  RxBool isInitialized = false.obs;
  RxBool hasError = false.obs;
  RxString errorMessage = ''.obs;

  // Track if we need to restore the level
  bool _needsLevelRestore = false;

  // إضافة تتبع الإحصائيات
  final GameStats gameStats = GameStats();
  AchievementManager? _achievementManager;

  AchievementManager get achievementManager {
    _achievementManager ??= Get.find<AchievementManager>();
    return _achievementManager!;
  }

  // إضافة مرجع للعبة الحالية
  SpaceShooterGame? _currentGame;

  SpaceShooterGame? get currentGame => _currentGame;

  // method لتعيين اللعبة الحالية
  void setCurrentGame(SpaceShooterGame game) {
    _currentGame = game;
  }

  // method لإزالة مرجع اللعبة عند الانتهاء
  void clearCurrentGame() {
    _currentGame = null;
  }

  // method لتحديث الصواريخ في اللعبة
  void updateGameMissiles() {
    if (_currentGame != null) {
      _currentGame!.updateMissileQuantities();
    }
  }

  GameController({this.selectedLevel})
      : originalLevel = Get.find<PlayerController>().player.value.level,
        isReplayingLevel = selectedLevel != null &&
            selectedLevel < Get.find<PlayerController>().player.value.level {
    // Listen to changes in player level
    ever(playerController.player, (_) {
      if (_needsLevelRestore && isReplayingLevel) {
        _restoreOriginalLevel();
      }
    });
  }

  void _restoreOriginalLevel() {
    _needsLevelRestore = false;
    playerController.player.update((val) {
      if (val != null) {
        val.level = originalLevel;
      }
    });
  }

  @override
  void onReady() {
    super.onReady();
    // Ensure we're not already initializing
    if (!isInitialized.value && !hasError.value) {
      // Use onReady instead of onInit to ensure the widget tree is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        initializeGame();
      });
    }
  }

  // Reset the game state completely
  Future<void> resetGame() async {
    try {
      // Pause and clear the current game if it exists
      if (game.value != null) {
        game.value?.overlays.clear();
        game.value?.removeAll(game.value!.children);
        game.value?.pauseEngine();
        game.value = null;
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Reset initialization state
      isInitialized.value = false;
      hasError.value = false;
      errorMessage.value = '';

      // Force update any listeners
      update();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> initializeGame() async {
    try {
      // Reset state
      isInitialized.value = false;
      hasError.value = false;
      errorMessage.value = '';
      _needsLevelRestore = false;

      // Reinitialize game stats
      gameStats.enemiesKilled = 0;
      gameStats.survivalTime = 0;
      gameStats.currentScore = 0;

      // Start survival timer
      _startSurvivalTimer();

      // Force update any listeners
      update();

      // Small delay to ensure UI updates
      await Future.delayed(const Duration(milliseconds: 100));

      // Update the level without saving
      if (selectedLevel != null) {
        // Temporarily set the level for gameplay
        playerController.player.update((val) {
          if (val != null) {
            val.level = selectedLevel!;
          }
        });
      }

      // Create game instance with proper level initialization
      final currentLevel = selectedLevel ?? playerController.player.value.level;
      final newGame = SpaceShooterGame(initialLevel: currentLevel);

      // Wait a bit to ensure proper initialization
      await Future.delayed(const Duration(milliseconds: 500));

      game.value = newGame;
      setCurrentGame(newGame);
      isInitialized.value = true;
    } catch (e) {
      hasError.value = true;
      errorMessage.value = e.toString();

      // Show error
      Get.snackbar(
        'خطأ',
        'حدث خطأ أثناء تحميل اللعبة: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Timer? _survivalTimer;

  void _startSurvivalTimer() {
    _survivalTimer?.cancel(); // إلغاء المؤقت السابق إن وجد

    _survivalTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (game.value != null && !hasError.value) {
        gameStats.survivalTime++;

        // فحص إنجازات البقاء كل 30 ثانية
        if (gameStats.survivalTime % 30 == 0) {
          try {} catch (e) {
            print('Error checking achievements: $e');
          }
        }
      }
    });
  }

  void onEnemyKilled() {
    gameStats.enemiesKilled++;
    gameStats.consecutiveKills++;

    print('Enemy killed! Total: ${gameStats.enemiesKilled}');
  }

  void onGemCollected(int amount) {
    gameStats.totalGemsCollected += amount;

    print('Gem collected! Total: ${gameStats.totalGemsCollected}');
  }

  void onPlayerHit() {
    // إعادة تعيين القتل المتتالي عند الإصابة
    gameStats.consecutiveKills = 0;
  }

  void handleGameOver(bool victory) {
    if (victory) {
      if (isReplayingLevel) {
        // If replaying a previous level, mark that we need to restore the original level
        // after the current frame
        _needsLevelRestore = true;
      } else {
        // Only update progress if playing current level (not replaying)
        final nextLevel =
            selectedLevel != null ? selectedLevel! + 1 : originalLevel + 1;
        if (nextLevel > originalLevel) {
          playerController.updateLevel(nextLevel);
        }
      }
    }
  }

  @override
  void onClose() {
    try {
      if (isReplayingLevel) {
        _restoreOriginalLevel();
      }
      // Clean up game resources
      if (game.value != null) {
        game.value?.overlays.clear();
        game.value?.removeAll(game.value!.children);
        game.value?.pauseEngine();
        game.value = null;
      }
      clearCurrentGame();
    } finally {
      super.onClose();
    }
  }

  @override
  void dispose() {
    _survivalTimer?.cancel();
    clearCurrentGame();
    super.dispose();
  }
}
