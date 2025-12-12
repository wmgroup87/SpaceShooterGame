import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flame/text.dart';
import 'package:flame/timer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/controllers/game_controller.dart';
import 'package:space_shooter_game/game/components/missiles_ballistic_main.dart';
import 'package:space_shooter_game/game/components/power_up_component.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart';
import 'package:space_shooter_game/managers/audio_manager.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';
import 'package:space_shooter_game/managers/game_manager.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:space_shooter_game/game/overlays/overlay_keys.dart';
import 'package:space_shooter_game/managers/boss_manager.dart';

import 'components/background_component.dart';
import 'components/player_component.dart';
import 'components/enemy_component.dart';
import 'components/score_text_component.dart';
import 'components/gems_text_component.dart';
import 'components/level_text_component.dart';
import 'components/pause_button_component.dart';
import 'components/bullet_component.dart';
import 'components/companion_component.dart';
import 'components/big_boss_component.dart';

class PowerUpMessage extends TextComponent with HasGameRef<SpaceShooterGame> {
  final String message;
  final double _duration = 2.0;
  double _timer = 0.0;

  PowerUpMessage(this.message)
      : super(
          text: message,
          textRenderer: TextPaint(
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontFamily: 'Audiowide',
              shadows: [
                Shadow(
                    offset: Offset(2, 2), color: Colors.black, blurRadius: 4),
              ],
            ),
          ),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    position = gameRef.size / 2;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _timer += dt;
    if (_timer >= _duration) {
      removeFromParent();
    }
  }
}

enum PowerUpType {
  multi, // Multi-shot
  rapid, // Rapid fire
  shield, // Shield
  speed, // Speed burst
  health, // Health boost
}

