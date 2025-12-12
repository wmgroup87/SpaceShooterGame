import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/game/space_shooter_game.dart';
import 'package:space_shooter_game/managers/audio_manager.dart';
import 'player_component.dart';

class PowerUpComponent extends SpriteComponent
    with HasGameRef<SpaceShooterGame>, CollisionCallbacks {
  PowerUpComponent({
    required this.type,
    required Vector2 position,
  }) : super(
          position: position,
          size: Vector2(40, 40),
          anchor: Anchor.center,
        );

  final PowerUpType type;
  final double _speed = 100.0;
  late final PlayerComponent _player;
  bool _collected = false; // نقل التعريف هنا كمتغير في الكلاس

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Get the game instance
    final game = gameRef;

    // Find the player component
    _player = game.children.whereType<PlayerComponent>().first;

    // Load appropriate sprite based on power-up type
    final spriteName = _getSpriteName();
    sprite = await Sprite.load(spriteName);

    // Set up hitbox
    add(CircleHitbox()..collisionType = CollisionType.passive);
  }

  String _getSpriteName() {
    switch (type) {
      case PowerUpType.multi:
        return 'power_up_multi.png';
      case PowerUpType.rapid:
        return 'power_up_rapid.png';
      case PowerUpType.shield:
        return 'power_up_shield.png';
      case PowerUpType.speed:
        return 'power_up_speed.png';
      case PowerUpType.health:
        return 'power_up_health.png';
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y += _speed * dt;

    // Remove if off screen
    if (position.y > gameRef.size.y) {
      removeFromParent();
    }
  }

  // عند التقاط الطاقة المساعدة
  @override
  void onCollisionStart(
      Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);

    if (other is PlayerComponent && !_collected) {
      _collected = true;

      // تشغيل صوت الطاقة المساعدة
      Get.find<AudioManager>().playPowerup();

      // تطبيق تأثير الطاقة المساعدة
      _applyPowerUp(gameRef); // إضافة gameRef كمعامل
      removeFromParent();
    }
  }

  void _applyPowerUp(SpaceShooterGame gameRef) {
    // تعديل توقيع الدالة لتقبل معامل
    switch (type) {
      case PowerUpType.multi:
        // Apply multi-shot logic for 200 seconds
        _player.activatePowerUp('multiShot', 200.0);
        break;
      case PowerUpType.rapid:
        // Apply rapid fire logic for 10 seconds
        _player.activatePowerUp('rapidFire', 10.0);
        break;
      case PowerUpType.shield:
        // Apply shield logic for 180 seconds
        _player.activatePowerUp('shield', 10.0);
        break;
      case PowerUpType.speed:
        // Apply speed burst logic and increment speed boost counter
        _player.activatePowerUp('speedBurst', 5.0);
        _player.incrementSpeedBoostCount();
        break;
      case PowerUpType.health:
        // Restore 30% of player's health
        _player.restoreHealth(30);
        break;
    }

    // Show power-up message
    final message = PowerUpMessage('${_getPowerUpName()} Activated!');
    game.add(message);
  }

  String _getPowerUpName() {
    switch (type) {
      case PowerUpType.multi:
        return 'Multi-Shot';
      case PowerUpType.rapid:
        return 'Rapid Fire';
      case PowerUpType.shield:
        return 'Shield';
      case PowerUpType.speed:
        return 'Speed Boost';
      case PowerUpType.health:
        return 'Health Boost';
    }
  }

  static PowerUpType getRandomType() {
    final values = PowerUpType.values;
    return values[Random().nextInt(values.length)];
  }
}
