import 'dart:math' as math;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'player_component.dart';
import 'enemy_component.dart';
import 'big_boss_component.dart';

class BulletComponent extends SpriteComponent
    with HasGameRef, CollisionCallbacks {
  // Cache for bullet sprites
  static final Map<String, Sprite> _spriteCache = {};

  // Track if bullet has hit something
  bool _hasHit = false;
  bool _isActive = true;

  // Bullet properties
  final Vector2 velocity;
  final bool isEnemyBullet;
  final int damage;
  final bool isPlayerBullet;
  final String bulletSprite;

  // Bullet speed (for backward compatibility)

  // Bullet lifetime in seconds
  final double _lifetime = 4.5;
  double _currentLifetime = 0.0;

  // Optimized collision shape
  late final RectangleHitbox _hitbox;

  BulletComponent({
    required Vector2 position,
    Vector2? velocity,
    Vector2? direction,
    this.isEnemyBullet = false,
    this.isPlayerBullet = false,
    this.damage = 10,
    this.bulletSprite = 'bullet_photon.png',
  })  : velocity = velocity ?? (direction ?? Vector2(0, -1)) * 200,
        super(
          position: position,
          size: Vector2(3, 8),
          anchor: Anchor.center,
        ) {
    _hitbox = RectangleHitbox(
      size: Vector2(size.x * 0.8, size.y * 0.8),
      position: Vector2(size.x * 0.1, size.y * 0.1),
      anchor: Anchor.topLeft,
    )..collisionType =
        isEnemyBullet ? CollisionType.active : CollisionType.passive;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Try to get sprite from cache first
    if (_spriteCache.containsKey(bulletSprite)) {
      sprite = _spriteCache[bulletSprite];
    } else {
      try {
        final loadedSprite = await gameRef.loadSprite(bulletSprite);
        _spriteCache[bulletSprite] = loadedSprite;
        sprite = loadedSprite;
      } catch (e) {
        // Fallback to default bullet if custom fails
        if (bulletSprite != 'bullet.png') {
          try {
            sprite = await gameRef.loadSprite('bullet.png');
          } catch (e2) {}
        }
      }
    }

    // Scale sprite if needed
    if (sprite != null) {
      final originalSize = sprite!.originalSize;
      size = Vector2(
        originalSize.x * 0.03,
        originalSize.y * 0.03,
      );
    }

    // Add optimized hitbox
    add(_hitbox);

    // Set bullet angle
    angle =
        isEnemyBullet ? math.atan2(velocity.y, velocity.x) + math.pi / 2 : 0;

    // Set high priority for rendering
    priority = 10;
  }

  @override
  void update(double dt) {
    if (!_isActive) return;

    super.update(dt);

    // Update lifetime
    _currentLifetime += dt;
    if (_currentLifetime >= _lifetime) {
      removeFromParent();
      return;
    }

    // Update position
    position += velocity * dt;

    // Check if bullet is off screen
    if (position.y < -50 ||
        position.y > gameRef.size.y + 50 ||
        position.x < -50 ||
        position.x > gameRef.size.x + 50) {
      removeFromParent();
    }
  }

  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (!_isActive || _hasHit) return;

    if (isPlayerBullet) {
      if (other is EnemyComponent) {
        _hasHit = true;
        other.hit();
        removeFromParent();
      } else if (other is BigBossComponent) {
        _hasHit = true;
        debugPrint('Bullet hit BigBossComponent!');
        // The BigBossComponent's onCollision will handle the damage
        removeFromParent();
      }
    } else if (isEnemyBullet && other is PlayerComponent) {
      _hasHit = true;
      other.takeDamage(damage);
      removeFromParent();
    }
  }

  @override
  void onRemove() {
    _isActive = false;
    super.onRemove();
  }

  void reset() {
    _hasHit = false;
    _isActive = true;
    _currentLifetime = 0.0;
  }
}
