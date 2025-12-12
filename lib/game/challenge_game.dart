import 'dart:math' as math;
import 'dart:convert' show jsonDecode;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/game/components/missiles_ballistic.dart';
import 'package:space_shooter_game/managers/missile_manager.dart';
import 'package:space_shooter_game/models/daily_challenge.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:space_shooter_game/managers/audio_manager.dart';
import 'package:space_shooter_game/game/base_space_game.dart';
import 'package:space_shooter_game/game/components/player_component.dart';
import 'package:space_shooter_game/game/components/challenge_boss_component.dart';
import 'package:space_shooter_game/game/components/enemy_component.dart';
import 'package:space_shooter_game/game/components/score_text_component.dart';
import 'package:space_shooter_game/game/components/gems_text_component.dart';
import 'package:space_shooter_game/game/components/pause_button_component.dart';
import 'package:space_shooter_game/game/components/timer_text_component.dart';
import 'package:space_shooter_game/game/components/challenge_background_component.dart';
import 'package:space_shooter_game/game/components/companion_component.dart';

class ChallengeGame extends BaseSpaceGame {
  final DailyChallenge challenge;
  late PlayerComponent _player;
  late ChallengeBossComponent _boss;
  late ScoreTextComponent _scoreText;
  late GemsTextComponent _gemsText;
  late PauseButtonComponent _pauseButton;
  late Timer _challengeTimer;
  bool _gameOver = false;
  bool _victory = false;
  final PlayerController _playerController = Get.find<PlayerController>();
  final _random = math.Random();

  // Enemy spawning variables
  final Map<String, double> _enemySpawnTimers = {};
  final Map<String, double> _spawnRates = {};
  double _gameTime = 0.0;

  // Companion ships
  final List<CompanionComponent> companions = [];
  final double companionSpacing = 70.0;

  // Sprite caching
  static final Map<String, Sprite> _spriteCache = {};

  // Component pools
  static final List<EnemyComponent> _enemyPool = [];

  late TimerTextComponent _timerText;
  late Map<String, dynamic> _currentBossData;

  // إضافة متغير للصواريخ

  // Getters for background component
  Map<String, dynamic> get currentBossTheme =>
      _currentBossData['theme'] as Map<String, dynamic>;
  String get currentBossId => _currentBossData['id'] as String;

  ChallengeGame({required this.challenge}) {
    _loadBossData();
  }

  @override
  void addScore(int points) {
    // Not needed for challenge game
  }

  @override
  Vector2? getPlayerPosition() {
    if (_player.isRemoved) return null;
    return _player.position.clone();
  }

  @override
  void playerDied() {
    if (_gameOver) return;
    _gameOver = true;
    pauseEngine();
    overlays.add('gameOver');
  }

  Future<void> _loadBossData() async {
    try {
      // Load boss data from JSON
      final bossesJson =
          await rootBundle.loadString('assets/data/challenge_bosses.json');
      debugPrint('Loaded boss data JSON: $bossesJson');

      final bossesData = jsonDecode(bossesJson) as Map<String, dynamic>;
      final bosses = bossesData['bosses'] as List<dynamic>;

      // Map boss type to boss ID
      final bossType = challenge.boss['type'] as int;
      debugPrint('Challenge boss type: $bossType');

      String bossId;
      switch (bossType) {
        case 1:
          bossId = 'fire_lord';
          break;
        case 2:
          bossId = 'ice_king';
          break;
        case 3:
          bossId = 'thunder_lord';
          break;
        default:
          bossId = 'fire_lord';
      }

      debugPrint('Selected boss ID: $bossId');

      // Get boss data based on ID
      _currentBossData = bosses.firstWhere(
        (boss) => boss['id'] == bossId,
        orElse: () => bosses[0],
      ) as Map<String, dynamic>;

      debugPrint('Current boss data: $_currentBossData');

      // Initialize spawn timers and rates for each enemy type in the theme
      final enemies = _currentBossData['theme']['enemies'] as List<dynamic>;
      debugPrint('Found ${enemies.length} enemy types');

      for (final enemy in enemies) {
        final type = enemy['type'] as String;
        _enemySpawnTimers[type] = 0.0;
        _spawnRates[type] = enemy['spawnRate'] as double;
        debugPrint(
            'Initialized enemy type: $type with spawn rate: ${_spawnRates[type]}');
      }
    } catch (e, stackTrace) {
      debugPrint('Error loading boss data: $e');
      debugPrint('Stack trace: $stackTrace');
      // Use default boss data as fallback
      _currentBossData = {
        'id': 'default_boss',
        'sprite': 'boss_fire.png',
        'health': 2000,
        'moveSpeed': 100,
        'attackSpeed': 1.0,
        'missileSpeed': 2.0,
        'specialAttackSpeed': 4.0,
        'bulletSprite': 'bullet_fire.png',
        'missileSprite': 'missile_fire.png',
        'bulletDamage': 25,
        'missileDamage': 40,
        'attackPattern': 'circle',
        'theme': {
          'backgroundColor': '#000000',
          'starCount': 100,
          'starColor': '#FFFFFF',
          'enemies': [
            {
              "type": "bomber",
              "sprite": "enemy_bomber.png",
              "spawnRate": 1.0,
              "probability": 0.7,
              "properties": {"health": 3, "damage": 20, "speed": 180},
              "spawnIncrease": {"rate": 0.2, "interval": 30}
            }
          ]
        }
      };
    }
  }

