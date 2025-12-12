import 'dart:ui';
import 'dart:math' as math;

import 'package:flame/src/game/notifying_vector2.dart';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/game/components/bomb_component.dart';
import 'package:space_shooter_game/managers/audio_manager.dart';
import '../space_shooter_game.dart';
import '../challenge_game.dart';
import 'bullet_component.dart';
import 'explosion_component.dart';
import 'enemy_component.dart';

class PlayerComponent extends SpriteComponent
    with HasGameRef, KeyboardHandler, CollisionCallbacks {
  final String shipId;
  final Map<String, Map<String, dynamic>> _shipStats = {
    'ship1': {
      'bulletCount': 1,
      'bulletDamage': 10,
      'bulletSpeed': 400.0,
      'fireRate': 0.2,
      'bulletOffset': [0.0],
      'bulletSprite': 'bullet.png',
      'hasMissiles': false,
      'missileCount': 0,
      'missileSprite': '',
      'hasLaser': false,
      'hasBombs': false,
      'bombCount': 0,
    },
    'ship2': {
      'bulletCount': 2,
      'bulletDamage': 15,
      'bulletSpeed': 500.0,
      'fireRate': 0.18,
      'bulletOffset': [-15.0, 15.0],
      'bulletSprite': 'bullet_plasma.png',
      'hasMissiles': false,
      'missileCount': 0,
      'missileSprite': '',
      'hasLaser': false,
      'hasBombs': false,
      'bombCount': 0,
    },
    'ship3': {
      'bulletCount': 2,
      'bulletDamage': 20,
      'bulletSpeed': 450.0,
      'fireRate': 0.2,
      'bulletOffset': [-15.0, 15.0],
      'bulletSprite': 'bullet.png',
      'hasMissiles': true,
      'missileCount': 1,
      'missileSprite': 'missile_computer.png',
      'hasLaser': false,
      'hasBombs': false,
      'bombCount': 0,
    },
    'ship4': {
      'bulletCount': 3,
      'bulletDamage': 25,
      'bulletSpeed': 550.0,
      'fireRate': 0.15,
      'bulletOffset': [-15.0, 0.0, 15.0],
      'bulletSprite': 'bullet_plasma.png',
      'hasMissiles': false,
      'missileCount': 0,
      'missileSprite': '',
      'hasLaser': false,
      'hasBombs': false,
      'bombCount': 0,
    },
    'ship5': {
      'bulletCount': 3,
      'bulletDamage': 30,
      'bulletSpeed': 500.0,
      'fireRate': 0.15,
      'bulletOffset': [-15.0, 0.0, 15.0],
      'bulletSprite': 'bullet.png',
      'hasMissiles': true,
      'missileCount': 1,
      'missileSprite': 'missile_arc.png',
      'hasLaser': false,
      'hasBombs': false,
      'bombCount': 0,
    },
    'ship6': {
      'bulletCount': 4,
      'bulletDamage': 35,
      'bulletSpeed': 600.0,
      'fireRate': 0.12,
      'bulletOffset': [-22.5, -7.5, 7.5, 22.5],
      'bulletSprite': 'bullet_plasma.png',
      'hasMissiles': true,
      'missileCount': 2,
      'missileSprite': 'missile_computer.png',
      'hasLaser': false,
      'hasBombs': false,
      'bombCount': 0,
    },
    'ship7': {
      'bulletCount': 4,
      'bulletDamage': 40,
      'bulletSpeed': 600.0,
      'fireRate': 0.1,
      'bulletOffset': [-25.5, -8, 8, 25.5],
      'bulletSprite': 'arc.png',
      'hasMissiles': true,
      'missileCount': 2,
      'missileSprite': 'missile_arc.png',
      'hasLaser': true,
      'laserDamage': 50,
      'laserWidth': 8.0,
      'laserLength': 400.0,
      'laserSprite': 'bullet_photon.png',
      'hasBombs': false,
      'bombCount': 0,
    },
    'ship8': {
      'bulletCount': 5,
      'bulletDamage': 45,
      'bulletSpeed': 650.0,
      'fireRate': 0.08,
      'bulletOffset': [-30.0, -15.0, 0.0, 15.0, 30.0],
      'bulletSprite': 'bullet_plasma.png',
      'hasMissiles': true,
      'missileCount': 4,
      'missileSprite': 'missile.png',
      'laserDamage': 60,
      'laserWidth': 10.0,
      'laserLength': 450.0,
      'hasLaser': false,
      'hasBombs': true,
      'bombCount': 3,
      'bombDamage': 100,
      'bombRadius': 150.0,
    },
  };
  // Laser properties
  late final SpriteComponent _laserBeam;
  bool _isLaserActive = false;
  double _laserSweepAngle = 0.0;
  final double _laserSweepSpeed = 2.0;
  final double _laserMaxAngle = 0.5; // Max angle in radians (about 30 degrees)

  // Enhanced movement variables
  final double _maxSpeed = 500.0;
  final double _acceleration = 1500.0;
  final double _deceleration = 1200.0;
  final double _rotationSmoothing = 0.15;
  final double _maxRotationAngle = 0.05;

  Vector2 _velocity = Vector2.zero();
  Vector2 _targetVelocity = Vector2.zero();
  Vector2 _inputDirection = Vector2.zero();
  double _currentRotation = 0.0;
  double _targetRotation = 0.0;
  late SpriteComponent shipSprite;
  final List<SpriteComponent> projectiles = [];

  // نقاط الصحة
  int _health = 100;
  // مؤقت للحصانة بعد الإصابة
  double _immunityTimer = 0;
  // Power-up related variables
  bool _isMultiShotActive = false;
  double _multiShotEndTime = 0;
  bool _hasShield = false;
  double _speedMultiplier = 1.0;
  double _speedBurstEndTime = 0;
  double _rapidFireRate = 0.2;
  double _rapidFireEndTime = 0;
  int _speedBoostCount = 0;

  // Expose private variables through getters and setters for power-ups
  set isMultiShotActive(bool value) => _isMultiShotActive = value;
  set hasShield(bool value) => _hasShield = value;
  set speedMultiplier(double value) => _speedMultiplier = value;
  set rapidFireEndTime(double value) => _rapidFireEndTime = value;
  int get speedBoostCount => _speedBoostCount;

  // Increment speed boost counter
  void incrementSpeedBoostCount() {
    _speedBoostCount++;
  }

  set speedBurstEndTime(double time) => _speedBurstEndTime = time;

  // Shooting variables
  double _shootTimer = 0;
  bool _isShooting = false;

  // Missile variables
  double _missileTimer = 0;
  final double _missileInterval = 2.0;

  // Laser variables
  double _laserAngle = 0;
  bool _laserMovingRight = true;
  double _laserTimer = 0;
  final double _laserSwitchInterval = 2.0;

  // Bomb variables
  double _bombTimer = 0;
  final double _bombInterval = 5.0; // فاصل زمني أطول للقنابل

  // Get ship stats
  Map<String, dynamic> get _stats => _shipStats[shipId] ?? _shipStats['ship1']!;
  double get _shootInterval =>
      _isRapidFireActive ? _rapidFireRate : _stats['fireRate'];
  int get _bulletCount =>
      _isMultiShotActive ? _stats['bulletCount'] * 2 : _stats['bulletCount'];
  int get _bulletDamage => _stats['bulletDamage'];
  double get _bulletSpeed => _stats['bulletSpeed'];

  // Power-up getters
  bool get isMultiShotActive => _isMultiShotActive;
  bool get hasShield => _hasShield;
  double get speedMultiplier => _speedMultiplier;
  bool get _isRapidFireActive => _rapidFireEndTime > 0;
  // تأثيرات بصرية
  final List<Vector2> _engineParticles = [];
  double _engineParticleTimer = 0;

  bool _isDead = false;

  PlayerComponent({this.shipId = 'ship1'}) : super(size: Vector2(60, 60)) {
    // تعديل حجم المركبة حسب الحاجة
    // إنشاء جزيئات محرك اللاعب
    for (int i = 0; i < 10; i++) {
      _engineParticles.add(Vector2((i - 5) * 3.0, size.y / 2 + (i % 3) * 5.0));
    }
  }

  // إضافة المتغيرات المفقودة
  bool _gameWasPaused = false;

  // getter للوصول إلى المتغير
  bool get gameWasPaused => _gameWasPaused;

  // إضافة دالة لإعادة تعيين حالة الرماية
  void resumeShooting() {
    print('🔫 Resuming player shooting...');
    _isShooting = true;
    _gameWasPaused = false;

    // إعادة تعيين مؤقتات الرماية
    _shootTimer = 0.0;
    _missileTimer = 0.0;
    _laserTimer = 0.0;

    print('✅ Player shooting resumed');
  }

  // إضافة دالة لإيقاف الرماية
  void pauseShooting() {
    print('⏸️ Pausing player shooting...');
    _isShooting = false;
    _gameWasPaused = true;
  }

  // إضافة دالة لبدء الرماية
  void startShooting() {
    print('🎯 Starting player shooting...');
    _isShooting = true;
    _gameWasPaused = false;
  }

  // إضافة دالة لإيقاف الرماية
  void stopShooting() {
    print('🛑 Stopping player shooting...');
    _isShooting = false;
  }

  // Set shooting state
  void setShooting(bool shooting) {
    print('🎯 Setting shooting to: $shooting');
    _isShooting = shooting;

    if (shooting) {
      // إعادة تعيين مؤقت الرماية لضمان الرماية الفورية
      _shootTimer = 0.0;
      _gameWasPaused = false;
    }
  }

  // Shoot a bullet
  // في دالة _shoot()
  void _shoot() {
    if (_shootTimer > 0) return;

    // تنفيذ خاص للمركبة ship8
    if (shipId == 'ship8') {
      // طلقات متعددة بزوايا متباينة مثل ما موجود في ShipPreviewGame
      const int bulletCount = 6;
      const double totalAngle = 0.8; // بالراديان
      final angleStep = totalAngle / (bulletCount - 1);
      final startAngle = -totalAngle / 2;

      for (int i = 0; i < bulletCount; i++) {
        final angle = startAngle + i * angleStep;
        final bulletVelocity = Vector2(
            math.sin(angle) * _bulletSpeed, -math.cos(angle) * _bulletSpeed);

        final bullet = BulletComponent(
          position: position + Vector2(0, -size.y / 2),
          velocity: bulletVelocity,
          isPlayerBullet: true,
          damage: _bulletDamage,
          bulletSprite: 'bullet_thunder.png', // نوع طلقة خاص للمركبة ship8
        );
        gameRef.add(bullet);
      }
    } else {
      // السلوك الاعتيادي للمركبات الأخرى
      // Convert List<num> to List<double>
      final offsets = (_stats['bulletOffset'] as List<num>)
          .map((e) => e.toDouble())
          .toList();
      final bulletSprite = _stats['bulletSprite'] as String;

      for (int i = 0; i < _bulletCount; i++) {
        final offsetX = i < offsets.length ? offsets[i] : 0.0;

        final bullet = BulletComponent(
          position: position + Vector2(offsetX, -size.y / 2),
          velocity: Vector2(0, -_bulletSpeed),
          isPlayerBullet: true,
          damage: _bulletDamage,
          bulletSprite: bulletSprite,
        );
        gameRef.add(bullet);
      }
    }

    // تشغيل صوت الليزر
    Get.find<AudioManager>().playLaser();

    _shootTimer = _shootInterval;
  }

  void _shootMissile() {
    if (!_stats['hasMissiles']) return;

    final missileSprite =
        shipId == 'ship8' ? 'missile.png' : _stats['missileSprite'] as String;
    final missileCount = _stats['missileCount'] as int;
    final spacing = 25.0;

    // سلوك خاص للمركبة ship8
    if (shipId == 'ship8') {
      // صواريخ أقوى وأكبر
      for (int i = 0; i < missileCount; i++) {
        double offset =
            missileCount == 1 ? 0 : (i == 0 ? -spacing * 1.5 : spacing * 1.5);

        final missile = BulletComponent(
          position: position + Vector2(offset, -size.y / 2),
          velocity: Vector2(0, -350), // أسرع قليلاً من الصواريخ العادية
          isPlayerBullet: true,
          damage: _bulletDamage * 3, // ثلاث أضعاف الضرر
          bulletSprite: missileSprite,
        )..size = Vector2(40, 60); // حجم أكبر
        gameRef.add(missile);
      }
    } else {
      // السلوك العادي للمركبات الأخرى
      for (int i = 0; i < missileCount; i++) {
        double offset = missileCount == 1 ? 0 : (i == 0 ? -spacing : spacing);

        final missile = BulletComponent(
          position: position + Vector2(offset, -size.y / 2),
          velocity: Vector2(0, -300), // Slower than bullets
          isPlayerBullet: true,
          damage: _bulletDamage * 2, // Missiles do double damage
          bulletSprite: missileSprite,
        )..size = Vector2(15, 30); // Set size after creation
        gameRef.add(missile);
      }
    }
  }

  void _shootLaser() {
    if (!_stats['hasLaser'] || _isLaserActive) return;

    _isLaserActive = true;
    _laserSweepAngle = 0.0;

    // Add the laser to the game if it's not already added
    if (!gameRef.children.contains(_laserBeam)) {
      gameRef.add(_laserBeam);
    }
  }

  void _dropBomb() {
    if (!_stats['hasBombs']) return;

    // استخدام خصائص القنابل من إعدادات المركبة
    final bombCount = _stats['bombCount'] as int;
    final bombDamage = _stats['bombDamage'] as int? ?? 50;
    final bombRadius = _stats['bombRadius'] as double? ?? 100.0;

    // إسقاط عدة قنابل بزوايا مختلفة كما في ShipPreviewGame
    for (int i = 0; i < bombCount; i++) {
      final random = math.Random();
      final angle = (random.nextDouble() * math.pi) - (math.pi * 1.5);
      final velocity = Vector2(math.cos(angle), math.sin(angle)) *
          (150 + random.nextDouble() * 50);

      // إسقاط قنبلة من المركبة
      final bomb = BombComponent(
        position: position.clone(),
        velocity: velocity,
        damage: bombDamage.toDouble(),
        explosionRadius: bombRadius,
      );

      gameRef.add(bomb);
    }

    // تشغيل صوت القنبلة
    try {
      Get.find<AudioManager>().playLaser(); // استخدام صوت موجود مؤقتاً
    } catch (e) {
      print('خطأ في تشغيل صوت القنبلة: $e');
    }
  }

  void _updateLaser(double dt) {
    if (!_isLaserActive) return;

    // Update the laser position and angle
    _laserBeam.position = position;

    // Update the sweep angle
    _laserSweepAngle += _laserSweepSpeed * dt;

    // Calculate the angle based on a sine wave to make it sweep back and forth
    // Add 180 degrees (pi radians) to make it point upward
    final angle = math.pi + (math.sin(_laserSweepAngle) * _laserMaxAngle);
    _laserBeam.angle = angle;

    // Make the laser extend to the top of the screen
    _laserBeam.size = Vector2(8, gameRef.size.y * 2);

    // Check for collisions with enemies
    _checkLaserCollisions();
  }

  void _checkLaserCollisions() {
    if (!_isLaserActive) return;

    // Get all enemies in the game
    final enemies = gameRef.children.whereType<EnemyComponent>().toList();
    if (enemies.isEmpty) {
      debugPrint('No enemies found');
      return;
    }

    debugPrint('Player position: $position');

    // Simple collision check - if enemy is within certain distance
    for (final enemy in enemies) {
      // Simple distance check
      final distance = (enemy.position - position).length;

      debugPrint('Enemy at ${enemy.position}, distance: $distance');

      // If enemy is close enough, hit it
      if (distance < 200) {
        // 200 pixels range
        debugPrint('HIT! Calling enemy.hit()');
        try {
          enemy.hit();
          debugPrint('enemy.hit() called successfully');
        } catch (e) {
          debugPrint('Error calling enemy.hit(): $e');
        }

        // Visual feedback
        enemy.opacity = 0.5;
        Future.delayed(Duration(milliseconds: 50), () {
          if (enemy.isMounted) {
            enemy.opacity = 1.0;
          }
        });
      }
    }
  }

  void _stopLaser() {
    _isLaserActive = false;
    // Optionally remove the laser beam when not in use
    _laserBeam.removeFromParent();
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Initialize the laser beam
    _laserBeam = SpriteComponent(
      sprite: await gameRef.loadSprite('bullet_photon.png'),
      size: Vector2(8, 2000), // Very long laser beam
      anchor: Anchor.topCenter,
      position: position,
    )..opacity = 0.8; // Slightly transparent

    // Load the ship sprite based on the shipId
    try {
      sprite = await gameRef.loadSprite('$shipId.png');
    } catch (e) {
      _createDefaultSprite();
    }

    // Disable debug mode to hide coordinate display
    debugMode = false;

    // Add hitbox for collision detection - make it slightly larger for better hit detection
    final hitbox = RectangleHitbox(
      size: Vector2(size.x * 0.9, size.y * 0.9), // Slightly larger hitbox
      position: Vector2.zero(),
      anchor: Anchor.center,
      isSolid: true,
    );

    // Set collision type to active to detect collisions with other active and passive hitboxes
    hitbox.collisionType = CollisionType.active;
    add(hitbox);

    // ضبط موقع اللاعب في أسفل الشاشة
    position = Vector2(gameRef.size.x / 2, gameRef.size.y - size.y / 2 - 50);

    // تعيين نقطة الأصل في منتصف الصورة
    anchor = Anchor.center;

    // تفعيل إطلاق النار تلقائياً
    setShooting(true);

    // Start missile timer if ship has missiles
    if (_stats['hasMissiles']) {
      _missileTimer = _missileInterval;
    }

    // تهيئة مؤقت القنابل إذا كان اللاعب يملك قنابل
    if (_stats['hasBombs']) {
      _bombTimer = _bombInterval;
    }
  }

  // إنشاء صورة افتراضية للاعب
  void _createDefaultSprite() async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final size = Vector2(80, 80);
    // رسم جسم المركبة
    final bodyPaint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.fill;
    final bodyPath = Path()
      ..moveTo(size.x / 2, 0) // المقدمة
      ..lineTo(0, size.y) // الزاوية اليسرى السفلية
      ..lineTo(size.x, size.y) // الزاوية اليمنى السفلية
      ..close();
    canvas.drawPath(bodyPath, bodyPaint);
    // رسم تفاصيل المركبة
    final detailPaint = Paint()
      ..color = Colors.lightBlueAccent
      ..style = PaintingStyle.fill;
    // قمرة القيادة

    canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 6, detailPaint);

    // أجنحة

    canvas.drawRect(Rect.fromLTWH(5, size.y - 25, 20, 10), detailPaint);

    canvas.drawRect(
        Rect.fromLTWH(size.x - 25, size.y - 25, 20, 10), detailPaint);

    final picture = recorder.endRecording();

    final image = await picture.toImage(size.x.toInt(), size.y.toInt());
    sprite = Sprite(image);
  }

  // Activate a power-up with a duration
  void activatePowerUp(String type, double duration) {
    final currentTime = _currentTime;

    switch (type) {
      case 'multiShot':
        _isMultiShotActive = true;
        _multiShotEndTime = currentTime + duration;
        break;
      case 'rapidFire':
        _rapidFireEndTime = currentTime + duration;
        _rapidFireRate = 0.1; // Faster fire rate
        break;
      case 'shield':
        _hasShield = true;
        _shieldEndTime = currentTime + duration;
        break;
      case 'speedBurst':
        _speedMultiplier = 20.0;
        _speedBurstEndTime = currentTime + duration;
        break;
    }
  }

  // Restore a percentage of the player's health
  void restoreHealth(int percentage) {
    final maxHealth = 100; // Assuming max health is 100
    final healthToRestore = (maxHealth * percentage / 100).round();
    _health = (_health + healthToRestore).clamp(0, maxHealth);
  }

  // Get current game time
  double get _currentTime => gameRef.currentTime();

  // Track shield end time
  double _shieldEndTime = 0;

  // Reset power-ups when they expire
  void _updatePowerUps() {
    final currentTime = _currentTime;

    if (_isMultiShotActive && currentTime > _multiShotEndTime) {
      _isMultiShotActive = false;
    }

    if (_isRapidFireActive && currentTime > _rapidFireEndTime) {
      _rapidFireEndTime = 0;
      _rapidFireRate = 0.2; // Reset to default fire rate
    }

    // Check shield expiration
    if (_hasShield && currentTime > _shieldEndTime) {
      _hasShield = false;
    }

    if (_speedMultiplier > 1.0 && currentTime > _speedBurstEndTime) {
      _speedMultiplier = 1.0; // Reset speed to normal
      gameRef.add(PowerUpMessage('Speed Boost Ended!'));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    // التحقق من حالة اللعبة
    if (gameRef.paused) {
      if (!_gameWasPaused) {
        pauseShooting();
      }
      return;
    } else if (_gameWasPaused) {
      // إعادة تشغيل الرماية بعد الاستئناف
      resumeShooting();
    }

    // تحديث وقت اللعبة

    // Update laser
    _updateLaser(dt);

    // Update power-ups
    _updatePowerUps();

    // Update target velocity based on input
    _targetVelocity = _inputDirection * _maxSpeed * _speedMultiplier;

    // Apply acceleration or deceleration
    if (_inputDirection != Vector2.zero()) {
      // Accelerate in the direction of movement
      // Update velocity by moving toward target velocity
      _velocity.moveToTarget(_targetVelocity, _acceleration * dt);

      // Update target rotation based on movement direction
      _targetRotation = _inputDirection.x * _maxRotationAngle;
    } else {
      // Decelerate when no input
      _velocity.moveToTarget(Vector2.zero(), _deceleration * dt);
    }

    // Apply velocity to position
    position += _velocity * dt;

    // Apply smooth rotation
    _currentRotation = _currentRotation +
        (_targetRotation - _currentRotation) * _rotationSmoothing;
    angle = _currentRotation;

    // Keep player within screen bounds with soft bounce
    if (position.x < size.x / 2) {
      position.x = size.x / 2;
      _velocity.x = _velocity.x.abs() * 0.3; // Soft bounce from edges
    } else if (position.x > gameRef.size.x - size.x / 2) {
      position.x = gameRef.size.x - size.x / 2;
      _velocity.x = -_velocity.x.abs() * 0.3; // Soft bounce from edges
    }

    if (position.y < gameRef.size.y * 0.3) {
      position.y = gameRef.size.y * 0.3;
      _velocity.y = _velocity.y.abs() * 0.3; // Soft bounce from edges
    } else if (position.y > gameRef.size.y - size.y / 2 - 20) {
      position.y = gameRef.size.y - size.y / 2 - 20;
      _velocity.y = -_velocity.y.abs() * 0.3; // Soft bounce from edges
    }

    // تحديث مؤقت الحصانة
    if (_immunityTimer > 0) {
      _immunityTimer -= dt;
    }

    // تحديث مؤقت إطلاق النار
    if (_isShooting) {
      _shootTimer -= dt;
      if (_shootTimer <= 0) {
        _shoot();
        _shootTimer = _shootInterval;
      }
    }

    // تحديث جزيئات المحرك
    _updateEngineParticles(dt);

    // Update shooting timer
    if (_shootTimer > 0) {
      _shootTimer -= dt;
    }

    // Update missile timer
    if (_stats['hasMissiles'] && _missileTimer > 0) {
      _missileTimer -= dt;
      if (_missileTimer <= 0) {
        _shootMissile();
        _missileTimer = _missileInterval;
      }
    }

    // Update laser movement for ship7
    if (_stats['hasLaser']) {
      _laserTimer += dt;
      if (_laserTimer >= _laserSwitchInterval) {
        _laserMovingRight = !_laserMovingRight;
        _laserTimer = 0;
      }

      if (_laserMovingRight) {
        _laserAngle += dt * 0.5;
      } else {
        _laserAngle -= dt * 0.5;
      }
      _laserAngle = _laserAngle.clamp(-0.3, 0.3);

      // Shoot laser
      _shootLaser();
    }

    // تحديث مؤقت القنابل للمركبة ship8
    if (_stats['hasBombs'] && _bombTimer > 0) {
      _bombTimer -= dt;
      if (_bombTimer <= 0) {
        _dropBomb();
        _bombTimer = _bombInterval;
      }
    }

    // Shoot bullets if active
    if (_isShooting && _shootTimer <= 0) {
      _shoot();
      _shootTimer = _shootInterval;
    }
  }

  void _updateEngineParticles(double dt) {
    _engineParticleTimer -= dt;
    if (_engineParticleTimer <= 0) {
      _engineParticleTimer = 0.05;

      for (final particle in _engineParticles) {
        particle.y += 5;
        if (particle.y > size.y / 2 + 20) {
          particle.y = size.y / 2;
          particle.x = (math.Random().nextDouble() - 0.5) * 10;
        }
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_isLaserActive) {
      _laserBeam.render(canvas);

      // Debug: Draw a line showing the laser direction
      final paint = Paint()
        ..color = const Color(0xFFFF0000)
        ..strokeWidth = 2;

      final direction = Vector2(
          math.sin(_laserBeam.angle) * 100, -math.cos(_laserBeam.angle) * 100);

      canvas.drawLine(
        Offset(position.x, position.y),
        Offset(position.x + direction.x, position.y + direction.y),
        paint,
      );
    }

    // Temporarily disable all particle effects
    // This helps identify if the color assertion error is coming from here

    // Draw a simple glow effect (using a safe color)
    final glowPaint = Paint()
      ..color = const Color(0xFF1E90FF).withOpacity(0.3) // Using a fixed color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 15);

    canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2, glowPaint);

    // Comment out the particle effects temporarily
    /*
    // Draw engine particles with enhanced visual effects
    final speedFactor = _velocity.length / _maxSpeed;

    for (final particle in _engineParticles) {
      // Using a simple color without HSL conversion
      final particlePaint = Paint()
        ..color = const Color(0xFF1E90FF).withOpacity(0.7)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.0);

      // Calculate particle size based on its position in the stream
      final particleSize = 1.5 + (1.0 - (particle.y / (size.y / 2 + 20))) * 2.0;
      
      // Apply horizontal offset based on rotation
      final rotationOffset = _currentRotation * 20.0;

      canvas.drawCircle(
        Offset(size.x / 2 + particle.x + rotationOffset, particle.y),
        particleSize,
        particlePaint,
      );
    }
    */

    // رسم تأثير الحصانة
    if (_immunityTimer > 0 || _hasShield) {
      final shieldPaint = Paint()
        ..color = _hasShield
            ? Colors.blue.withOpacity(0.3)
            : Colors.lightBlueAccent.withOpacity(0.5)
        ..style = _hasShield ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = _hasShield ? 0 : 2.0;

      canvas.drawCircle(
          Offset(size.x / 2, size.y / 2), size.x / 1.5, shieldPaint);
    }

    // رسم شريط الصحة تحت مركبة اللاعب
    final healthBarWidth = size.x * 0.8;
    final healthBarHeight = 6.0;
    final healthBarY = size.y + 10; // تحت المركبة مباشرة

    // رسم خلفية شريط الصحة
    final healthBarBgPaint = Paint()
      ..color = Colors.grey.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    canvas.drawRect(
        Rect.fromLTWH((size.x - healthBarWidth) / 2, healthBarY, healthBarWidth,
            healthBarHeight),
        healthBarBgPaint);

    // رسم شريط الصحة الفعلي
    final healthPct = _health / 100.0; // نسبة الصحة المتبقية
    final healthBarPaint = Paint()
      ..color = _getHealthColor(healthPct)
      ..style = PaintingStyle.fill;

    canvas.drawRect(
        Rect.fromLTWH((size.x - healthBarWidth) / 2, healthBarY,
            healthBarWidth * healthPct, healthBarHeight),
        healthBarPaint);

    // رسم الصورة الأساسية
    super.render(canvas);
  }

  // تحديد لون شريط الصحة بناءً على نسبة الصحة المتبقية
  Color _getHealthColor(double healthPct) {
    if (healthPct > 0.7) {
      return Colors.green;
    } else if (healthPct > 0.3) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  // تلقي ضرر
  void takeDamage(int damage) {
    if (_immunityTimer > 0 || _hasShield) return;

    _health -= damage;

    // تأثير بصري للإصابة
    flash(Colors.red);

    // تفعيل الحصانة المؤقتة
    _immunityTimer = 1.0; // تقليل مدة الحصانة

    if (_health <= 0) {
      die();
    }
  }

  // Handle collisions with other components
  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) async {
    super.onCollisionStart(intersectionPoints, other);

    // Print a message to confirm collision

    if (other is EnemyComponent) {
      takeDamage(20);

      // Add explosion effect
      final explosion = ExplosionComponent(
        position: other.position,
        size: NotifyingVector2(other.size.x, other.size.y),
      );
      gameRef.add(explosion);
      other.removeFromParent();

      // Reset player velocity after collision
      _velocity = Vector2.zero();
    }
  }

  // إزالة onCollision لتجنب التداخل في معالجة التصادمات

  // تأثير وميض عند الإصابة
  void flash(Color color) {
    if (isRemoved) return;

    final originalColor = paint.color;
    Color flashColor;

    try {
      // Ensure we have a valid color with proper alpha
      flashColor = color.withAlpha(255);
      // Make sure the color is valid by converting it to a hex string and back
      // This will throw if the color is invalid
      Color(flashColor.value);
    } catch (e) {
      // If there's any error with the color, use a safe fallback
      flashColor =
          const Color(0xFFFF0000).withAlpha(200); // Semi-transparent red
    }

    paint.color = flashColor;

    // Reset to original color after delay
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!isRemoved && !isRemoving) {
        paint.color = originalColor;
      }
    });
  }

  // موت اللاعب
  void die() {
    if (_isDead) return;
    _isDead = true;

    // تشغيل صوت الانفجار
    Get.find<AudioManager>().playExplosion();

    // إضافة تأثير الانفجار
    gameRef.add(ExplosionComponent(
      position: position.clone(),
      size: NotifyingVector2.all(200),
    ));

    // إخبار اللعبة بموت اللاعب
    if (gameRef is SpaceShooterGame) {
      (gameRef as SpaceShooterGame).playerDied();
    } else if (gameRef is ChallengeGame) {
      (gameRef as ChallengeGame).playerDied();
    }

    // إزالة مكون اللاعب
    removeFromParent();
  }

  // Handle keyboard input
  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    bool handled = _handleMovement(keysPressed);

    // Handle shooting
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.space) {
        _isShooting = true;
        _shootLaser();
        return true;
      }
    } else if (event is KeyUpEvent) {
      if (event.logicalKey == LogicalKeyboardKey.space) {
        _isShooting = false;
        _stopLaser();
        return true;
      }
    }

    return handled;
  }

  // Handle movement
  bool _handleMovement(Set<LogicalKeyboardKey> keysPressed) {
    bool moved = false;
    _inputDirection = Vector2.zero();

    // Update input direction based on pressed keys
    if (keysPressed.contains(LogicalKeyboardKey.arrowLeft) ||
        keysPressed.contains(LogicalKeyboardKey.keyA)) {
      _inputDirection.x = -1;
      moved = true;
    } else if (keysPressed.contains(LogicalKeyboardKey.arrowRight) ||
        keysPressed.contains(LogicalKeyboardKey.keyD)) {
      _inputDirection.x = 1;
      moved = true;
    }

    if (keysPressed.contains(LogicalKeyboardKey.arrowUp) ||
        keysPressed.contains(LogicalKeyboardKey.keyW)) {
      _inputDirection.y = -1;
      moved = true;
    } else if (keysPressed.contains(LogicalKeyboardKey.arrowDown) ||
        keysPressed.contains(LogicalKeyboardKey.keyS)) {
      _inputDirection.y = 1;
      moved = true;
    }

    // Normalize the direction vector if moving diagonally
    if (_inputDirection != Vector2.zero()) {
      _inputDirection.normalize();
    }

    return moved;
  }

  // Update movement based on touch input
  void setMoveDirectionVector(Vector2 direction) {
    if (direction.length < 0.1) {
      _inputDirection = Vector2.zero();
      return;
    }
    _inputDirection = direction..normalize();
  }

  // Stop the player's movement
  void stopMoving() {
    _inputDirection = Vector2.zero();
  }

  /// Resets all input states to their default values
  void resetInputState() {
    _inputDirection = Vector2.zero();
    _targetVelocity = Vector2.zero();
    _velocity = Vector2.zero();
    _isShooting = false;
  }

  void moveToVictory() {
    if (_isDead) return;

    // Move upward
    _inputDirection = Vector2(0, -1);

    // Stop shooting
    setShooting(false);
  }

  void moveToPosition(Vector2 targetPosition) {
    // تحديد الحدود
    final newX =
        targetPosition.x.clamp(size.x / 2, gameRef.size.x - size.x / 2);
    final newY =
        targetPosition.y.clamp(size.y / 2, gameRef.size.y - size.y / 2);

    position = Vector2(newX, newY);
  }

  void startDrag(Vector2 startPosition) {
    // يمكن إضافة منطق إضافي هنا
  }

  void updateDrag(Vector2 newPosition) {
    moveToPosition(newPosition);
  }

  void endDrag() {
    // يمكن إضافة منطق إضافي هنا
  }

  void revive() {
    print('Reviving player...');

    // إعادة تعيين الصحة
    _health = 100;
    _immunityTimer = 0;

    // إعادة تموضع اللاعب في وسط الشاشة
    position = Vector2(gameRef.size.x / 2, gameRef.size.y * 0.8);

    // إعادة تعيين السرعة
    _velocity = Vector2.zero();
    _targetVelocity = Vector2.zero();
    _inputDirection = Vector2.zero();

    // إعادة تفعيل الرماية
    _isShooting = true;

    // التأكد من أن اللاعب مرئي
    opacity = 1.0;

    // إعادة تعيين الحجم والموضع
    anchor = Anchor.center;

    print('Player revived at position: $position');
  }

  void addTemporaryShield(double duration) {
    // إضافة حماية مؤقتة باستخدام المتغيرات الموجودة
    _immunityTimer = duration;

    // إضافة تأثير بصري بسيط
    _startBlinkEffect(duration);
  }

  void _startBlinkEffect(double duration) {
    // تأثير وميض بسيط
    final int totalBlinks = (duration * 5).round(); // 5 مرات في الثانية
    int currentBlink = 0;

    void blink() {
      if (currentBlink < totalBlinks) {
        opacity = opacity == 1.0 ? 0.5 : 1.0;
        currentBlink++;

        Future.delayed(const Duration(milliseconds: 200), () {
          if (isMounted) {
            blink();
          }
        });
      } else {
        opacity = 1.0; // إعادة الشفافية الطبيعية
      }
    }

    blink();
  }
}