class SpaceShooterGame extends FlameGame
    with HasKeyboardHandlerComponents, HasCollisionDetection {
  // إضافة مرجع لـ FirebaseUpdateManager
  late final FirebaseUpdateManager _updateManager;
  // بهذا:
  late final AchievementManager _achievementManager;

  late PlayerComponent _player;
  late ScoreTextComponent _scoreText;
  late GemsTextComponent _gemsText;
  late LevelTextComponent _levelText;
  late PauseButtonComponent _pauseButton;
  late MissilesBallisticMain _speedBoostCounter;

  // إضافة قائمة المركبات المساعدة
  final List<CompanionComponent> companions = [];
  final double companionSpacing = 70.0; // المسافة بين المركبات المساعدة

  // متغيرات اللعبة
  int _score = 0;
  int _totalScore = 0; // إجمالي النقاط المحفوظة
  int _totalGems = 0; // إجمالي المجوهرات المحفوظة
  int _level = 1;
  int _pointsToNextLevel = 50; // النقاط المطلوبة للانتقال للمستوى التالي

  bool _gameOver = false;
  double _enemySpawnInterval = 2.0; // إنشاء عدو كل 2 ثانية
  final math.Random _random = math.Random();

  // Boss system
  bool _isBossFight = false;
  BigBossComponent? _currentBoss;

  // Power-up system
  double _powerUpSpawnInterval = 30.0; //  تعريف المتغير بشكل صحيح
  

  // Flame timers
  late Timer _enemyTimer;
  late Timer _powerUpTimer;

  // Tracking sets
  final Set<EnemyComponent> _enemies = {};
  final Set<PowerUpComponent> _powerUps = {};

  // Boss manager
  late final BossManager _bossManager;
  bool _nextLevelAssetsPrefetched = false;

  // إضافة متغير للمستوى الأولي
  final int? initialLevel;

  // Constructor مع المستوى الأولي
  SpaceShooterGame({this.initialLevel});

// متغير لتتبع استخدام المتابعة
  bool hasUsedContinue = false;

  

  @override
  Future<void> onLoad() async {
    _achievementManager = Get.find<AchievementManager>();
    _bossManager = BossManager();
    // Get the player's current ship ID
    final playerController = Get.find<PlayerController>();
    final currentShipId = playerController.player.value.currentShipId;
    final activeCompanions = playerController.player.value.activeCompanions;

    // Load saved level from PlayerController or use initial level
    _level = initialLevel ?? playerController.player.value.level;

    // Load saved total score/gems
    _totalScore = _gameManager.score;
    _totalGems = _gameManager.gems;

    // Reset current game score/gems
    _score = 0;

    if (kDebugMode) {
      print('SpaceShooterGame: Starting game at level: $_level');
      print('SpaceShooterGame: Initial level: $initialLevel');
      print(
          'SpaceShooterGame: Total state - Score: $_totalScore, Gems: $_totalGems');
    }

    // تحميل الصور مسبقاً
    await images.loadAll([
      // صور اللاعب
      'ship1.png',
      'ship2.png',
      'ship3.png',
      'ship4.png',
      'ship5.png',
      'ship6.png',
      'ship7.png',
      'ship8.png',
      // صور الأعداء الأساسية فقط؛ الباقي يُحمَّل حسب المستوى
      'enemy.png',
      // صور البوسات يتم تحميلها كسولاً عند الحاجة
      // صور الرصاصة
      'bullet.png',
      'arc.png',
      'bullet_photon.png',
      'bullet_plasma.png',
      //صور المركبات المساعدة
      'companion_drone1.png',
      'companion_drone2.png',
      'companion_drone3.png',
      'companion_drone4.png',
      'companion_drone5.png',
      'companion_drone6.png',
      // صور الطاقة المساعدة
      'power_up_multi.png', // مضاعفة عدد الرصاصات
      'power_up_rapid.png', // زيادة سرعة إطلاق الرصاصات
      'power_up_shield.png', // زيادة حماية اللاعب بإضافة درع شفاف يحيط بالمركبة
      'power_up_speed.png', // عند الحصول عليها يتم اضافتها ليسار الشاشة ليستفاد منها بقتل كل المركبات الموجودة في الشاشة
      'power_up_health.png', // زيادة حياة اللاعب
      // صور المجوهرات
      'gem.png',

      // صور الصواريخ
      'guided_missile.png',
      'normal_missile.png',
      'missile_arc.png',

      // أي صور أخرى تحتاجها
    ]);

    // إضافة مكون الخلفية
    add(BackgroundComponent());

    // إضافة مكون اللاعب مع السفينة المحددة
    _player = PlayerComponent(shipId: currentShipId);
    add(_player);

    // إضافة المركبات المساعدة النشطة
    _addCompanionShips(activeCompanions);
    final safeAreaTop = 40.0;
    // إضافة نص النقاط
    _scoreText = ScoreTextComponent(position: Vector2(20, safeAreaTop));
    add(_scoreText);
    _scoreText.updateScore(_totalScore);

    // إضافة نص المجوهرات
    _gemsText = GemsTextComponent(position: Vector2(size.x - 20, safeAreaTop));
    add(_gemsText);
    _gemsText.updateGems(_totalGems);

    // إضافة نص المستوى
    _levelText = LevelTextComponent(position: Vector2(size.x - 20, 70));
    add(_levelText);
    _levelText.updateLevel(_level);

    // إضافة زر الإيقاف المؤقت في وسط أعلى الشاشة
    _pauseButton = PauseButtonComponent(
      position: Vector2(size.x / 2, 75),
      size: Vector2(40, 40),
    );
    add(_pauseButton);

    // Add speed boost counter
    _speedBoostCounter = MissilesBallisticMain();
    add(_speedBoostCounter);

    // تحديث كميات الصواريخ عند بدء اللعبة
    Future.delayed(Duration(milliseconds: 500), () {
      _speedBoostCounter.refreshMissileQuantities();
    });

    // فحص إذا كان يجب بدء معركة البوس
    _checkForBossFight();

    // إضافة مرجع للـ Update Manager
    _updateManager = Get.find<FirebaseUpdateManager>();

    // بدء تتبع وقت اللعب لتحديث مهام البقاء على قيد الحياة
    _gameManager.startPlayTimeTracking();

    // تطبيق إعدادات الأحداث الخاصة
    _applyEventSettings();
    _preloadEnemyAssetsForLevel(_level);

    // Initialize timers
    _enemyTimer = Timer(_enemySpawnInterval, onTick: _spawnEnemy, repeat: true)..start();
    _powerUpTimer = Timer(_powerUpSpawnInterval, onTick: _spawnPowerUp, repeat: true)..start();

    await super.onLoad();
  }

  void _applyEventSettings() {
    // تحديث فترة ظهور الأعداء
    final enemySpawnRate = _updateManager.getEnemySpawnRate();
    _enemySpawnInterval = 2.0 / enemySpawnRate;
    _resetEnemyTimer();

    // تحديث فترة ظهور القوى المساعدة
    _powerUpSpawnInterval = _updateManager.getPowerUpSpawnRate();
    _resetPowerUpTimer();

    print('🎮 تطبيق إعدادات اللعبة:');
    print('- معدل ظهور الأعداء: $enemySpawnRate');
    print('- معدل سقوط الجواهر: ${_updateManager.getGemDropRate()}');
    print('- مضاعف النقاط: ${_updateManager.getScoreMultiplier()}');
  }

  // إضافة دالة للفحص إذا كان يجب بدء معركة البوس
  void _checkForBossFight() {
    if (_level % 3 == 0) {
      if (kDebugMode) {
        print('🔥 Boss fight should start at level $_level');
      }
      // تأخير بسيط لضمان تحميل كل شيء
      Future.delayed(const Duration(seconds: 2), () {
        if (!_gameOver && !_isBossFight) {
          _startBossFight();
        }
      });
    }
  }

  MissilesBallisticMain? get missilesBallistic => _speedBoostCounter;

  void updateMissileQuantities() {
    _speedBoostCounter.refreshMissileQuantities();
  }

  void _addCompanionShips(List<String> activeCompanions) {
    // إزالة المركبات المساعدة القديمة
    for (final companion in [...companions]) {
      companion.removeFromParent();
    }
    companions.clear();

    // إضافة المركبات المساعدة الجديدة
    for (int i = 0; i < activeCompanions.length; i++) {
      final droneId = activeCompanions[i];
      final isLeft = i % 2 == 0;
      final offset = (i ~/ 2 + 1) * companionSpacing;

      final companion = CompanionComponent(
        droneId: droneId,
        position: Vector2(
          _player.position.x + (isLeft ? -offset : offset),
          _player.position.y,
        ),
      );

      add(companion);
      companions.add(companion);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_gameOver) return;

    // تحديث مواقع المركبات المساعدة لتتبع المركبة الرئيسية
    for (int i = 0; i < companions.length; i++) {
      final companion = companions[i];
      final isLeft = i % 2 == 0;
      final offset = (i ~/ 2 + 1) * companionSpacing;

      companion.position = Vector2(
        _player.position.x + (isLeft ? -offset : offset),
        _player.position.y,
      );
    }

    if (!_isBossFight) {
      _enemyTimer.update(dt);
    }

    // Check if boss is defeated
    if (_isBossFight && _currentBoss?.isRemoved == true) {
      _endBossFight();
    }

    _powerUpTimer.update(dt);

    

    for (final enemy in _enemies.toList()) {
      if (enemy.position.y > size.y + 100) {
        enemy.removeFromParent();
      }
      if (enemy.isRemoved) {
        _enemies.remove(enemy);
      }
    }
  }

  // تحديث دالة إنشاء الأعداء
  void _spawnEnemy() {
    // معدل الظهور يعتمد على الإعدادات الحالية؛ يتم تحديث المؤقّت عند تغيّر المستوى/الإعدادات

    final enemyType = _getRandomEnemyType();
    final enemy = EnemyComponent(
      position: Vector2(
        _random.nextDouble() * size.x,
        -50,
      ),
      type: enemyType,
    );
    add(enemy);
    _enemies.add(enemy);
  }

  // تحديث دالة إنشاء الطاقة المساعدة
  void _spawnPowerUp() {
    // استخدام معدل ظهور الطاقة من Remote Config
    final spawnRate = _updateManager.getPowerUpSpawnRate();
    _powerUpSpawnInterval = spawnRate;

    final random = math.Random();
    final x = random.nextDouble() * (size.x - 80) + 40;

    final powerUp = PowerUpComponent(
      type: PowerUpType.values[random.nextInt(PowerUpType.values.length)],
      position: Vector2(x, -50),
    );

    add(powerUp);
    _powerUps.add(powerUp);
  }

  // إضافة دالة لتحديث مهام قتل الأعداء
  void onEnemyDestroyed() {
    // تحديث مدير الإنجازات الحالي
    _achievementManager.onEnemyKilled();

    // تحديث متحكم اللعبة (الذي يستخدم مدير الإنجازات الموحد)
    if (Get.isRegistered<GameController>()) {
      try {
        Get.find<GameController>().onEnemyKilled();
      } catch (e) {
        print('Error calling GameController.onEnemyKilled: $e');
      }
    }
  }

  void onBossKilled() {
    // تحديث مدير الإنجازات الحالي لمقتل الزعيم
    _achievementManager.onBossKilled();

    // يمكن إضافة استدعاءات أخرى هنا إذا لزم الأمر، على سبيل المثال لـ GameController
  }

  EnemyType _getRandomEnemyType() {
    // تحديد احتمالية ظهور كل نوع من الأعداء بناءً على المستوى
    final Map<EnemyType, double> probabilities = {
      EnemyType.basic: 1.0,
      EnemyType.bomber: 0.0,
      EnemyType.shooter: 0.0,
      EnemyType.elite: 0.0,
      EnemyType.commander: 0.0,
      EnemyType.healer: 0.0,
      EnemyType.shielder: 0.0,
      EnemyType.splitter: 0.0,
      EnemyType.teleporter: 0.0,
      EnemyType.fast: 0.0, // إضافة النوع الجديد
      EnemyType.tank: 0.0, // إضافة النوع الجديد
      EnemyType.smartBomber: 0.0, // إضافة النوع الجديد
    };

    // تحديث الاحتمالات بناءً على المستوى
    if (_level >= 2) {
      probabilities[EnemyType.bomber] = 0.3;
      probabilities[EnemyType.shooter] = 0.2;
      probabilities[EnemyType.basic] = 0.5;
    }
    if (_level >= 3) {
      probabilities[EnemyType.elite] = 0.15;
      probabilities[EnemyType.shielder] = 0.15;
      probabilities[EnemyType.basic] = 0.2;
      probabilities[EnemyType.fast] = 0.1; // إضافة العدو السريع في المستوى 3
    }
    if (_level >= 4) {
      probabilities[EnemyType.commander] = 0.1;
      probabilities[EnemyType.healer] = 0.15;
      probabilities[EnemyType.basic] = 0.1;
      probabilities[EnemyType.fast] = 0.15; // زيادة احتمالية العدو السريع
      probabilities[EnemyType.tank] = 0.1; // إضافة العدو الدبابة في المستوى 4
    }
    if (_level >= 5) {
      probabilities[EnemyType.splitter] = 0.15;
      probabilities[EnemyType.teleporter] = 0.15;
      probabilities[EnemyType.basic] = 0.05;
      probabilities[EnemyType.fast] = 0.1;
      probabilities[EnemyType.tank] = 0.15;
      probabilities[EnemyType.smartBomber] =
          0.1; // إضافة قاذف القنابل الذكي في المستوى 5
    }
    if (_level >= 6) {
      // تعديل الاحتمالات للمستويات المتقدمة
      probabilities[EnemyType.basic] = 0.05;
      probabilities[EnemyType.bomber] = 0.1;
      probabilities[EnemyType.shooter] = 0.1;
      probabilities[EnemyType.elite] = 0.1;
      probabilities[EnemyType.commander] = 0.1;
      probabilities[EnemyType.healer] = 0.1;
      probabilities[EnemyType.shielder] = 0.1;
      probabilities[EnemyType.splitter] = 0.1;
      probabilities[EnemyType.teleporter] = 0.05;
      probabilities[EnemyType.fast] = 0.1;
      probabilities[EnemyType.tank] = 0.1;
      probabilities[EnemyType.smartBomber] = 0.1;
    }

    // اختيار نوع العدو بناءً على الاحتمالات
    final random = _random.nextDouble();
    double cumulativeProbability = 0.0;

    for (final entry in probabilities.entries) {
      cumulativeProbability += entry.value;
      if (random <= cumulativeProbability) {
        return entry.key;
      }
    }

    return EnemyType.basic; // نوع افتراضي في حالة حدوث خطأ
  }

  // Get GameManager instance
  final GameManager _gameManager = Get.find<GameManager>();

  // تحديث دالة إضافة النقاط
  void addScore(int points) {
    if (points <= 0) return;

    // تطبيق مضاعف النقاط من Remote Config
    final multiplier = _updateManager.getScoreMultiplier();
    final finalPoints = (points * multiplier).round();

    _score += finalPoints;
    _gameManager.addScore(finalPoints);
    _scoreText.updateScore(_gameManager.score);

    // تحديث مهام النقاط
    _achievementManager.onScoreEarned(finalPoints);

    // تحديث معدل سقوط الجواهر من Remote Config
    final gemDropRate = _updateManager.getGemDropRate();
    if (_random.nextDouble() < gemDropRate) {
      _gameManager.addGems(1);
      _gemsText.updateGems(_gameManager.gems);
      _achievementManager.onGemCollected(1);
    }

    // Prefetch next-level assets when close to level up
    _prefetchNextLevelAssetsIfNeeded();

    // التحقق من الانتقال للمستوى التالي
    if (_score >= _pointsToNextLevel) {
      _advanceToNextLevel();
    }
  }

  // الانتقال للمستوى التالي
  void _advanceToNextLevel() {
    // Increment level
    _level++;
    _levelText.updateLevel(_level);

    // Reiniciar la puntuación de la sesión actual para el próximo مستوى
    _score = 0;

    // Update difficulty
    _enemySpawnInterval = math.max(0.5, 2.0 - (_level * 0.1));
    _pointsToNextLevel = (_pointsToNextLevel * 1.5).round();

    _preloadEnemyAssetsForLevel(_level);
    _nextLevelAssetsPrefetched = false;

    // Check if it's time for a boss fight (every 3 levels)
    if (_level % 3 == 0) {
      _startBossFight();
    }

    // Save the updated game state
    _saveGameState();
  }

  void _preloadEnemyAssetsForLevel(int level) async {
    final toLoad = <String>{};
    if (level >= 2) {
      toLoad.addAll(['enemy_bomber.png', 'enemy_shooter.png']);
    }
    if (level >= 3) {
      toLoad.addAll(['enemy_elite.png', 'enemy_shielder.png', 'enemy_fast.png']);
    }
    if (level >= 4) {
      toLoad.addAll(['enemy_commander.png', 'enemy_healer.png', 'enemy_tank.png']);
    }
    if (level >= 5) {
      toLoad.addAll(['enemy_splitter.png', 'enemy_teleporter.png', 'enemy_smartbomber.png']);
    }
    if (toLoad.isNotEmpty) {
      await images.loadAll(toLoad.toList());
    }
  }

  void _prefetchNextLevelAssetsIfNeeded() {
    if (_nextLevelAssetsPrefetched) return;
    if (_pointsToNextLevel <= 0) return;
    final progress = _score / _pointsToNextLevel;
    if (progress >= 0.8) {
      _preloadEnemyAssetsForLevel(_level + 1);
      _nextLevelAssetsPrefetched = true;
    }
  }

  void _startBossFight() {
    if (kDebugMode) {
      print('🔥 Starting boss fight at level $_level');
    }

    _isBossFight = true;
    stopEnemySpawning();
    for (final enemy in _enemies.toList()) {
      enemy.removeFromParent();
      _enemies.remove(enemy);
    }

    // إنشاء البوس مع إمكانية البوس الجديد
    if (_updateManager.isNewBossAvailable && _level >= 9) {
      // بوس جديد متاح للمستويات العالية
// أو أي بوس جديد
    } else {
      // البوس العادي حسب المستوى
    }

    _bossManager.preloadAssets(images).then((_) {
      _currentBoss = _bossManager.createBoss();
      add(_currentBoss!);
      final messages = _bossManager.buildBossMessages(_currentBoss!, _updateManager, _level);
      for (final m in messages) {
        add(m);
      }
    });
  }

  void _endBossFight() {
    if (kDebugMode) {
      print('🏆 Boss fight ended');
    }

    _isBossFight = false;
    _currentBoss = null;
    startEnemySpawning();
  }

  // الحصول على موقع اللاعب
  Vector2? getPlayerPosition() {
    if (_player.isRemoved) return null;
    return _player.position.clone();
  }

  // عند موت اللاعب
  void playerDied() {
    if (_gameOver) return; // تجنب استدعاء متكرر
    _gameOverHandler();
    _saveGameState();
  }

  // إيقاف اللعبة مؤقتًا
  void pauseGame() {
    if (!_gameOver) {
      print('🎮 Pausing game...');
      pauseEngine();
      overlays.add(OverlayKeys.pauseMenu);
      Get.find<AudioManager>().stopGameMusic();
    }
  }

  // استئناف اللعبة
  void resumeGame() {
    if (!_gameOver) {
      print('🎮 Resuming game...');
      overlays.remove(OverlayKeys.pauseMenu);
      resumeEngine();

      // إعادة تشغيل الموسيقى
      if (Get.find<AudioManager>().musicEnabled) {
        Get.find<AudioManager>().playGameMusic();
      }

      // التأكد من أن اللاعب يطلق النار
      Future.delayed(const Duration(milliseconds: 200), () {
        if (!_player.isRemoved) {
          _player.startShooting();
          print('✅ Player shooting restarted after resume');
        }
      });
    }
  }

  // العودة إلى الصفحة الرئيسية
  Future<void> goToMainMenu() async {
    try {
      // حفظ حالة اللعبة أولاً
      await _saveGameState();

      // إيقاف الصوت
      final audioManager = Get.find<AudioManager>();
      audioManager.stopAllSounds();

      // تنظيف موارد اللعبة
      _cleanupGameResources();

      // إيقاف محرك اللعبة
      pauseEngine();

      // إزالة جميع الشاشات المتداخلة
      overlays.clear();

      // العودة للقائمة الرئيسية في الـ frame التالي
      await Future.microtask(() {
        Get.offAllNamed('/');
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error returning to main menu: $e');
      }
    }
  }

  // تنظيف موارد اللعبة
  void _cleanupGameResources() {
    try {
      // إيقاف جميع المؤقتات
      _enemyTimer.stop();
      _powerUpTimer.stop();
      

      // إزالة جميع المكونات
      for (final enemy in _enemies.toList()) {
        enemy.removeFromParent();
        _enemies.remove(enemy);
      }

      children.whereType<BulletComponent>().forEach((bullet) {
        bullet.removeFromParent();
      });

      for (final p in _powerUps.toList()) {
        p.removeFromParent();
        _powerUps.remove(p);
      }

      // إزالة المركبات المساعدة
      for (final companion in [...companions]) {
        companion.removeFromParent();
      }
      companions.clear();

      // إزالة البوس إذا كان موجوداً
      if (_currentBoss != null) {
        _currentBoss?.removeFromParent();
        _currentBoss = null;
      }

      // إعادة تعيين حالة اللعبة
      _gameOver = false;
      _isBossFight = false;
      

      if (kDebugMode) {
        print('Game resources cleaned up successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error cleaning up game resources: $e');
      }
    }
  }

  // حفظ حالة اللعبة
  Future<void> _saveGameState() async {
    try {
      // تحديث المستوى في PlayerController
      final playerController = Get.find<PlayerController>();
      await playerController.updateLevel(_level);

      if (kDebugMode) {
        print('SpaceShooterGame: Saved game state');
        print('SpaceShooterGame: Level: $_level');
        print('SpaceShooterGame: Score: ${_gameManager.score}');
        print('SpaceShooterGame: Gems: ${_gameManager.gems}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('SpaceShooterGame: Error saving game state: $e');
      }
    }
  }

  // إعادة تشغيل اللعبة
  Future<void> restart() async {
    if (kDebugMode) {
      print('🔄 Restarting game...');
    }

    // إيقاف المحرك
    pauseEngine();

    // حفظ المستوى الحالي قبل إعادة التعيين
    final currentLevel = _level;

    // إعادة تعيين المتغيرات
    _gameOver = false;
    hasUsedContinue = false;
    _score = 0;
    _isBossFight = false;
    _currentBoss = null;
    
    _powerUpTimer.stop();

    // إزالة جميع المكونات
    removeAll(children);

    // إعادة تحميل اللعبة مع نفس المستوى
    await onLoad();

    // فحص إذا كان يجب بدء معركة البوس
    if (currentLevel % 3 == 0) {
      Future.delayed(const Duration(seconds: 1), () {
        if (!_gameOver && !_isBossFight) {
          _startBossFight();
        }
      });
    }

    // إعادة تشغيل المحرك
    resumeEngine();

    if (kDebugMode) {
      print('✅ Game restarted successfully at level $currentLevel');
    }
  }

  // دالة مساعدة لإعادة تهيئة اللعبة

  @override
  KeyEventResult onKeyEvent(
      KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    // التحقق مما إذا كانت اللعبة متوقفة أو انتهت
    if (_gameOver) return KeyEventResult.handled;

    // إيقاف اللعبة مؤقتًا عند الضغط على مفتاح Escape أو P
    if (keysPressed.contains(LogicalKeyboardKey.escape) ||
        keysPressed.contains(LogicalKeyboardKey.keyP)) {
      if (paused) {
        resumeGame();
      } else {
        pauseGame();
      }
      return KeyEventResult.handled;
    }

    final result = super.onKeyEvent(event, keysPressed);
    if (result == KeyEventResult.handled) return KeyEventResult.handled;

    return KeyEventResult.ignored;
  }

  // متغير لتتبع موقع اللمس

  // احذف كل دوال onDrag واستخدم فقط onTapDown
  bool onTapDown(TapDownEvent event) {
    if (paused || _gameOver) return false;

    final newX = event.localPosition.x
        .clamp(_player.size.x / 2, size.x - _player.size.x / 2);
    final newY = event.localPosition.y
        .clamp(_player.size.y / 2, size.y - _player.size.y / 2);

    _player.position = Vector2(newX, newY);

    print('تم تحريك اللاعب إلى: ${_player.position}');
    return true;
  }

  // إضافة دعم للحركة المستمرة
  bool onTapUp(TapUpEvent event) {
    return true;
  }

  bool onTapCancel(TapCancelEvent event) {
    return true;
  }

  // استبدل الدوال الموجودة بهذه النسخة المصححة:

  // الدالة المحدثة للحصول على بيانات اللعبة
  Map<String, dynamic> getGameData() {
    return {
      'level': _level, // استخدام _level بدلاً من currentLevel
      'score': _totalScore,
      'gems': _totalGems,
    };
  }

  void continueAfterGameOver() {
    print('🎮 Starting continue after game over...');

    // إعادة تعيين حالة اللعبة
    hasUsedContinue = true;
    _gameOver = false;

    // إزالة جميع المكونات الحالية أولاً
    _cleanupGameComponents();

    // إعادة إنشاء اللاعب بشكل كامل
    _recreatePlayer();

    // إعادة تشغيل توليد الأعداء بعد تأخير
    stopEnemySpawning();
    Future.delayed(const Duration(seconds: 3), () {
      if (!_gameOver) {
        startEnemySpawning();
      }
    });

    // فحص إذا كان يجب إعادة بدء معركة البوس
    if (_level % 3 == 0) {
      print('🔥 Restarting boss fight after continue at level $_level');
      Future.delayed(const Duration(seconds: 3), () {
        if (!_gameOver && !_isBossFight) {
          _startBossFight();
        }
      });
    }

    // إعادة تشغيل الموسيقى
    Get.find<AudioManager>().playGameMusic();

    print('✅ Continue game completed');
  }

  void _cleanupGameComponents() {
    print('🧹 Cleaning up game components...');

    // إزالة جميع الأعداء
    final enemies = children.whereType<EnemyComponent>().toList();
    for (final enemy in enemies) {
      enemy.removeFromParent();
    }
    print('Removed ${enemies.length} enemies');

    // إزالة جميع الرصاصات
    final bullets = children.whereType<BulletComponent>().toList();
    for (final bullet in bullets) {
      bullet.removeFromParent();
    }
    print('Removed ${bullets.length} bullets');

    // إزالة جميع القوى
    final powerUps = children.whereType<PowerUpComponent>().toList();
    for (final powerUp in powerUps) {
      powerUp.removeFromParent();
    }
    print('Removed ${powerUps.length} power ups');

    // إزالة المركبات المساعدة
    for (final companion in [...companions]) {
      companion.removeFromParent();
    }
    companions.clear();
    print('Removed companions');

    // إزالة الزعيم إذا كان موجوداً وإعادة تعيين حالة معركة البوس
    if (_currentBoss != null) {
      _currentBoss?.removeFromParent();
      _currentBoss = null;
    }
    _isBossFight = false;
    print('Removed boss and reset boss fight state');
  }

  void _recreatePlayer() {
    print('👨‍🚀 Recreating player...');

    // إزالة اللاعب الحالي إذا كان موجوداً
    _player.removeFromParent();

    // إنشاء لاعب جديد تماماً
    _player = PlayerComponent(
      shipId: Get.find<PlayerController>().player.value.currentShipId,
    );

    // إضافة اللاعب إلى اللعبة
    add(_player);

    // إعادة إنشاء المركبات المساعدة
    Future.delayed(const Duration(milliseconds: 200), () {
      _recreateCompanions();

      // إضافة الحماية المؤقتة
      Future.delayed(const Duration(milliseconds: 100), () {
        if (!_player.isRemoved) {
          _player.addTemporaryShield(5.0); // حماية أطول
          print('✨ Added temporary shield to player');
        }
      });
    });

    print('✅ Player recreated successfully');
  }

  void _recreateCompanions() {
    print('🤖 Recreating companions...');

    final activeCompanions =
        Get.find<PlayerController>().player.value.activeCompanions;

    for (int i = 0; i < activeCompanions.length; i++) {
      final droneId = activeCompanions[i];
      final isLeft = i % 2 == 0;
      final offset = (i ~/ 2 + 1) * companionSpacing;

      final companion = CompanionComponent(
        droneId: droneId,
        position: Vector2(
          size.x / 2 + (isLeft ? -offset : offset),
          size.y * 0.8,
        ),
      );

      add(companion);
      companions.add(companion);
    }

    print('✅ Created ${companions.length} companions');
  }

  // تحديث دالة إنهاء اللعبة لتتضمن hasUsedContinue
  void _gameOverHandler() {
    if (!_gameOver) {
      _gameOver = true;

      if (kDebugMode) {
        print('💀 Game Over at level $_level');
      }

      // Stop all game activities
      _enemyTimer.stop();
      _powerUpTimer.stop();
      

      // إيقاف تتبع وقت اللعب
      _gameManager.stopPlayTimeTracking();

      for (final enemy in _enemies.toList()) {
        enemy.removeFromParent();
        _enemies.remove(enemy);
      }

      // Remove all bullets
      children.whereType<BulletComponent>().forEach((bullet) {
        bullet.removeFromParent();
      });

      for (final p in _powerUps.toList()) {
        p.removeFromParent();
        _powerUps.remove(p);
      }

      // Remove companions
      for (final companion in [...companions]) {
        companion.removeFromParent();
      }
      companions.clear();

      // Remove boss if present but don't reset boss fight state yet
      // This is important for continue functionality
      if (_currentBoss != null) {
        _currentBoss?.removeFromParent();
        _currentBoss = null;
      }

      // Play game over sound
      Get.find<AudioManager>().playGameOver();

      // Stop game music
      Get.find<AudioManager>().stopGameMusic();

      // Save game state
      _saveGameState();

      // Show game over overlay
      overlays.add(OverlayKeys.gameOver);
      pauseEngine();
    }
  }

  // إضافة تأثيرات الكريسماس

  // تنظيف المؤقتات عند إزالة اللعبة
  @override
  void onRemove() {
    // حفظ حالة اللعبة عند إزالة المكون
    _saveGameState();
    super.onRemove();
  }

  void stopEnemySpawning() {
    _enemyTimer.stop();
  }

  void startEnemySpawning() {
    _enemyTimer.start();
  }

  void _resetEnemyTimer() {
    _enemyTimer = Timer(_enemySpawnInterval, onTick: _spawnEnemy, repeat: true)..start();
  }

  void _resetPowerUpTimer() {
    _powerUpTimer = Timer(_powerUpSpawnInterval, onTick: _spawnPowerUp, repeat: true)..start();
  }
}