  void spawnEnemy(String type) {
    try {
      final enemyConfig =
          (_currentBossData['theme']['enemies'] as List<dynamic>)
              .firstWhere((e) => e['type'] == type) as Map<String, dynamic>;

      debugPrint('Spawning enemy of type: $type');
      debugPrint('Enemy config: $enemyConfig');

      final enemyType = EnemyType.values.firstWhere(
        (e) => e.toString().split('.').last.toLowerCase() == type.toLowerCase(),
        orElse: () => EnemyType.basic,
      );

      EnemyComponent enemy;
      if (_enemyPool.isNotEmpty) {
        enemy = _enemyPool.removeLast();
        enemy.position = Vector2(
          _random.nextDouble() * (size.x - 100) + 50,
          -50,
        );
      } else {
        enemy = EnemyComponent(
          position: Vector2(
            _random.nextDouble() * (size.x - 100) + 50,
            -50,
          ),
          type: enemyType,
        );
      }

      // Apply custom properties if they exist
      if (enemyConfig.containsKey('properties')) {
        final properties = enemyConfig['properties'] as Map<String, dynamic>;
        if (properties.containsKey('health')) {
          enemy.health = properties['health'] as int;
        }
      }

      add(enemy);
      debugPrint('Successfully spawned enemy of type: $type');
    } catch (e) {
      debugPrint('Error spawning enemy: $e');
    }
  }

  void onBossDefeated() {
    if (!_victory) {
      _victory = true;
      _onVictory();
    }
  }

