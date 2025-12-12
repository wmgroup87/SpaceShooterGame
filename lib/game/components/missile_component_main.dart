import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';
import '../space_shooter_game.dart';
import 'enemy_component.dart';
import 'bullet_component.dart';
import 'dart:math' as math;
import 'package:space_shooter_game/managers/achievement_manager_new.dart';

enum MissileType {
  normal,
  guided,
  arc,
}

class MissileComponentMain extends SpriteComponent
    with HasGameRef<SpaceShooterGame>, CollisionCallbacks {
  final MissileType type;
  final Vector2 initialVelocity;
  int damage;
  late Vector2 _velocity;

  // متغيرات الصاروخ الموجه - نفس المتغيرات الموجودة في missile_component.dart
  EnemyComponent? _targetEnemy;
  double _timeSinceLastSearch = 0.0;

  double _speed = 300;
  bool _hasExploded = false;

  // ثوابت الصاروخ الموجه - نفس الثوابت الموجودة في missile_component.dart
  static const double speed = 300.0;
  static const double trackingSpeed = 5.0;
  static const double searchInterval = 0.5;
  static const double bulletSpeed = 600.0;

  MissileComponentMain({
    required this.type,
    required Sprite sprite,
    required Vector2 position,
    required this.initialVelocity,
    this.damage = 50,
  }) : super(sprite: sprite, position: position, size: Vector2(20, 30)) {
    anchor = Anchor.center;
    add(RectangleHitbox(size: size * 0.8, anchor: Anchor.center));
    _velocity = initialVelocity.normalized();
  }

  @override
  Future<void> onLoad() async {
    // تطبيق مضاعف ضرر الصواريخ
    final updateManager = Get.find<FirebaseUpdateManager>();
    final damageMultiplier = updateManager.getMissileDamageMultiplier();

    damage = (damage * damageMultiplier).round();

    await super.onLoad();

    switch (type) {
      case MissileType.normal:
        _speed = 500;
        break;
      case MissileType.guided:
        _speed = speed;
        _findNearestEnemy();
        break;
      case MissileType.arc:
        _speed = 300;
        break;
    }

    _velocity = initialVelocity.normalized();
  }

  // نفس الدالة الموجودة في missile_component.dart
  void _findNearestEnemy() {
    double closestDistance = double.infinity;
    _targetEnemy = null;

    // Only target enemies that are above or slightly below the missile
    final maxTargetY =
        position.y + 100; // Allow targeting enemies up to 100 units below

    for (final enemy in gameRef.children.whereType<EnemyComponent>()) {
      if (enemy.position.y > maxTargetY) {
        continue; // Skip enemies that are too far below
      }

      final distance = position.distanceTo(enemy.position);
      if (distance < closestDistance) {
        closestDistance = distance;
        _targetEnemy = enemy;
      }
    }
  }

  @override
  void update(double dt) {
    if (_hasExploded) return;

    super.update(dt);

    switch (type) {
      case MissileType.normal:
        _updateNormalMissile(dt);
        break;
      case MissileType.guided:
        _updateGuidedMissile(dt);
        break;
      case MissileType.arc:
        _updateArcMissile(dt);
        break;
    }

    // فحص الحدود
    if (position.y < -size.y ||
        position.x < -size.x ||
        position.x > gameRef.size.x + size.x ||
        position.y > gameRef.size.y + size.y) {
      removeFromParent();
    }
  }

  void _updateNormalMissile(double dt) {
    position += _velocity * _speed * dt;
  }

  // نفس الدالة الموجودة في missile_component.dart
  void _updateGuidedMissile(double dt) {
    _timeSinceLastSearch += dt;

    // Update target periodically
    if (_timeSinceLastSearch >= searchInterval) {
      _findNearestEnemy();
      _timeSinceLastSearch = 0;
    }

    // If we have a target, steer towards it
    if (_targetEnemy != null && _targetEnemy!.isMounted) {
      final targetDirection = (_targetEnemy!.position - position).normalized();

      // Gradually turn towards target
      final newVelocity =
          _velocity.normalized() + targetDirection * trackingSpeed * dt;
      _velocity = newVelocity.normalized() * speed;

      // Check if we're close enough to explode
      if (position.distanceTo(_targetEnemy!.position) < 30) {
        _explodeAndDamageAll();
        return;
      }
    }

    // Update position and rotation
    position += _velocity * dt;
    if (_velocity.length2 > 0) {
      angle = _velocity.angleTo(Vector2(0, -1));
    }
  }

  // نفس الدالة الموجودة في missile_component.dart
  void _updateArcMissile(double dt) {
    final screenCenter = gameRef.size / 2;
    final distanceToCenter = position.distanceTo(screenCenter);

    if (!_hasExploded && distanceToCenter < 20) {
      // Reached center, explode
      _explodeAtCenter();
      _hasExploded = true;
    } else if (!_hasExploded) {
      // Move toward center
      final direction = (screenCenter - position).normalized();
      position += direction * _speed * 0.9 * dt;
      angle = direction.angleToSigned(Vector2(0, -1));
    }
  }

  // نفس الدالة الموجودة في missile_component.dart
  void _explodeAndDamageAll() {
    if (_hasExploded) return;
    _hasExploded = true;

    // تحديث الإنجازات المرتبطة باستخدام الصواريخ
    try {
      Get.find<AchievementManager>().onMissileUsed();
    } catch (e) {
      print('AchievementManager not found: $e');
    }

    // Create explosion effect
    _createExplosionAt(position);

    // Damage all enemies in range
    for (final enemy in gameRef.children.whereType<EnemyComponent>()) {
      if (position.distanceTo(enemy.position) < 100) {
        _damageEnemy(enemy, 10);
      }
    }

    if (isMounted) {
      removeFromParent();
    }
  }

  // نفس الدالة الموجودة في missile_component.dart
  void _explodeAtCenter() {
    if (_hasExploded) {
      return;
    }
    _hasExploded = true;

    // تحديث الإنجازات المرتبطة باستخدام الصواريخ
    try {
      Get.find<AchievementManager>().onMissileUsed();
    } catch (e) {
      print('AchievementManager not found: $e');
    }

    // Create explosion effect
    _createExplosionAt(position);

    // Create bullets in all directions
    const numBullets = 70;
    for (var i = 0; i < numBullets; i++) {
      final angle = (2 * math.pi * i) / numBullets;
      final direction = Vector2(math.cos(angle), math.sin(angle));

      final bullet = BulletComponent(
        position: position.clone(),
        velocity: direction * bulletSpeed,
        damage: 15,
        isPlayerBullet: true,
      );

      gameRef.add(bullet);
    }

    // Create additional bullets in all directions with more power and range
    const bulletCount = 16; // Slightly fewer bullets but more powerful
    for (int i = 0; i < bulletCount; i++) {
      final angle = (2 * math.pi * i) / bulletCount;
      final direction = Vector2(math.cos(angle), math.sin(angle));

      final bullet = BulletComponent(
        position: position.clone() + direction * 40,
        velocity:
            direction * (bulletSpeed * 1.2), // Increased speed for better range
        damage: 5, // Slightly more damage
        isPlayerBullet: true,
      );

      gameRef.add(bullet);
    }

    removeFromParent();
  }

  void _createExplosionAt(Vector2 position) {
    final explosion = CircleComponent(
      radius: 50,
      position: position.clone(),
      anchor: Anchor.center,
      paint: Paint()
        ..color = Colors.orange.withOpacity(0.8)
        ..style = PaintingStyle.fill,
    );

    gameRef.add(explosion);

    // إزالة الانفجار بعد وقت قصير
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!explosion.isRemoved) {
        explosion.removeFromParent();
      }
    });
  }

  void _damageEnemy(EnemyComponent enemy, int damageAmount) {
    // This is a placeholder - replace with actual damage logic from EnemyComponent
    try {
      // Check if enemy is still in the game tree
      if (enemy.isMounted) {
        enemy.health -= damageAmount;
        if (enemy.health <= 0) {
          enemy.removeFromParent();
          // Add score
          try {
            gameRef.addScore(10);
          } catch (e) {
            // Handle any potential errors
          }
        }
      }
    } catch (e) {
      // Handle any potential errors
    }
  }

  @override
  bool onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (_hasExploded) return false;

    if (other is EnemyComponent) {
      if (type == MissileType.guided) {
        _explodeAndDamageAll();
      } else {
        _hitEnemy(other);
      }
      return true;
    }

    return false;
  }

  void _hitEnemy(EnemyComponent enemy) {
    if (_hasExploded) return;

    _hasExploded = true;

    // تحديث الإنجازات المرتبطة باستخدام الصواريخ
    try {
      Get.find<AchievementManager>().onMissileUsed();
    } catch (e) {
      print('AchievementManager not found: $e');
    }

    // تطبيق الضرر
    enemy.health -= damage;
    if (enemy.health <= 0) {
      enemy.removeFromParent();
      try {
        gameRef.addScore(10);
      } catch (e) {
        // تجاهل الخطأ
      }
    }

    // إنشاء انفجار
    _createExplosionAt(position);

    // إزالة الصاروخ
    removeFromParent();
  }
}
