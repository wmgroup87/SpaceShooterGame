import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'bullet_component.dart';
import 'explosion_component.dart';

class CompanionComponent extends SpriteComponent
    with HasGameRef<FlameGame>, CollisionCallbacks {
  final String droneId;
  late Timer _shootTimer;
  late Timer _missileTimer;
  bool isFiring = true;

  // Cache for bullet sprites
  static final Map<String, Sprite> _bulletSpriteCache = {};

  // Object pool for bullets
  static final List<BulletComponent> _bulletPool = [];

  CompanionComponent({
    required this.droneId,
    required Vector2 position,
  }) : super(
          position: position,
          size: Vector2(50, 50),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Load and cache companion sprite
    sprite = await gameRef.loadSprite('companion_$droneId.png');

    // Add optimized hitbox
    add(RectangleHitbox(
      size: Vector2(size.x * 0.8, size.y * 0.8),
      position: Vector2(size.x * 0.1, size.y * 0.1),
    )..collisionType = CollisionType.passive);

    // Initialize timers
    _shootTimer = Timer(
      _getShootInterval(),
      onTick: _shoot,
      repeat: true,
    );

    _missileTimer = Timer(
      2.0,
      onTick: _shootMissile,
      repeat: true,
    );

    // Preload and cache bullet sprites
    await _preloadBulletSprites();

    if (['drone4', 'drone5', 'drone6'].contains(droneId)) {
      _shootTimer.start();
      if (droneId == 'drone6') {
        _missileTimer.start();
      }
    }
  }

  Future<void> _preloadBulletSprites() async {
    final bulletSprite = _getBulletSprite();
    if (!_bulletSpriteCache.containsKey(bulletSprite)) {
      _bulletSpriteCache[bulletSprite] = await gameRef.loadSprite(bulletSprite);
    }

    if (droneId == 'drone6' &&
        !_bulletSpriteCache.containsKey('missile_drone.png')) {
      _bulletSpriteCache['missile_drone.png'] =
          await gameRef.loadSprite('missile_drone.png');
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isFiring || ['drone4', 'drone5', 'drone6'].contains(droneId)) {
      _shootTimer.update(dt);
    }
    if (droneId == 'drone6') {
      _missileTimer.update(dt);
    }
  }

  BulletComponent _getBulletFromPool() {
    if (_bulletPool.isNotEmpty) {
      final bullet = _bulletPool.removeLast();
      bullet.position = Vector2(position.x, position.y - size.y / 2);
      return bullet;
    }

    return BulletComponent(
      position: Vector2(position.x, position.y - size.y / 2),
      velocity: Vector2(0, -400),
      isPlayerBullet: true,
      damage: 5,
      bulletSprite: _getBulletSprite(),
    );
  }

  void _shoot() {
    if (!isFiring && !['drone4', 'drone5', 'drone6'].contains(droneId)) return;

    final bullet = _getBulletFromPool();
    bullet.sprite = _bulletSpriteCache[_getBulletSprite()];
    gameRef.add(bullet);
  }

  String _getBulletSprite() {
    return switch (droneId) {
      'drone1' => 'bullet_d1.png',
      'drone2' => 'bullet_d2.png',
      'drone3' => 'bullet.png',
      'drone4' => 'bullet_d4.png',
      'drone5' => 'bullet_d5.png',
      'drone6' => 'bullet_d6.png',
      _ => 'bullet_d1.png',
    };
  }

  void _shootMissile() {
    if (droneId != 'drone6') return;

    final spacing = 25.0;
    for (double offset in [-spacing, spacing]) {
      final missile = BulletComponent(
        position: Vector2(position.x + offset, position.y - size.y / 2),
        velocity: Vector2(0, -300),
        isPlayerBullet: true,
        damage: 15,
        bulletSprite: 'missile_drone.png',
      )..size = Vector2(25, 40);
      missile.sprite = _bulletSpriteCache['missile_drone.png'];
      gameRef.add(missile);
    }
  }

  double _getShootInterval() {
    return switch (droneId) {
      'drone1' => 0.8,
      'drone2' => 0.7,
      'drone3' => 0.6,
      'drone4' => 0.5,
      'drone5' => 0.4,
      'drone6' => 0.3,
      _ => 0.8,
    };
  }

  void hit() {
    final explosion = ExplosionComponent(
      position: position.clone(),
      size: NotifyingVector2.all(80),
    );
    gameRef.add(explosion);
    removeFromParent();
  }

  @override
  void onRemove() {
    // Clean up resources
    _shootTimer.stop();
    _missileTimer.stop();
    super.onRemove();
  }
}