  @override
  Future<void> onLoad() async {
    // Load boss data first
    await _loadBossData();

    debugPrint('Challenge Game: Starting onLoad');
    debugPrint('Current Boss ID: ${_currentBossData['id']}');
    debugPrint('Enemy Types Available:');
    final enemies = _currentBossData['theme']['enemies'] as List<dynamic>;
    for (final enemy in enemies) {
      final type = enemy['type'] as String;
      final spawnRate = enemy['spawnRate'] as double;
      final probability = enemy['probability'] as double;
      debugPrint('- Type: $type, Rate: $spawnRate, Probability: $probability');
    }

    // Call super.onLoad() to initialize the game
    await super.onLoad();

    // Preload and cache all sprites
    final spritesToLoad = [
      // Player ships
      'ship1.png', 'ship2.png', 'ship3.png', 'ship4.png',
      'ship5.png', 'ship6.png', 'ship7.png',
      // Companion ships
      'companion_drone1.png', 'companion_drone2.png', 'companion_drone3.png',
      'companion_drone4.png', 'companion_drone5.png', 'companion_drone6.png',
      // Boss sprites
      _currentBossData['sprite'] as String,
      _currentBossData['bulletSprite'] as String,
      _currentBossData['missileSprite'] as String,
      // Enemy sprites
      'enemy.png', 'enemy_bomber.png', 'enemy_shooter.png', 'enemy_elite.png',
      'enemy_commander.png', 'enemy_healer.png', 'enemy_shielder.png',
      'enemy_splitter.png', 'enemy_teleporter.png',
      // Bullet sprites
      'bullet.png', 'bullet_photon.png', 'bullet_plasma.png', 'arc.png',
      // Gem sprite
      'gem.png',
    ];

    await Future.wait(
      spritesToLoad.map((path) async {
        if (!_spriteCache.containsKey(path)) {
          final image = await images.load(path);
          _spriteCache[path] = Sprite(image);
        }
      }),
    );

    // Add background component first
    await add(ChallengeBackgroundComponent());

    // Create and add player
    _player = PlayerComponent(
      shipId: _playerController.player.value.currentShipId,
    );
    await add(_player);

    // Add companion ships
    _addCompanionShips(_playerController.player.value.activeCompanions);

    // Create and add boss with challenge properties
    _boss = ChallengeBossComponent(
      bossData: _currentBossData,
    );
    await add(_boss);

    // Add UI elements - Ajustar posiciones para evitar la barra de estado
    final safeAreaTop =
        40.0; // Aumentar este valor para evitar la barra de estado

    _scoreText = ScoreTextComponent(position: Vector2(20, safeAreaTop));
    await add(_scoreText);

    _gemsText = GemsTextComponent(position: Vector2(size.x - 20, safeAreaTop));
    await add(_gemsText);
    _gemsText.updateGems(_playerController.player.value.gems);

    // Add timer text - Centrado pero más abajo
    _timerText = TimerTextComponent(
      position: Vector2(size.x / 2, safeAreaTop + 20),
    );
    await add(_timerText);

    // Add pause button - Más abajo que el timer
    _pauseButton = PauseButtonComponent(
      position: Vector2(size.x / 2, safeAreaTop + 75),
      size: Vector2(40, 40),
    );
    await add(_pauseButton);

    // Initialize challenge timer
    _challengeTimer = Timer(
      1,
      onTick: _updateTimeDisplay,
      repeat: true,
    );
    _challengeTimer.start();

    // إضافة مكون الصواريخ
    final missilesBallistic = MissilesBallistic();
    await add(missilesBallistic);

    // تحديث كميات الصواريخ بعد تحميل الكومبوننت

    Future.delayed(const Duration(milliseconds: 500), () {
      try {
        final missileManager = Get.find<MissileManager>();
        missileManager.reloadMissiles();

        // تحديث كميات الصواريخ في الواجهة
        for (final component in children) {
          if (component is MissilesBallistic) {
            component.refreshMissileQuantities();
            break;
          }
        }
      } catch (e) {
        print('Error refreshing missiles in ChallengeGame: $e');
      }
    });
  }

  void _updateTimeDisplay() {
    if (challenge.isExpired) {
      _onChallengeExpired();
      return;
    }

    final remaining = challenge.timeRemaining;
    _timerText.updateTime(remaining);
  }

