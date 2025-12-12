import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:space_shooter_game/game/challenge_game.dart';
import 'package:space_shooter_game/game/components/bullet_component.dart';
import 'package:space_shooter_game/game/components/explosion_component.dart';
import 'package:flame/src/game/notifying_vector2.dart';

class ChallengeBossComponent extends SpriteComponent
    with HasGameRef<ChallengeGame>, CollisionCallbacks {
  final Map<String, dynamic> bossData;
  late int health;
  late int _maxHealth;
  late Timer _mainGunTimer;
  late Timer _missileTimer;
  late Timer _specialAttackTimer;
  final _random = math.Random();
  bool _isDead = false;
  bool _isEnraged = false;
  final double _enrageThreshold = 0.3;
  final Vector2 _moveDirection = Vector2(1, 0);

  ChallengeBossComponent({
    required this.bossData,
  }) : super(
          size: Vector2(180, 180),
          anchor: Anchor.center,
        ) {
    health = bossData['health'] as int;
    _maxHealth = health;
    debugPrint('Boss initialized with health: $health');
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    try {
      // Load boss sprite
      final spritePath = bossData['sprite'] as String? ?? 'boss_fire.png';
      debugPrint('Loading boss sprite: $spritePath');
      sprite = await gameRef.loadSprite(spritePath);

      // Add debug info
      debugPrint('Boss properties:');
      debugPrint('- Health: ${bossData['health']}');
      debugPrint('- Move Speed: ${bossData['moveSpeed']}');
      debugPrint('- Attack Speed: ${bossData['attackSpeed']}');
      debugPrint('- Bullet Damage: ${bossData['bulletDamage']}');
      debugPrint('- Missile Damage: ${bossData['missileDamage']}');
    } catch (e) {
      debugPrint('Error loading boss sprite: $e');
      sprite = await gameRef.loadSprite('big_enemy1.png');
    }

    // Add hitbox with proper size
    add(RectangleHitbox(
      size: Vector2(size.x * 0.8, size.y * 0.8),
      position: Vector2(size.x * 0.1, size.y * 0.1),
      anchor: Anchor.topLeft,
    )..collisionType = CollisionType.active);

    // Initialize attack patterns
    _initializeTimers();

    // Set initial position
    position = Vector2(
      gameRef.size.x / 2,
      size.y / 2 + 50,
    );
  }

  void _initializeTimers() {
    _mainGunTimer = Timer(
      bossData['attackSpeed'] as double,
      onTick: _fireMainGuns,
      repeat: true,
    );

    _missileTimer = Timer(
      bossData['missileSpeed'] as double,
      onTick: _fireMissiles,
      repeat: true,
    );

    _specialAttackTimer = Timer(
      bossData['specialAttackSpeed'] as double,
      onTick: _useSpecialAttack,
      repeat: true,
    );

    _mainGunTimer.start();
    _missileTimer.start();
    _specialAttackTimer.start();
  }

  void _fireMainGuns() {
    final pattern = bossData['attackPattern'] as String;
    final bulletSprite = bossData['bulletSprite'] as String;
    final bulletDamage = _isEnraged
        ? (bossData['bulletDamage'] as int) * 1.5
        : bossData['bulletDamage'] as int;

    switch (pattern) {
      case 'circle':
        _fireCirclePattern(bulletSprite, bulletDamage.toInt());
        break;
      case 'spiral':
        _fireSpiralPattern(bulletSprite, bulletDamage.toInt());
        break;
      case 'wave':
        _fireWavePattern(bulletSprite, bulletDamage.toInt());
        break;
      default:
        _fireDefaultPattern(bulletSprite, bulletDamage.toInt());
    }
  }

  void _fireCirclePattern(String bulletSprite, int damage) {
    final bulletCount = _isEnraged ? 16 : 8;
    for (int i = 0; i < bulletCount; i++) {
      final angle = (2 * math.pi * i) / bulletCount;
      final direction = Vector2(math.cos(angle), math.sin(angle));
      _fireBullet(direction, bulletSprite, damage);
    }
  }

  void _fireSpiralPattern(String bulletSprite, int damage) {
    final time = _mainGunTimer.progress;
    final angle = time * 2 * math.pi;
    final direction = Vector2(math.cos(angle), math.sin(angle));
    _fireBullet(direction, bulletSprite, damage);
    if (_isEnraged) {
      final oppositeDirection = Vector2(-math.cos(angle), -math.sin(angle));
      _fireBullet(oppositeDirection, bulletSprite, damage);
    }
  }

  void _fireWavePattern(String bulletSprite, int damage) {
    final time = _mainGunTimer.progress;
    final baseAngle = math.sin(time * 5) * math.pi / 4;
    final directions = _isEnraged ? [-0.5, 0, 0.5] : [-0.25, 0.25];

    for (final offset in directions) {
      final angle = baseAngle + offset;
      final direction = Vector2(math.cos(angle), math.sin(angle));
      _fireBullet(direction, bulletSprite, damage);
    }
  }

  void _fireDefaultPattern(String bulletSprite, int damage) {
    final directions = _isEnraged
        ? [Vector2(0, 1), Vector2(-0.5, 1), Vector2(0.5, 1)]
        : [Vector2(0, 1)];

    for (final direction in directions) {
      _fireBullet(direction.normalized(), bulletSprite, damage);
    }
  }

  void _fireBullet(Vector2 direction, String sprite, int damage) {
    final bulletSpeed = (bossData['bulletSpeed'] as num?)?.toDouble() ?? 400.0;
    final bullet = BulletComponent(
      position: position + direction * 50,
      velocity: direction * bulletSpeed,
      isEnemyBullet: true,
      damage: damage,
      bulletSprite: sprite,
    );
    gameRef.add(bullet);
    debugPrint('Fired bullet with damage: $damage, speed: $bulletSpeed');
  }

  void _fireMissiles() {
    final missileCount = _isEnraged ? 4 : 2;
    final spacing = 40.0;
    final missileSprite = bossData['missileSprite'] as String;
    final missileDamage = _isEnraged
        ? (bossData['missileDamage'] as int) * 1.5
        : bossData['missileDamage'] as int;

    for (int i = 0; i < missileCount; i++) {
      double offset = (i - (missileCount - 1) / 2) * spacing;
      final missile = BulletComponent(
        position: Vector2(position.x + offset, position.y + size.y / 2),
        velocity: Vector2(0, 400),
        isEnemyBullet: true,
        damage: missileDamage.toInt(),
        bulletSprite: missileSprite,
      )..size = Vector2(40, 60);
      gameRef.add(missile);
    }
  }

  void _useSpecialAttack() {
    if (bossData['specialAttack'] != null) {
      final specialAttack = bossData['specialAttack'] as String;
      switch (specialAttack) {
        case 'teleport':
          _teleportAttack();
          break;
        case 'shockwave':
          _shockwaveAttack();
          break;
        case 'summonMinions':
          _summonMinionsAttack();
          break;
      }
    }
  }

  void _teleportAttack() {
    position = Vector2(
      _random.nextDouble() * (gameRef.size.x - size.x) + size.x / 2,
      _random.nextDouble() * (gameRef.size.y / 3) + size.y / 2,
    );
    _fireCirclePattern(
        bossData['bulletSprite'] as String, bossData['bulletDamage'] as int);
  }

  void _shockwaveAttack() {
    final waves = _isEnraged ? 3 : 2;
    for (int wave = 0; wave < waves; wave++) {
      Future.delayed(Duration(milliseconds: wave * 200), () {
        if (!_isDead) {
          _fireCirclePattern(bossData['bulletSprite'] as String,
              bossData['bulletDamage'] as int);
        }
      });
    }
  }

  void _summonMinionsAttack() {
    final minionCount = _isEnraged ? 4 : 2;
    final enemies = bossData['theme']['enemies'] as List<dynamic>;

    for (int i = 0; i < minionCount; i++) {
      // اختيار نوع عشوائي من الأعداء المتاحة
      final randomEnemy =
          enemies[_random.nextInt(enemies.length)] as Map<String, dynamic>;
      final enemyType = randomEnemy['type'] as String;
      gameRef.spawnEnemy(enemyType);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_isDead) return;

    _mainGunTimer.update(dt);
    _missileTimer.update(dt);
    _specialAttackTimer.update(dt);

    // Boss movement
    position += _moveDirection * (bossData['moveSpeed'] as num).toDouble() * dt;

    // Bounce off screen edges
    if (position.x <= size.x / 2 || position.x >= gameRef.size.x - size.x / 2) {
      _moveDirection.x *= -1;
    }
    if (position.y <= size.y / 2 || position.y >= gameRef.size.y / 3) {
      _moveDirection.y *= -1;
    }
  }

  void hit(int damage) {
    health -= damage;
    debugPrint('Boss hit! Health: $health');

    // Check for enrage state
    if (!_isEnraged &&
        health <= ((bossData['health'] as int) * _enrageThreshold)) {
      _isEnraged = true;
      _onEnrage();
      debugPrint(
          'Boss enraged! Health threshold: ${(bossData['health'] as int) * _enrageThreshold}');
    }

    if (health <= 0 && !_isDead) {
      debugPrint('Boss defeated!');
      _die();
    } else {
      flash(Colors.red);
    }
  }

  void _onEnrage() {
    // Speed up all timers
    _mainGunTimer.stop();
    _missileTimer.stop();
    _specialAttackTimer.stop();

    _mainGunTimer = Timer(
      _mainGunTimer.limit / 1.5,
      onTick: _fireMainGuns,
      repeat: true,
    );

    _missileTimer = Timer(
      _missileTimer.limit / 1.5,
      onTick: _fireMissiles,
      repeat: true,
    );

    _specialAttackTimer = Timer(
      _specialAttackTimer.limit / 1.5,
      onTick: _useSpecialAttack,
      repeat: true,
    );

    _mainGunTimer.start();
    _missileTimer.start();
    _specialAttackTimer.start();

    // Visual feedback
    gameRef.add(
      TextComponent(
        text: bossData['enrageMessage'] as String? ?? 'غضب الزعيم!',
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

    // Multiple explosion effects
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

    // Final large explosion
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!isRemoved) {
        gameRef.add(
          ExplosionComponent(
            position: position,
            size: NotifyingVector2.all(300),
          ),
        );
        removeFromParent();
        gameRef.onBossDefeated();
      }
    });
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

    if (other is BulletComponent && !other.isEnemyBullet) {
      // Scale down player bullet damage for challenge mode
      final scaledDamage = (other.damage * 0.2).ceil(); // Reduce damage to 20%
      debugPrint(
          'Boss hit by bullet! Original damage: ${other.damage}, Scaled damage: $scaledDamage');
      hit(scaledDamage);
      other.removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _renderHealthBar(canvas);
  }

  void _renderHealthBar(Canvas canvas) {
    const barWidth = 200.0;
    const barHeight = 15.0;
    const borderWidth = 2.0;

    // حفظ حالة Canvas الحالية
    canvas.save();

    // تحديد موقع شريط الصحة نسبة إلى مركز المركبة
    final barX = size.x / 2;
    final barY = 0.0; // سيكون هذا فوق المركبة مباشرة

    // رسم الإطار الخارجي
    final borderRect = Rect.fromLTWH(
      barX - barWidth / 2 - borderWidth,
      barY - borderWidth,
      barWidth + borderWidth * 2,
      barHeight + borderWidth * 2,
    );
    canvas.drawRect(
      borderRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );

    // رسم خلفية شريط الصحة
    final bgRect = Rect.fromLTWH(
      barX - barWidth / 2,
      barY,
      barWidth,
      barHeight,
    );
    canvas.drawRect(
      bgRect,
      Paint()..color = Colors.red.withOpacity(0.3),
    );

    // رسم شريط الصحة الحالي
    final healthPercent = health / _maxHealth;
    final healthWidth = barWidth * healthPercent;
    final healthRect = Rect.fromLTWH(
      barX - barWidth / 2,
      barY,
      healthWidth,
      barHeight,
    );

    final healthColor = healthPercent > 0.6
        ? Colors.green
        : healthPercent > 0.3
            ? Colors.orange
            : Colors.red;

    canvas.drawRect(
      healthRect,
      Paint()..color = healthColor,
    );

    // رسم النسبة المئوية
    final textSpan = TextSpan(
      text: '${(healthPercent * 100).toInt()}%',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontFamily: 'Cairo',
        shadows: [
          Shadow(
            offset: Offset(1, 1),
            color: Colors.black,
            blurRadius: 2,
          ),
        ],
      ),
    );

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    textPainter.layout();

    textPainter.paint(
      canvas,
      Offset(
        barX - textPainter.width / 2,
        barY - textPainter.height - 5,
      ),
    );

    // استعادة حالة Canvas
    canvas.restore();
  }
}
