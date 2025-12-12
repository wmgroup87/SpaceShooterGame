import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/managers/audio_manager.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';
import '../space_shooter_game.dart';
import '../challenge_game.dart';
import 'bullet_component.dart';
import 'explosion_component.dart';
import 'player_component.dart';

enum EnemyType {
  basic,
  bomber,
  shooter,
  elite,
  commander,
  healer,
  shielder,
  splitter,
  teleporter,
  fast, // نوع جديد: عدو سريع
  tank, // نوع جديد: عدو دبابة
  smartBomber, // نوع جديد: قاذف قنابل ذكي
}

class EnemyComponent extends SpriteComponent
    with HasGameRef, CollisionCallbacks {
  final double _baseSpeed = 200;
  int health;
  final int scoreValue;
  final math.Random _random = math.Random();
  late Vector2 _direction;
  double _shootTimer = 0;
  final double _shootInterval;
  final List<Vector2> _engineParticles = [];
  double _engineParticleTimer = 0;
  final EnemyType type;
  double _specialAbilityTimer = 0;
  bool _isShielded = false;
  double _shieldTimer = 0;
  double _movementTimer = 0; // للأنماط الحركية المعقدة

  EnemyComponent({
    required Vector2 position,
    this.type = EnemyType.basic,
  })  : health = _getHealthForType(type),
        scoreValue = _getScoreForType(type),
        _shootInterval = _getShootIntervalForType(type),
        super(
          position: position,
          size: _getSizeForType(type),
          anchor: Anchor.center,
        ) {
    debugPrint('Creating enemy of type: $type');
    debugPrint('Initial health: $health');
    debugPrint('Size: $size');
    _initializeEngineParticles();
    _direction = _getInitialDirection();
  }

  static int _getHealthForType(EnemyType type) {
    switch (type) {
      case EnemyType.basic:
        return 2;
      case EnemyType.bomber:
        return 3;
      case EnemyType.shooter:
        return 2;
      case EnemyType.elite:
        return 5;
      case EnemyType.commander:
        return 8;
      case EnemyType.healer:
        return 2;
      case EnemyType.shielder:
        return 4;
      case EnemyType.splitter:
        return 3;
      case EnemyType.teleporter:
        return 2;
      case EnemyType.fast:
        return 1; // صحة قليلة لكن سريع
      case EnemyType.tank:
        return 12; // صحة عالية جداً
      case EnemyType.smartBomber:
        return 4; // صحة متوسطة
    }
  }

  static int _getScoreForType(EnemyType type) {
    switch (type) {
      case EnemyType.basic:
        return 1;
      case EnemyType.bomber:
        return 2;
      case EnemyType.shooter:
        return 2;
      case EnemyType.elite:
        return 3;
      case EnemyType.commander:
        return 5;
      case EnemyType.healer:
        return 2;
      case EnemyType.shielder:
        return 3;
      case EnemyType.splitter:
        return 2;
      case EnemyType.teleporter:
        return 2;
      case EnemyType.fast:
        return 3; // نقاط أعلى لصعوبة إصابته
      case EnemyType.tank:
        return 5; // نقاط أعلى لصعوبة تدميره
      case EnemyType.smartBomber:
        return 4; // نقاط أعلى لخطورته
    }
  }

  static double _getShootIntervalForType(EnemyType type) {
    switch (type) {
      case EnemyType.basic:
        return 1.0;
      case EnemyType.bomber:
        return 2.0;
      case EnemyType.shooter:
        return 1.0;
      case EnemyType.elite:
        return 1.5;
      case EnemyType.commander:
        return 1.0;
      case EnemyType.healer:
        return 2.0;
      case EnemyType.shielder:
        return 2.0;
      case EnemyType.splitter:
        return 2.0;
      case EnemyType.teleporter:
        return 2.0;
      case EnemyType.fast:
        return 1.5; // يطلق بشكل متوسط
      case EnemyType.tank:
        return 3.0; // يطلق ببطء لكن بقوة
      case EnemyType.smartBomber:
        return 1.2; // يطلق بشكل متكرر
    }
  }

  static Vector2 _getSizeForType(EnemyType type) {
    switch (type) {
      case EnemyType.basic:
        return Vector2(50, 50);
      case EnemyType.bomber:
        return Vector2(60, 60);
      case EnemyType.shooter:
        return Vector2(65, 65);
      case EnemyType.elite:
        return Vector2(70, 70);
      case EnemyType.commander:
        return Vector2(80, 80);
      case EnemyType.healer:
        return Vector2(50, 50);
      case EnemyType.shielder:
        return Vector2(60, 60);
      case EnemyType.splitter:
        return Vector2(55, 55);
      case EnemyType.teleporter:
        return Vector2(50, 50);
      case EnemyType.fast:
        return Vector2(45, 45); // حجم أصغر ليكون أصعب في الإصابة
      case EnemyType.tank:
        return Vector2(85, 85); // حجم أكبر ليعكس قوته
      case EnemyType.smartBomber:
        return Vector2(65, 65); // حجم متوسط
    }
  }

  void _initializeEngineParticles() {
    for (int i = 0; i < 5; i++) {
      _engineParticles.add(Vector2(
        (_random.nextDouble() - 0.5) * 10,
        size.y / 2 + _random.nextDouble() * 10,
      ));
    }
  }

  Vector2 _getInitialDirection() {
    switch (type) {
      case EnemyType.basic:
        return Vector2(0, 1);
      case EnemyType.bomber:
        return Vector2(_random.nextDouble() - 0.5, 1).normalized();
      case EnemyType.shooter:
        return Vector2(0, 0.5);
      case EnemyType.elite:
        return Vector2(_random.nextDouble() - 0.5, 0.7).normalized();
      case EnemyType.commander:
        return Vector2(0, 0.3);
      case EnemyType.healer:
        return Vector2(_random.nextDouble() - 0.5, 0.4).normalized();
      case EnemyType.shielder:
        return Vector2(0, 0.5);
      case EnemyType.splitter:
        return Vector2(_random.nextDouble() - 0.5, 0.6).normalized();
      case EnemyType.teleporter:
        return Vector2(0, 0.5);
      case EnemyType.fast:
        return Vector2(_random.nextDouble() - 0.5, 1).normalized();
      case EnemyType.tank:
        return Vector2(0, 0.3); // بطيء جداً
      case EnemyType.smartBomber:
        return Vector2(0, 0.5);
    }
  }

  @override
  Future<void> onLoad() async {
    try {
      debugPrint('Loading enemy sprite for type: $type');
      final spritePath = _getSpriteForType(type);
      debugPrint('Loading sprite from path: $spritePath');
      sprite = await gameRef.loadSprite(spritePath);
      debugPrint('Successfully loaded enemy sprite');

      // Add hitbox for collision detection
      final hitbox = RectangleHitbox(
        size: Vector2(size.x * 0.8, size.y * 0.8),
        position: Vector2(size.x * 0.1, size.y * 0.1),
        anchor: Anchor.topLeft,
      );
      hitbox.collisionType = CollisionType.active;
      add(hitbox);
      debugPrint('Added hitbox to enemy');

      // تطبيق مضاعف صحة البوس من Remote Config
      final updateManager = Get.find<FirebaseUpdateManager>();
      final healthMultiplier = updateManager.getBossHealthMultiplier();

      // تطبيق المضاعف على صحة العدو
      health = (health * healthMultiplier).round();

      await super.onLoad();
    } catch (e) {
      debugPrint('Error in enemy onLoad: $e');
      rethrow;
    }
  }

  String _getSpriteForType(EnemyType type) {
    switch (type) {
      case EnemyType.basic:
        return 'enemy.png';
      case EnemyType.bomber:
        return 'enemy_bomber.png';
      case EnemyType.shooter:
        return 'enemy_shooter.png';
      case EnemyType.elite:
        return 'enemy_elite.png';
      case EnemyType.commander:
        return 'enemy_commander.png';
      case EnemyType.healer:
        return 'enemy_healer.png';
      case EnemyType.shielder:
        return 'enemy_shielder.png';
      case EnemyType.splitter:
        return 'enemy_splitter.png';
      case EnemyType.teleporter:
        return 'enemy_teleporter.png';
      case EnemyType.fast:
        return 'enemy_fast.png';
      case EnemyType.tank:
        return 'enemy_tank.png';
      case EnemyType.smartBomber:
        return 'enemy_smartbomber.png';
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (position.y > gameRef.size.y + 100) {
      debugPrint('Enemy moved off screen, removing');
      removeFromParent();
      return;
    }

    _updateMovement(dt);
    _updateShooting(dt);
    _updateSpecialAbilities(dt);
    _updateEngineParticles(dt);
  }

  void _updateMovement(double dt) {
    try {
      _movementTimer += dt;

      switch (type) {
        case EnemyType.basic:
          position += _direction * _baseSpeed * dt;
          break;
        case EnemyType.bomber:
          position += _direction * _baseSpeed * 1.2 * dt;
          if (position.y > gameRef.size.y * 0.7) {
            _direction.y = -0.5;
            _direction.x = (_random.nextDouble() - 0.5) * 0.5;
          }
          break;
        case EnemyType.shooter:
          position += _direction * _baseSpeed * 0.7 * dt;
          if (position.y > gameRef.size.y * 0.3) {
            _direction.y = 0;
            _direction.x = (_random.nextDouble() - 0.5) * 0.3;
          }
          break;
        case EnemyType.elite:
          position += _direction * _baseSpeed * 1.5 * dt;
          if (position.x < 0 || position.x > gameRef.size.x) {
            _direction.x *= -1;
          }
          if (position.y > gameRef.size.y * 0.5) {
            _direction.y = -0.3;
          }
          break;
        case EnemyType.commander:
          position += _direction * _baseSpeed * 0.5 * dt;
          if (position.y > gameRef.size.y * 0.2) {
            _direction.y = 0;
            _direction.x = (_random.nextDouble() - 0.5) * 0.2;
          }
          break;
        case EnemyType.healer:
          position += _direction * _baseSpeed * 0.7 * dt;
          if (position.y > gameRef.size.y * 0.4) {
            _direction.y = 0;
            _direction.x = (_random.nextDouble() - 0.5) * 0.4;
          }
          break;
        case EnemyType.shielder:
          position += _direction * _baseSpeed * 0.9 * dt;
          if (position.y > gameRef.size.y * 0.3) {
            _direction.y = 0;
            _direction.x = (_random.nextDouble() - 0.5) * 0.3;
          }
          break;
        case EnemyType.splitter:
          position += _direction * _baseSpeed * 1.1 * dt;
          if (position.y > gameRef.size.y * 0.5) {
            _direction.y = -0.3;
            _direction.x = (_random.nextDouble() - 0.5) * 0.4;
          }
          break;
        case EnemyType.teleporter:
          position += _direction * _baseSpeed * dt;
          if (position.y > gameRef.size.y * 0.6) {
            _teleport();
          }
          break;

        // حركة الأعداء الجدد
        case EnemyType.fast:
          // حركة متعرجة وسريعة
          position += _direction * _baseSpeed * 2.0 * dt;

          break;
        case EnemyType.tank:
          // حركة بطيئة جداً
          position += _direction * _baseSpeed * 0.3 * dt;

          break;
        case EnemyType.smartBomber:
          // حركة متعرجة مع تغييرات عشوائية
          position += _direction * _baseSpeed * 1.5 * dt;
          if (_movementTimer > 2.0) {
            _direction = _getInitialDirection();
            _movementTimer = 0;
          }

          break;
      }

      // التأكد من بقاء العدو ضمن حدود الشاشة أفقياً
      position.x = position.x.clamp(0, gameRef.size.x);

      debugPrint('Enemy position updated - Type: $type, Position: $position');
    } catch (e) {
      debugPrint('Error in enemy movement: $e');
    }
  }

  void _updateShooting(double dt) {
    _shootTimer -= dt;
    if (_shootTimer <= 0) {
      _shoot();
      _shootTimer = _shootInterval;
    }
  }

  void _updateSpecialAbilities(double dt) {
    _specialAbilityTimer -= dt;
    if (_specialAbilityTimer <= 0) {
      _useSpecialAbility();
      _specialAbilityTimer = _getSpecialAbilityInterval();
    }

    if (_isShielded) {
      _shieldTimer -= dt;
      if (_shieldTimer <= 0) {
        _isShielded = false;
      }
    }
  }

  double _getSpecialAbilityInterval() {
    switch (type) {
      case EnemyType.healer:
        return 5.0;
      case EnemyType.shielder:
        return 8.0;
      case EnemyType.teleporter:
        return 4.0;
      default:
        return 0.0;
    }
  }

  void _useSpecialAbility() {
    switch (type) {
      case EnemyType.healer:
        _healNearbyEnemies();
        break;
      case EnemyType.shielder:
        _activateShield();
        break;
      case EnemyType.teleporter:
        _teleport();
        break;
      default:
        break;
    }
  }

  void _healNearbyEnemies() {
    final nearbyEnemies = gameRef.children.whereType<EnemyComponent>();
    for (final enemy in nearbyEnemies) {
      if (enemy != this && (enemy.position - position).length < 200) {
        enemy.health++;
      }
    }
  }

  void _activateShield() {
    _isShielded = true;
    _shieldTimer = 3.0;
  }

  void _teleport() {
    position = Vector2(
      _random.nextDouble() * gameRef.size.x,
      _random.nextDouble() * (gameRef.size.y * 0.5),
    );
  }

  void _updateEngineParticles(double dt) {
    _engineParticleTimer -= dt;
    if (_engineParticleTimer <= 0) {
      _engineParticleTimer = 0.1;
      for (final particle in _engineParticles) {
        particle.y += 5;
        if (particle.y > size.y / 2 + 20) {
          particle.y = size.y / 2;
          particle.x = (_random.nextDouble() - 0.5) * 10;
        }
      }
    }
  }

  void _shoot() {
    switch (type) {
      case EnemyType.basic:
        _shootBasic();
        break;
      case EnemyType.bomber:
        _shootBomber();
        break;
      case EnemyType.shooter:
        _shootShooter();
        break;
      case EnemyType.elite:
        _shootElite();
        break;
      case EnemyType.commander:
        _shootCommander();
        break;
      default:
        _shootBasic();
        break;
    }
  }

  void _shootBasic() {
    final bullet = BulletComponent(
      position: Vector2(position.x, position.y + size.y / 2),
      direction: Vector2(0, 1),
      isEnemyBullet: true,
    );
    gameRef.add(bullet);
  }

  void _shootBomber() {
    for (int i = -1; i <= 1; i++) {
      final bullet = BulletComponent(
        position: Vector2(position.x, position.y + size.y / 2),
        direction: Vector2(i * 0.2, 1).normalized(),
        isEnemyBullet: true,
      );
      gameRef.add(bullet);
    }
  }

  void _shootShooter() {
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
        direction: direction,
        isEnemyBullet: true,
      );
      gameRef.add(bullet);
    }
  }

  void _shootElite() {
    for (int i = 0; i < 3; i++) {
      final angle = (i - 1) * 0.3;
      final direction = Vector2(math.sin(angle), math.cos(angle));
      final bullet = BulletComponent(
        position: Vector2(position.x, position.y + size.y / 2),
        direction: direction,
        isEnemyBullet: true,
      );
      gameRef.add(bullet);
    }
  }

  void _shootCommander() {
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4);
      final direction = Vector2(math.sin(angle), math.cos(angle));
      final bullet = BulletComponent(
        position: Vector2(position.x, position.y + size.y / 2),
        direction: direction,
        isEnemyBullet: true,
      );
      gameRef.add(bullet);
    }
  }

  @override
  void render(Canvas canvas) {
    if (_isShielded) {
      final shieldPaint = Paint()
        ..color = Colors.blue.withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawCircle(
          Offset(size.x / 2, size.y / 2), size.x / 2 + 10, shieldPaint);
    }

    final glowPaint = Paint()
      ..color = _getGlowColor()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2, glowPaint);

    final particlePaint = Paint()..color = _getEngineColor();
    for (final particle in _engineParticles) {
      canvas.drawCircle(
        Offset(size.x / 2 + particle.x, particle.y),
        1.5,
        particlePaint,
      );
    }

    super.render(canvas);
  }

  Color _getGlowColor() {
    switch (type) {
      case EnemyType.basic:
        return Colors.red.withOpacity(0.3);
      case EnemyType.bomber:
        return Colors.orange.withOpacity(0.3);
      case EnemyType.shooter:
        return Colors.yellow.withOpacity(0.3);
      case EnemyType.elite:
        return Colors.purple.withOpacity(0.3);
      case EnemyType.commander:
        return Colors.cyan.withOpacity(0.3);
      case EnemyType.healer:
        return Colors.green.withOpacity(0.3);
      case EnemyType.shielder:
        return Colors.blue.withOpacity(0.3);
      case EnemyType.splitter:
        return Colors.pink.withOpacity(0.3);
      case EnemyType.teleporter:
        return Colors.indigo.withOpacity(0.3);
      case EnemyType.fast:
        return Colors.deepOrangeAccent.withOpacity(0.3);

      case EnemyType.tank:
        return Colors.red.withOpacity(0.3);

      case EnemyType.smartBomber:
        return Colors.blue.withOpacity(0.3);
    }
  }

  Color _getEngineColor() {
    switch (type) {
      case EnemyType.basic:
        return Colors.red;
      case EnemyType.bomber:
        return Colors.orange;
      case EnemyType.shooter:
        return Colors.yellow;
      case EnemyType.elite:
        return Colors.purple;
      case EnemyType.commander:
        return Colors.cyan;
      case EnemyType.healer:
        return Colors.green;
      case EnemyType.shielder:
        return Colors.blue;
      case EnemyType.splitter:
        return Colors.pink;
      case EnemyType.teleporter:
        return Colors.indigo;
      case EnemyType.fast:
        return Colors.deepOrangeAccent;
      case EnemyType.tank:
        return Colors.pink;
      case EnemyType.smartBomber:
        return Colors.purpleAccent;
    }
  }

  void hit() {
    if (_isShielded) return;

    health--;
    if (health <= 0) {
      if (!isRemoved) {
        // Only process death if not already removed
        _onDeath();
      }
    } else {
      flash(Colors.red);
    }
  }

  void _onDeath() {
    if (isRemoved) return; // Prevent multiple death processing

    // Mark as removed first to prevent multiple triggers
    removeFromParent();

    // Play explosion sound
    Get.find<AudioManager>().playExplosion();

    // Add explosion effect
    if (gameRef.children.isNotEmpty) {
      try {
        final explosion = ExplosionComponent(
          position: position.clone(),
          size: size.clone(),
        );
        gameRef.add(explosion);
      } catch (e) {
        debugPrint('Error adding explosion: $e');
      }
    }

    // Add score and notify achievements
    if (gameRef is SpaceShooterGame) {
      final game = gameRef as SpaceShooterGame;
      game.addScore(scoreValue);
      game.onEnemyDestroyed(); // إعلام نظام الإنجازات
    }

    // Handle splitter logic if needed
    if (type == EnemyType.splitter) {
      _splitIntoSmallerEnemies();
    }
  }

  void _splitIntoSmallerEnemies() {
    for (int i = 0; i < 2; i++) {
      final offset = Vector2(
        (_random.nextDouble() - 0.5) * 50,
        (_random.nextDouble() - 0.5) * 50,
      );
      final smallerEnemy = EnemyComponent(
        position: position + offset,
        type: EnemyType.basic,
      );
      gameRef.add(smallerEnemy);
    }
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
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);

    if (isRemoved) return; // Skip if already removed

    if (other is BulletComponent && !other.isEnemyBullet) {
      hit();
      other.removeFromParent();
    } else if (other is PlayerComponent) {
      other.takeDamage(20);
      hit();
    }
  }
}