  void _onChallengeExpired() {
    if (!_gameOver && !_victory) {
      _gameOver = true;
      pauseEngine();
      overlays.add('challengeExpired');
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_gameOver) return;

    _gameTime += dt;
    _challengeTimer.update(dt);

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

    // تحديث ظهور الأعداء بناءً على تكوين الموضوع
    if (!_victory) {
      try {
        final enemies = _currentBossData['theme']['enemies'] as List<dynamic>;
        debugPrint('Updating ${enemies.length} enemy types');

        // تحديث معدلات الظهور للجميع أولاً
        for (final enemy in enemies) {
          final type = enemy['type'] as String;
          final spawnConfig = enemy['spawnIncrease'] as Map<String, dynamic>;

          // تحديث معدل الظهور بناءً على الوقت المنقضي
          if (!_spawnRates.containsKey(type)) {
            _spawnRates[type] = enemy['spawnRate'] as double;
            _enemySpawnTimers[type] = 0.0;
            debugPrint('Initialized spawn rate for $type: ${_spawnRates[type]}');
          }

          // زيادة معدل الظهور مع مرور الوقت
          final interval = spawnConfig['interval'] as int;
          if (_gameTime > interval && (_gameTime % interval) < dt) {
            final oldRate = _spawnRates[type]!;
            _spawnRates[type] = oldRate + (spawnConfig['rate'] as double);
            debugPrint('Increased spawn rate for $type from $oldRate to: ${_spawnRates[type]}');
          }
        }

        // تحديث مؤقتات الظهور وإنشاء الأعداء
        for (final enemy in enemies) {
          final type = enemy['type'] as String;
          _enemySpawnTimers[type] = (_enemySpawnTimers[type] ?? 0) - dt;

          if (_enemySpawnTimers[type]! <= 0) {
            final roll = _random.nextDouble();
            final probability = enemy['probability'] as double;
            debugPrint('Spawn check for $type - Roll: $roll, Required: $probability');

            if (roll < probability) {
              debugPrint('Attempting to spawn enemy of type: $type');
              spawnEnemy(type);
            }

            // إعادة تعيين المؤقت باستخدام معدل الظهور المحدث
            _enemySpawnTimers[type] = 1.0 / (_spawnRates[type] ?? 1.0);
            debugPrint('Reset spawn timer for $type to: ${_enemySpawnTimers[type]}');
          }
        }
      } catch (e) {
        debugPrint('Error in update loop: $e');
      }
    }

    // التحقق من هزيمة الزعيم
    if (_boss.isRemoved && !_victory) {
      _victory = true;
      _onVictory();
    }
  }

  void _onVictory() {
    // إيقاف اللعبة مؤقتاً
    pauseEngine();

    // Add challenge reward immediately
    addGems(challenge.reward);

    // تحديث حالة التحدي
    challenge.isCompleted = true;
    DailyChallenge.saveCompletedChallenge(challenge.date);

    // عرض رسالة الفوز
    overlays.add('challengeVictory');

    // تشغيل صوت النصر
    Get.find<AudioManager>().stopGameMusic();
  }

  void pauseGame() {
    if (!_gameOver) {
      pauseEngine();
      overlays.add('pauseMenu');
      Get.find<AudioManager>().stopGameMusic();
    }
  }

  void resumeGame() {
    if (!_gameOver) {
      overlays.remove('pauseMenu');
      resumeEngine();
      if (Get.find<AudioManager>().musicEnabled) {
        Get.find<AudioManager>().playGameMusic();
      }
    }
  }

  void goToMainMenu() {
    Get.find<AudioManager>().stopAllSounds();
    pauseEngine();
    overlays.clear();
    Get.back();
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (paused || _gameOver) return;

    final pauseBtnX = size.x / 2;
    final pauseBtnY = 75.0;
    final pauseBtnRadius = 30.0;

    final clickX = event.canvasPosition.x;
    final clickY = event.canvasPosition.y;

    final distance =
        (Vector2(clickX, clickY) - Vector2(pauseBtnX, pauseBtnY)).length;
    if (distance < pauseBtnRadius) {
      pauseGame();
      return;
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    if (paused || _gameOver) return;
    _player.setShooting(true);
    super.onDragStart(event);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (paused || _gameOver || _player.isRemoved) return;
    _player.setMoveDirectionVector(Vector2(
      event.canvasDelta.x * 3.0,
      event.canvasDelta.y * 3.0,
    ).normalized());
    super.onDragUpdate(event);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    if (paused || _gameOver) return;
    _player.stopMoving();
    super.onDragEnd(event);
  }

  void addGems(int amount) {
    // Update UI and save immediately
    _playerController.addGems(amount);
    _playerController.savePlayerData();
    // Update UI with the latest total
    _gemsText.updateGems(_playerController.player.value.gems);
  }

  void triggerVictory() {
    // Stop spawning enemies
    _enemySpawnTimers.clear();

    // Move player ship upward
    _player.moveToVictory();

    // Add challenge reward immediately
    addGems(challenge.reward);

    // Update challenge status
    challenge.isCompleted = true;

    // Show victory overlay
    overlays.add('challengeVictory');

    // Stop game music
    Get.find<AudioManager>().stopGameMusic();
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
  void onRemove() {
    // Clean up resources
    _spriteCache.clear();
    _enemyPool.clear();
    _challengeTimer.stop();
    super.onRemove();
  }
}
