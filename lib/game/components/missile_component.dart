import 'dart:math';
import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'enemy_component.dart';
import 'bullet_component.dart';
import 'explosion_component.dart';

enum MissileType {
  guided, // Explodes and damages all enemies
  normal, // Explodes into 7 bullets in all directions
  arc, // Tracks and follows nearest enemy
}

class MissileComponent extends SpriteComponent
    with HasGameRef<FlameGame>, CollisionCallbacks {
  final MissileType type;
  final Vector2 initialVelocity;
  Vector2 _velocity;

  // Movement parameters
  static const double speed = 300.0;
  static const double trackingSpeed = 5.0;
  static const double turnRate = 0.2;
  static const double bulletSpeed =
      600.0; // Increased bullet speed for better range

  // Explosion parameters
  static const double guidedExplosionHeight = 400.0;
  static const double normalExplosionHeight = 100.0;
  static const double searchInterval = 0.5;
  static const double splitDistance = 300.0;

  // State variables
  EnemyComponent? _targetEnemy;
  double _timeSinceLastSearch = 0.0;
  bool _hasExploded = false;
  // Track time alive for potential future use
  // ignore: unused_field
  double _timeAlive = 0.0;

  MissileComponent({
    required this.type,
    required Sprite sprite,
    required Vector2 position,
    required this.initialVelocity,
  })  : _velocity = initialVelocity.normalized(),
        super(
          sprite: sprite,
          position: position,
          size: Vector2.all(35),
          anchor: Anchor.center,
        ) {
    add(CircleHitbox());
  }

  void _createExplosionAt(Vector2 position) {
    final explosion = ExplosionComponent(
      position: position,
      size: NotifyingVector2.all(100),
    );
    gameRef.add(explosion);
  }

  void _damageEnemy(EnemyComponent enemy, int damage) {
    // This is a placeholder - replace with actual damage logic from EnemyComponent
    try {
      // Check if enemy is still in the game tree
      if (enemy.isMounted) {
        // If the enemy has a health component or similar, call it here
        // For now, just remove the enemy
        enemy.removeFromParent();
      }
    } catch (e) {
      // Handle any potential errors
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(CircleHitbox());

    // Set initial angle based on velocity
    angle = _velocity.angleToSigned(Vector2(0, -1));

    if (type == MissileType.arc) {
      _findNearestEnemy();
    }
  }

  // Removed unused _createExplosionEffect method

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
    super.update(dt);

    switch (type) {
      case MissileType.guided:
        _updateGuidedMissile(dt);
        break;

      case MissileType.normal:
        _updateNormalMissile(dt);
        break;

      case MissileType.arc:
        _updateArcMissile(dt);
        break;
    }

    // Remove if off screen
    if (position.y < -50 ||
        position.y > gameRef.size.y + 50 ||
        position.x < -50 ||
        position.x > gameRef.size.x + 50) {
      removeFromParent();
    }
  }

  void _updateGuidedMissile(double dt) {
    _timeSinceLastSearch += dt;
    _timeAlive += dt;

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

  void _updateNormalMissile(double dt) {
    _timeAlive += dt;

    // Move forward in the initial direction
    position += _velocity * speed * dt;

    // Remove the missile if it goes off screen
    if (position.y < -50 ||
        position.y > gameRef.size.y + 50 ||
        position.x < -50 ||
        position.x > gameRef.size.x + 50) {
      removeFromParent();
    }
  }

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
      position += direction * speed * 0.9 * dt;
      angle = direction.angleToSigned(Vector2(0, -1));
    }
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);

    if (other is! EnemyComponent) {
      return;
    }

    switch (type) {
      case MissileType.guided:
        _explodeAndDamageAll();
        break;
      case MissileType.normal:
        _explodeIntoMultipleBullets();
        break;
      case MissileType.arc:
        _createExplosionAt(other.position);
        if (other.isMounted) {
          other.removeFromParent();
        }
        if (isMounted) {
          removeFromParent();
        }
        break;
    }
  }

  void _explodeAndDamageAll() {
    if (_hasExploded) return;
    _hasExploded = true;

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

  void _explodeIntoMultipleBullets() {
    if (_hasExploded) {
      return;
    }
    _hasExploded = true;

    const numBullets = 11;
    for (var i = 0; i < numBullets; i++) {
      final angle = (2 * pi * i) / numBullets;
      final direction = Vector2(cos(angle), sin(angle));

      final bullet = BulletComponent(
        position: position.clone(),
        velocity: direction * bulletSpeed,
        damage: 5,
        isPlayerBullet: true,
      );

      gameRef.add(bullet);
    }

    _createExplosionAt(position);
    if (isMounted) {
      removeFromParent();
    }
  }

  void _explodeAtCenter() {
    if (_hasExploded) {
      return;
    }
    _hasExploded = true;

    // Create explosion effect
    _createExplosionAt(position);

    // Create bullets in all directions
    const numBullets = 70;
    for (var i = 0; i < numBullets; i++) {
      final angle = (2 * pi * i) / numBullets;
      final direction = Vector2(cos(angle), sin(angle));

      final bullet = BulletComponent(
        position: position.clone(),
        velocity: direction * bulletSpeed,
        damage: 15,
        isPlayerBullet: true,
      );

      gameRef.add(bullet);
    }

    // Create particle effects
    final random = Random();
    const particleCount = 50;

    for (int i = 0; i < particleCount; i++) {
      final angle = random.nextDouble() * 2 * pi;
      final speed = 100.0 + random.nextDouble() * 400.0;
      final direction = Vector2(cos(angle), sin(angle));
      final color = Color.lerp(Colors.blue, Colors.cyan, random.nextDouble())!;

      final particle = ParticleSystemComponent(
        particle: AcceleratedParticle(
          position: position.clone(),
          speed: direction * speed,
          acceleration: direction * -200,
          child: CircleParticle(
            radius: 2 + random.nextDouble() * 5,
            paint: Paint()..color = color.withOpacity(0.9),
          ),
          lifespan: 1.0 + random.nextDouble(),
        ),
      );

      gameRef.add(particle);
    }

    // Create additional bullets in all directions with more power and range
    const bulletCount = 16; // Slightly fewer bullets but more powerful
    for (int i = 0; i < bulletCount; i++) {
      final angle = (2 * pi * i) / bulletCount;
      final direction = Vector2(cos(angle), sin(angle));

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
}
