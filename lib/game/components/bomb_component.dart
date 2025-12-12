import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:space_shooter_game/game/components/enemy_component.dart';
import 'package:space_shooter_game/game/components/explosion_component.dart';

class BombComponent extends SpriteComponent
    with HasGameRef<FlameGame>, CollisionCallbacks {
  final Vector2 velocity;
  final double damage;
  final double explosionRadius;

  BombComponent({
    required Vector2 position,
    required this.velocity,
    this.damage = 50,
    this.explosionRadius = 100,
  }) : super(
          position: position,
          size: Vector2(20, 20), // Initial size
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    try {
      sprite = await gameRef.loadSprite('bomb.png');
    } catch (e) {
      print('⚠️ خطأ في تحميل صورة القنبلة: $e');
      // استخدم لون بديل إذا فشل تحميل الصورة
      final paint = Paint()..color = const Color(0xFFFF0000);
      this.paint = paint;
    }
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    position += velocity * dt;

    // تأكد من أن gameRef غير فارغ
    if (!isMounted || gameRef.size == Vector2.zero()) return;

    // Explode when it hits the bottom of the screen or after a certain time/condition
    if (position.y > gameRef.size.y) {
      explode();
      removeFromParent();
    }
  }

  void explode() {
    if (!isMounted) return;

    try {
      // Add explosion effect
      gameRef.add(ExplosionComponent(
          position: position, size: Vector2.all(explosionRadius)));

      // Find all enemies and damage those within the radius
      final enemies = gameRef.children.whereType<EnemyComponent>();
      for (final enemy in enemies) {
        if (enemy.position.distanceTo(position) <= explosionRadius) {
          enemy.hit(); // Assuming hit() applies damage
        }
      }
    } catch (e) {
      print('⚠️ خطأ أثناء انفجار القنبلة: $e');
    }
  }

  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is EnemyComponent) {
      explode();
      removeFromParent();
    }
  }
}
