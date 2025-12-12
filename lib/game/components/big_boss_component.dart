import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/src/game/notifying_vector2.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:space_shooter_game/game/space_shooter_game.dart';
import 'package:space_shooter_game/game/challenge_game.dart';
import 'package:space_shooter_game/game/components/bullet_component.dart';
import 'package:space_shooter_game/game/components/explosion_component.dart';
import 'package:space_shooter_game/game/components/health_bar_component.dart';
import 'package:space_shooter_game/managers/game_manager.dart';

enum BossType {
  destroyer, // المدمر - النوع الأساسي
  fortress, // القلعة - دفاعي قوي
  hunter, // الصياد - سريع ومتتبع
  overlord, // السيد الأعلى - قوي جداً
  phantom, // الشبح - يختفي ويظهر
}

class BigBossComponent extends SpriteComponent
    with HasGameRef, CollisionCallbacks {
  static const double baseSpeed = 100.0;
  static const double baseHealth = 2000.0;
  static const int scoreValue = 1000;
  static const int gemReward = 10;

  late int health;
  late int maxHealth;
  late BossType bossType;
  late Timer _mainGunTimer;
  late Timer _missileTimer;
  late Timer _patternTimer;
  late Timer _specialAbilityTimer;
  final _random = math.Random();
  Vector2 _moveDirection = Vector2(1, 0);
  bool _isDead = false;
  final String? _pattern;
  final int? _damage;
  bool _isEnraged = false;
  final double _enrageThreshold = 0.3;
  // قدرات خاصة جديدة
  bool _isInvisible = false;
  double _invisibilityTimer = 0;
  bool _isShielded = false;
  double _shieldTimer = 0;
  int _phase = 1; // مراحل القتال
  Vector2? _targetPosition;
  bool _isTeleporting = false;

  // Health bar component
  late HealthBarComponent _healthBar;

  BigBossComponent({
    BossType? type,
    int? initialHealth,
    int? damage,
    String? pattern,
  })  : _pattern = pattern,
        _damage = damage,
        super(size: Vector2(150, 150), anchor: Anchor.center) {
    // استخدام _calculateBossType() إذا لم يتم تمرير نوع محدد
    bossType = type ?? _calculateBossType();
    health = initialHealth ?? _calculateHealth();
    maxHealth = health;
  }

  bool get isDead => _isDead;

  // دالة مساعدة لتحويل BossType إلى رقم
  int _getBossTypeIndex() {
    switch (bossType) {
      case BossType.destroyer:
        return 1;
      case BossType.fortress:
        return 2;
      case BossType.hunter:
        return 3;
      case BossType.overlord:
        return 4;
      case BossType.phantom:
        return 5;
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Load the appropriate boss sprite based on type
    sprite = await gameRef.loadSprite(_getSpriteForBossType());

    // Adjust size based on boss type
    size = _getSizeForBossType();

    // Add hitbox for collisions
    final hitbox = RectangleHitbox(
      size: Vector2(size.x * 0.8, size.y * 0.8),
      position: Vector2(size.x * 0.1, size.y * 0.1),
      anchor: Anchor.center,
    )..collisionType = CollisionType.active;

    add(hitbox);

    // Add health bar
    _healthBar = HealthBarComponent(
      maxHealth: maxHealth,
      currentHealth: health,
      width: size.x * 1.2,
      height: 12,
      position: Vector2(size.x / 2, -25),
      backgroundColor: Colors.grey.withOpacity(0.5),
      foregroundColor: _getHealthBarColor(),
      borderColor: Colors.white,
    );
    add(_healthBar);

    // Initialize firing patterns and abilities based on boss type
    _initializeTimers();

    // Set initial position at the top of the screen
    position = Vector2(
      gameRef.size.x / 2,
      size.y / 2 + 50,
    );

    debugMode = false;
  }

  String _getSpriteForBossType() {
    switch (bossType) {
      case BossType.destroyer:
        return 'big_enemy1.png';
      case BossType.fortress:
        return 'big_enemy2.png';
      case BossType.hunter:
        return 'big_enemy3.png';
      case BossType.overlord:
        return 'big_enemy5.png'; // يمكن إضافة صورة خاصة
      case BossType.phantom:
        return 'boss_fire.png'; // يمكن إضافة صورة خاصة
    }
  }

  Vector2 _getSizeForBossType() {
    switch (bossType) {
      case BossType.destroyer:
        return Vector2(150, 150);
      case BossType.fortress:
        return Vector2(180, 180); // أكبر حجماً
      case BossType.hunter:
        return Vector2(130, 130); // أصغر وأسرع
      case BossType.overlord:
        return Vector2(200, 200); // الأكبر
      case BossType.phantom:
        return Vector2(140, 140);
    }
  }

  Color _getHealthBarColor() {
    switch (bossType) {
      case BossType.destroyer:
        return Colors.red;
      case BossType.fortress:
        return Colors.blue;
      case BossType.hunter:
        return Colors.orange;
      case BossType.overlord:
        return Colors.purple;
      case BossType.phantom:
        return Colors.cyan;
    }
  }

  void _initializeTimers() {
    // Main gun timer - varies by boss type
    double mainGunInterval = _getMainGunInterval();
    _mainGunTimer = Timer(
      mainGunInterval,
      onTick: _fireMainGuns,
      repeat: true,
    );

    // Missile timer
    double missileInterval = _getMissileInterval();
    _missileTimer = Timer(
      missileInterval,
      onTick: _fireMissiles,
      repeat: true,
    );

    // Pattern change timer
    _patternTimer = Timer(
      _getPatternChangeInterval(),
      onTick: _changePattern,
      repeat: true,
    );

    // Special ability timer
    _specialAbilityTimer = Timer(
      _getSpecialAbilityInterval(),
      onTick: _useSpecialAbility,
      repeat: true,
    );

    // Start all timers
    _mainGunTimer.start();
    _missileTimer.start();
    _patternTimer.start();
    _specialAbilityTimer.start();
  }

  double _getMainGunInterval() {
    switch (bossType) {
      case BossType.destroyer:
        return 0.6;
      case BossType.fortress:
        return 1.0; // أبطأ لكن أقوى
      case BossType.hunter:
        return 0.4; // أسرع
      case BossType.overlord:
        return 0.3; // الأسرع
      case BossType.phantom:
        return 0.8;
    }
  }

  double _getMissileInterval() {
    switch (bossType) {
      case BossType.destroyer:
        return 2.0;
      case BossType.fortress:
        return 1.5;
      case BossType.hunter:
        return 2.5;
      case BossType.overlord:
        return 1.0;
      case BossType.phantom:
        return 3.0;
    }
  }

  double _getPatternChangeInterval() {
    switch (bossType) {
      case BossType.destroyer:
        return 4.0;
      case BossType.fortress:
        return 6.0; // أبطأ في تغيير النمط
      case BossType.hunter:
        return 2.0; // سريع التغيير
      case BossType.overlord:
        return 3.0;
      case BossType.phantom:
        return 5.0;
    }
  }

  double _getSpecialAbilityInterval() {
    switch (bossType) {
      case BossType.destroyer:
        return 8.0;
      case BossType.fortress:
        return 10.0;
      case BossType.hunter:
        return 6.0;
      case BossType.overlord:
        return 5.0;
      case BossType.phantom:
        return 7.0;
    }
  }

  void _useSpecialAbility() {
    switch (bossType) {
      case BossType.destroyer:
        _laserBeamAttack();
        break;
      case BossType.fortress:
        _activateShield();
        break;
      case BossType.hunter:
        _homingMissileBarrage();
        break;
      case BossType.overlord:
        _summonMinions();
        break;
      case BossType.phantom:
        _teleportAttack();
        break;
    }
  }

  void _laserBeamAttack() {
    // إطلاق شعاع ليزر قوي
    for (int i = 0; i < 5; i++) {
      Future.delayed(Duration(milliseconds: i * 100), () {
        if (!isRemoved) {
          final laser = BulletComponent(
            position: Vector2(position.x, position.y + size.y / 2),
            velocity: Vector2(0, 600),
            isEnemyBullet: true,
            damage: _damage ?? 25,
            bulletSprite: 'bullet_boss1.png',
          )..size = Vector2(20, 80);
          gameRef.add(laser);
        }
      });
    }
  }

  void _activateShield() {
    _isShielded = true;
    _shieldTimer = 5.0;
    _healthBar.foregroundColor = Colors.blue;
  }

  void _homingMissileBarrage() {
    Vector2? playerPosition;
    if (gameRef is SpaceShooterGame) {
      playerPosition = (gameRef as SpaceShooterGame).getPlayerPosition();
    } else if (gameRef is ChallengeGame) {
      playerPosition = (gameRef as ChallengeGame).getPlayerPosition();
    }

    if (playerPosition != null) {
      for (int i = 0; i < 6; i++) {
        Future.delayed(Duration(milliseconds: i * 200), () {
          if (!isRemoved) {
            final direction = (playerPosition! - position).normalized();
            final missile = BulletComponent(
              position: Vector2(position.x, position.y + size.y / 2),
              velocity: direction * 350,
              isEnemyBullet: true,
              damage: _damage ?? 20,
              bulletSprite: 'missile_boss2.png',
            )..size = Vector2(30, 50);
            gameRef.add(missile);
          }
        });
      }
    }
  }

  void _summonMinions() {
    // استدعاء أعداء صغار
    for (int i = 0; i < 3; i++) {
      final minionPosition = Vector2(
        position.x + (i - 1) * 100,
        position.y + 80,
      );
      // يمكن إضافة مكون عدو صغير هنا
      // أو إطلاق رصاصات متعددة كبديل
      for (int j = 0; j < 5; j++) {
        final angle = (j - 2) * 0.3;
        final direction = Vector2(math.sin(angle), math.cos(angle));
        final bullet = BulletComponent(
          position: minionPosition,
          velocity: direction * 300,
          isEnemyBullet: true,
          damage: _damage ?? 15,
          bulletSprite: 'bullet_boss3.png',
        );
        gameRef.add(bullet);
      }
    }
  }

  void _teleportAttack() {
    if (!_isTeleporting) {
      _isTeleporting = true;
      _isInvisible = true;
      _invisibilityTimer = 2.0;
      // اختفاء مؤقت
      opacity = 0.3;
      // انتقال فوري لموقع جديد
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (!isRemoved) {
          position = Vector2(
            _random.nextDouble() * (gameRef.size.x - size.x) + size.x / 2,
            _random.nextDouble() * (gameRef.size.y * 0.4) + size.y / 2,
          );
          // إطلاق رصاصات في جميع الاتجاهات
          for (int i = 0; i < 12; i++) {
            final angle = (i * math.pi / 6);
            final direction = Vector2(math.sin(angle), math.cos(angle));
            final bullet = BulletComponent(
              position: position.clone(),
              velocity: direction * 400,
              isEnemyBullet: true,
              damage: _damage ?? 18,
              bulletSprite: 'bullet_boss3.png',
            );
            gameRef.add(bullet);
          }
          Future.delayed(const Duration(milliseconds: 1000), () {
            if (!isRemoved) {
              _isInvisible = false;
              _isTeleporting = false;
              opacity = 1.0;
            }
          });
        }
      });
    }
  }

  void _fireMainGuns() {
    if (_isInvisible) return;
    _getBossTypeIndex();

    if (_pattern != null) {
      switch (_pattern) {
        case 'triple_shot':
          _fireTripleShot();
          if (_isEnraged) _fireTripleShot();
          break;
        case 'penta_shot':
          _firePentaShot();
          if (_isEnraged) _firePentaShot();
          break;
        case 'octa_shot':
          _fireOctaShot();
          if (_isEnraged) _fireOctaShot();
          break;
        default:
          _fireTripleShot();
          break;
      }
    } else {
      // Default behavior based on boss type
      switch (bossType) {
        case BossType.destroyer:
          _fireTripleShot();
          if (_isEnraged) _fireTripleShot();
          break;
        case BossType.fortress:
          _firePentaShot();
          if (_isEnraged) _firePentaShot();
          break;

        case BossType.hunter:
          _fireTargetedShot(); // إطلاق موجه نحو اللاعب
          if (_isEnraged) _fireTargetedShot();
          break;
        case BossType.overlord:
          _fireOctaShot();
          if (_isEnraged) _fireOctaShot();
          break;
        case BossType.phantom:
          _fireRandomShot(); // إطلاق عشوائي
          if (_isEnraged) _fireRandomShot();
          break;
      }
    }
  }

  void _fireTripleShot() {
    final bossTypeIndex = _getBossTypeIndex();
    final angles = [-0.2, 0.0, 0.2];
    for (final angle in angles) {
      _fireBullet(
          angle, 'bullet_boss$bossTypeIndex.png', 8 + (bossTypeIndex * 2));
    }
  }

  void _firePentaShot() {
    final bossTypeIndex = _getBossTypeIndex();
    final angles = [-0.4, -0.2, 0.0, 0.2, 0.4];
    for (final angle in angles) {
      _fireBullet(
          angle, 'bullet_boss$bossTypeIndex.png', 12 + (bossTypeIndex * 2));
    }
  }

  void _fireOctaShot() {
    final bossTypeIndex = _getBossTypeIndex();
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4);
      _fireBullet(
          angle, 'bullet_boss$bossTypeIndex.png', 15 + (bossTypeIndex * 2));
    }
  }

  void _fireTargetedShot() {
    final bossTypeIndex = _getBossTypeIndex();
    Vector2? playerPosition;
    if (gameRef is SpaceShooterGame) {
      playerPosition = (gameRef as SpaceShooterGame).getPlayerPosition();
    } else if (gameRef is ChallengeGame) {
      playerPosition = (gameRef as ChallengeGame).getPlayerPosition();
    }

    if (playerPosition != null) {
      final direction = (playerPosition - position).normalized();
      final bullet = BulletComponent(
        position: Vector2(position.x, position.y + size.y / 2),
        velocity: direction * 450,
        isEnemyBullet: true,
        damage: _damage ?? (20 + (bossTypeIndex * 3)),
        bulletSprite: 'bullet_boss$bossTypeIndex.png',
      );
      gameRef.add(bullet);
    }
  }

  void _fireRandomShot() {
    final bossTypeIndex = _getBossTypeIndex();
    final randomAngle = _random.nextDouble() * 2 * math.pi;
    final direction = Vector2(math.sin(randomAngle), math.cos(randomAngle));
    final bullet = BulletComponent(
      position: Vector2(position.x, position.y + size.y / 2),
      velocity: direction * 400,
      isEnemyBullet: true,
      damage: _damage ?? (15 + (bossTypeIndex * 2)),
      bulletSprite: 'bullet_boss$bossTypeIndex.png',
    );
    gameRef.add(bullet);
  }

  void _fireMissiles() {
    final bossTypeIndex = _getBossTypeIndex();
    final missileCount = bossTypeIndex * (_isEnraged ? 2 : 1);
    final spacing = 30.0;

    for (int i = 0; i < missileCount; i++) {
      double offset = (i - (missileCount - 1) / 2) * spacing;
      final missile = BulletComponent(
        position: Vector2(position.x + offset, position.y + size.y / 2),
        velocity: Vector2(0, 300),
        isEnemyBullet: true,
        damage: _damage ?? (_isEnraged ? 30 : 20),
        bulletSprite: 'missile_boss$bossTypeIndex.png',
      )..size = Vector2(40, 60);
      gameRef.add(missile);
    }
  }

  void _fireBullet(double angle, String bulletSprite, int damage) {
    final direction = Vector2(math.sin(angle), math.cos(angle));
    final bullet = BulletComponent(
      position: Vector2(
        position.x + direction.x * size.x / 2,
        position.y + direction.y * size.y / 2,
      ),
      velocity: direction * 400,
      isEnemyBullet: true,
      damage: _damage ?? damage,
      bulletSprite: bulletSprite,
    );
    gameRef.add(bullet);
  }

  void _changePattern() {
    // Change movement direction randomly
    final angle = _random.nextDouble() * 2 * math.pi;
    _moveDirection = Vector2(math.cos(angle), math.sin(angle) * 0.5);
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);

    // Debug log the collision
    debugPrint('Boss collision with: ${other.runtimeType}');

    // Check if collided with player bullet
    if (other is BulletComponent && !other.isEnemyBullet) {
      debugPrint('Player bullet hit boss! Damage: ${other.damage}');

      // Mark the bullet as hit and remove it
      other.removeFromParent();

      // Apply damage to the boss
      hit(other.damage);

      // Show debug message
      debugPrint('Boss health: $health');
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_isDead) return;

    // Update timers
    _mainGunTimer.update(dt);
    _missileTimer.update(dt);
    _patternTimer.update(dt);
    _specialAbilityTimer.update(dt);

    // تحديث مؤقت الاختفاء
    if (_isInvisible) {
      _invisibilityTimer -= dt;
      if (_invisibilityTimer <= 0) {
        _isInvisible = false;
        opacity = 1.0;
        _isTeleporting = false;
      }
    }

    // تحديث مؤقت الدرع
    if (_isShielded) {
      _shieldTimer -= dt;
      if (_shieldTimer <= 0) {
        _isShielded = false;
        _healthBar.foregroundColor = _getHealthBarColor();
      }
    }

    // تحديث المراحل بناءً على الصحة
    _updatePhase();

    // Move the boss based on type and phase
    _updateMovement(dt);

    // Keep boss within screen bounds
    position.x = position.x.clamp(size.x / 2, gameRef.size.x - size.x / 2);
    position.y = position.y.clamp(size.y / 2, gameRef.size.y / 3);

    // Change direction if hitting screen bounds
    if (position.x <= size.x / 2 || position.x >= gameRef.size.x - size.x / 2) {
      _moveDirection.x *= -1;
    }
    if (position.y <= size.y / 2 || position.y >= gameRef.size.y / 3) {
      _moveDirection.y *= -1;
    }
  }

  void _updatePhase() {
    final healthPercentage = health / maxHealth;

    if (healthPercentage > 0.66 && _phase != 1) {
      _phase = 1;
      _onPhaseChange();
    } else if (healthPercentage > 0.33 &&
        healthPercentage <= 0.66 &&
        _phase != 2) {
      _phase = 2;
      _onPhaseChange();
    } else if (healthPercentage <= 0.33 && _phase != 3) {
      _phase = 3;
      _onPhaseChange();
    }
  }

  void _onPhaseChange() {
    // تغيير سلوك البوس حسب المرحلة
    switch (_phase) {
      case 1:
        // المرحلة الأولى - سلوك عادي
        break;
      case 2:
        // المرحلة الثانية - أكثر عدوانية
        _mainGunTimer.stop();
        _mainGunTimer = Timer(
          _getMainGunInterval() * 0.7, // أسرع بـ 30%
          onTick: _fireMainGuns,
          repeat: true,
        );
        _mainGunTimer.start();

        // إظهار رسالة تحذير
        _showPhaseMessage('المرحلة الثانية!');
        break;
      case 3:
        // المرحلة الثالثة - أقصى عدوانية
        _mainGunTimer.stop();
        _missileTimer.stop();

        _mainGunTimer = Timer(
          _getMainGunInterval() * 0.5, // أسرع بـ 50%
          onTick: _fireMainGuns,
          repeat: true,
        );

        _missileTimer = Timer(
          _getMissileInterval() * 0.6, // أسرع بـ 40%
          onTick: _fireMissiles,
          repeat: true,
        );

        _mainGunTimer.start();
        _missileTimer.start();

        // إظهار رسالة تحذير
        _showPhaseMessage('المرحلة الأخيرة!');
        break;
    }
  }

  void _showPhaseMessage(String message) {
    final phaseText = TextComponent(
      text: message,
      position: Vector2(gameRef.size.x / 2, gameRef.size.y / 2),
      anchor: Anchor.center,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.red,
          fontSize: 36,
          fontFamily: 'Audiowide',
          shadows: [
            Shadow(
              offset: Offset(2, 2),
              color: Colors.black,
              blurRadius: 4,
            ),
          ],
        ),
      ),
    );

    gameRef.add(phaseText);

    // إزالة النص بعد 3 ثوان
    Future.delayed(const Duration(seconds: 3), () {
      if (!phaseText.isRemoved) {
        phaseText.removeFromParent();
      }
    });
  }

  void _updateMovement(double dt) {
    double speedMultiplier = 1.0;

    // تعديل السرعة حسب نوع البوس والمرحلة
    switch (bossType) {
      case BossType.destroyer:
        speedMultiplier = 1.0;
        break;
      case BossType.fortress:
        speedMultiplier = 0.6; // بطيء
        break;
      case BossType.hunter:
        speedMultiplier = 1.5; // سريع
        break;
      case BossType.overlord:
        speedMultiplier = 0.8;
        break;
      case BossType.phantom:
        speedMultiplier = _isInvisible ? 0.3 : 1.2;
        break;
    }

    // زيادة السرعة في المراحل المتقدمة
    speedMultiplier *= (1.0 + (_phase - 1) * 0.3);

    // حركة خاصة للصياد - يتتبع اللاعب
    if (bossType == BossType.hunter && _targetPosition == null) {
      Vector2? playerPosition;
      if (gameRef is SpaceShooterGame) {
        playerPosition = (gameRef as SpaceShooterGame).getPlayerPosition();
      } else if (gameRef is ChallengeGame) {
        playerPosition = (gameRef as ChallengeGame).getPlayerPosition();
      }

      if (playerPosition != null) {
        _targetPosition = Vector2(playerPosition.x, position.y);
        _moveDirection = (_targetPosition! - position).normalized();
      }
    }

    // إعادة تعيين الهدف إذا وصل إليه
    if (_targetPosition != null && (position - _targetPosition!).length < 50) {
      _targetPosition = null;
    }

    // تطبيق الحركة
    position += _moveDirection * baseSpeed * speedMultiplier * dt;
  }

  void hit(int damage) {
    // تجاهل الضرر إذا كان البوس محمي بدرع
    if (_isShielded) {
      // إظهار تأثير ارتداد الدرع
      flash(Colors.blue);
      return;
    }

    // تقليل الضرر إذا كان البوس غير مرئي
    if (_isInvisible) {
      damage = (damage * 0.5).round();
    }

    health -= damage;

    // Update health bar
    _healthBar.updateHealth(health);

    if (!_isEnraged && health <= (maxHealth * _enrageThreshold)) {
      _isEnraged = true;
      _onEnrage();
    }

    if (health <= 0 && !_isDead) {
      _die();
    } else {
      flash(Colors.red);
    }
  }

  void _onEnrage() {
    _mainGunTimer.stop();
    _missileTimer.stop();
    _patternTimer.stop();

    _mainGunTimer = Timer(
      (_mainGunTimer.limit / 2),
      onTick: _fireMainGuns,
      repeat: true,
    );

    _missileTimer = Timer(
      (_missileTimer.limit / 2),
      onTick: _fireMissiles,
      repeat: true,
    );

    _patternTimer = Timer(
      (_patternTimer.limit / 2),
      onTick: _changePattern,
      repeat: true,
    );

    _mainGunTimer.start();
    _missileTimer.start();
    _patternTimer.start();

    // Change health bar color to indicate enraged state
    _healthBar.foregroundColor = Colors.orange;

    gameRef.add(
      TextComponent(
        text: 'غضب الزعيم!',
        position: Vector2(gameRef.size.x / 2, gameRef.size.y / 3),
        anchor: Anchor.center,
        textRenderer: TextPaint(
          style: const TextStyle(
            color: Colors.red,
            fontSize: 32,
            fontFamily: 'Cairo',
            shadows: [
              Shadow(
                offset: Offset(2, 2),
                color: Colors.black,
                blurRadius: 4,
              ),
            ],
          ),
        ),
      )..add(
          ScaleEffect.by(
            Vector2.all(1.5),
            EffectController(
              duration: 0.5,
              reverseDuration: 0.5,
              infinite: false,
            ),
          ),
        ),
    );
  }

  void _die() {
    _isDead = true;

    // Añadir múltiples efectos de explosión
    for (int i = 0; i < 5; i++) {
      final offset = Vector2(
        _random.nextDouble() * size.x - size.x / 2,
        _random.nextDouble() * size.y - size.y / 2,
      );

      gameRef.add(
        ExplosionComponent(
          position: position + offset,
          size: NotifyingVector2.all(100 + _random.nextDouble() * 100),
        ),
      );

      // Añadir retraso entre explosiones
      Future.delayed(Duration(milliseconds: i * 200), () {
        if (!isRemoved) {
          gameRef.add(
            ExplosionComponent(
              position: position +
                  Vector2(
                    _random.nextDouble() * size.x - size.x / 2,
                    _random.nextDouble() * size.y - size.y / 2,
                  ),
              size: NotifyingVector2.all(150),
            ),
          );
        }
      });
    }

    // Añadir recompensa de gemas a través de GameManager
    final gameManager = Get.find<GameManager>();
    gameManager.addGems(gemReward);

    // Añadir puntuación a través de GameManager
    // Esto es importante: añadimos puntos al juego actual, no solo al GameManager
    if (gameRef is SpaceShooterGame) {
      (gameRef as SpaceShooterGame).addScore(scoreValue);
    }

    // Mostrar mensaje de victoria con efectos especiales
    final victoryText = TextComponent(
      text: 'لقد ربحت!',
      position: Vector2(gameRef.size.x / 2, gameRef.size.y / 2),
      anchor: Anchor.center,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 48,
          fontFamily: 'Audiowide',
          shadows: [
            Shadow(
              offset: Offset(2, 2),
              color: Colors.black,
              blurRadius: 4,
            ),
          ],
        ),
      ),
    );

    gameRef.add(victoryText);

    // Añadir animación de escala al texto
    victoryText.scale = Vector2.all(0.1);
    victoryText.add(
      ScaleEffect.to(
        Vector2.all(1.0),
        EffectController(
          duration: 0.5,
          curve: Curves.elasticOut,
        ),
      ),
    );

    // Activar secuencia de victoria
    if (gameRef is SpaceShooterGame) {
      // NO llamamos a triggerVictory aquí, ya que eso podría causar un avance automático

      // En su lugar، solo mostramos эффектات فيسuales ودعنا اللاعب يلعب
      // حتى يجمع نقاط كافية للمرحلة التالية

      // Añadir puntos adicionales por derrotار ال jefe
      (gameRef as SpaceShooterGame).addScore(scoreValue);

      // إعلام نظام الإنجازات بأن زعيمًا قد قُتل
      (gameRef as SpaceShooterGame).onBossKilled();
    } else if (gameRef is ChallengeGame) {
      (gameRef as ChallengeGame).triggerVictory();
    }

    // Añadir explosión final grande antes de eliminar
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!isRemoved) {
        gameRef.add(
          ExplosionComponent(
            position: position,
            size: NotifyingVector2.all(300),
          ),
        );
        // Eliminar el jefe
        removeFromParent();
      }
    });
  }

  BossType _calculateBossType() {
    final playerController = Get.find<PlayerController>();
    final level = playerController.player.value.level;
    // تحديد نوع البوس بناءً على المستوى
    // كل 3 مستويات = بوس جديد، مع تكرار الأنواع
    final typeIndex = ((level - 1) ~/ 3) % 5; // 5 أنواع من البوسات

    switch (typeIndex) {
      case 0:
        return BossType.destroyer; // المستويات 1-3, 16-18, إلخ
      case 1:
        return BossType.fortress; // المستويات 4-6, 19-21, إلخ
      case 2:
        return BossType.hunter; // المستويات 7-9, 22-24, إلخ
      case 3:
        return BossType.overlord; // المستويات 10-12, 25-27, إلخ
      case 4:
        return BossType.phantom; // المستويات 13-15, 28-30, إلخ
      default:
        return BossType.destroyer;
    }
  }

  // يمكن أيضاً إضافة دالة للحصول على نوع البوس بناءً على مستوى محدد
  static BossType getBossTypeForLevel(int level) {
    final typeIndex = ((level - 1) ~/ 3) % 5;

    switch (typeIndex) {
      case 0:
        return BossType.destroyer;
      case 1:
        return BossType.fortress;
      case 2:
        return BossType.hunter;
      case 3:
        return BossType.overlord;
      case 4:
        return BossType.phantom;
      default:
        return BossType.destroyer;
    }
  }

  // دالة للحصول على اسم البوس للعرض
  String getBossName() {
    switch (bossType) {
      case BossType.destroyer:
        return 'المدمر';
      case BossType.fortress:
        return 'القلعة';
      case BossType.hunter:
        return 'الصياد';
      case BossType.overlord:
        return 'السيد الأعلى';
      case BossType.phantom:
        return 'الشبح';
    }
  }

  // دالة للحصول على وصف البوس
  String getBossDescription() {
    switch (bossType) {
      case BossType.destroyer:
        return 'بوس قوي بهجمات متوازنة';
      case BossType.fortress:
        return 'بوس دفاعي بدرع قوي';
      case BossType.hunter:
        return 'بوس سريع يتتبع اللاعب';
      case BossType.overlord:
        return 'بوس قوي جداً بهجمات متعددة';
      case BossType.phantom:
        return 'بوس غامض يختفي ويظهر';
    }
  }

  int _calculateHealth() {
    final playerController = Get.find<PlayerController>();
    final level = playerController.player.value.level;
    final bossTypeIndex = _getBossTypeIndex();
    final baseHealthMultiplier = 1.5;

    return (baseHealth * baseHealthMultiplier +
            (level * 200) +
            (bossTypeIndex * 800))
        .toInt();
  }

  void flash(Color color) {
    final originalColor = paint.color;
    paint.color = color;
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!isRemoved) {
        paint.color = originalColor;
      }
    });
  }

  @override
  void render(Canvas canvas) {
    // رسم الدرع إذا كان نشطاً
    if (_isShielded) {
      final shieldPaint = Paint()
        ..color = Colors.blue.withOpacity(0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;

      canvas.drawCircle(
        Offset(size.x / 2, size.y / 2),
        size.x / 2 + 15,
        shieldPaint,
      );
    }

    super.render(canvas);
  }
}
