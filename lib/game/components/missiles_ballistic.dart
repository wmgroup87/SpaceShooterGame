import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../base_space_game.dart';
import 'missile_component.dart';
import '../../managers/missile_manager.dart';

class MissileInfo {
  final String name;
  final String sprite;
  final int count;
  final int price;
  final MissileType type;

  MissileInfo({
    required this.name,
    required this.sprite,
    this.count = 1,
    required this.price,
    required this.type,
  });
}

class MissilesBallistic extends PositionComponent
    with HasGameRef<BaseSpaceGame>, TapCallbacks {
  final List<MissileInfo> _missiles = [
    MissileInfo(
      name: 'صاروخ موجه',
      sprite: 'guided_missile.png',
      price: 1000,
      type: MissileType.guided,
    ),
    MissileInfo(
      name: 'صاروخ عادي',
      sprite: 'normal_missile.png',
      price: 750,
      type: MissileType.normal,
    ),
    MissileInfo(
      name: 'صاروخ قوسي',
      sprite: 'missile_arc.png',
      price: 1250,
      type: MissileType.arc,
    ),
  ];

  final List<Sprite> _missileSprites = [];
  final List<TextComponent> _countTexts = [];
  final double _iconSize = 40.0;
  final double _padding = 10.0;
  final double _spacing = 15.0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Load missile sprites
    for (var missile in _missiles) {
      _missileSprites.add(await gameRef.loadSprite(missile.sprite));
    }

    // Create counter texts for each missile
    for (var i = 0; i < _missiles.length; i++) {
      final countText = TextComponent(
        text: _missiles[i].count.toString(),
        textRenderer: TextPaint(
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontFamily: 'Audiowide',
            shadows: [
              Shadow(offset: Offset(1, 1), color: Colors.black, blurRadius: 2),
            ],
          ),
        ),
        position: Vector2(_iconSize + _padding,
            (_iconSize * i) + (_spacing * i) + _iconSize / 2),
        anchor: Anchor.centerLeft,
      );
      _countTexts.add(countText);
      add(countText);
    }

    // Position in left side of screen
    position = Vector2(20,
        gameRef.size.y / 2 - (_missiles.length * (_iconSize + _spacing)) / 2);
    size = Vector2(_iconSize * 2,
        _iconSize * _missiles.length + _spacing * (_missiles.length - 1));

    // تحديث كميات الصواريخ من بيانات اللاعب
    refreshMissileQuantities();
  }

  // إضافة method لتحديث كميات الصواريخ
  void refreshMissileQuantities() {
    try {
      final missileManager = Get.find<MissileManager>();

      for (int i = 0; i < _missiles.length; i++) {
        final missileType = _missiles[i].type;
        String missileKey;

        switch (missileType) {
          case MissileType.guided:
            missileKey = 'guided_missile';
            break;
          case MissileType.normal:
            missileKey = 'normal_missile';
            break;
          case MissileType.arc:
            missileKey = 'missile_arc';
            break;
        }

        final quantity = missileManager.getMissileQuantity(missileKey);
        updateMissileCount(i, quantity);
      }
    } catch (e) {
      print('Error refreshing missile quantities: $e');
    }
  }

  void updateMissileCount(int index, int count) {
    if (index >= 0 && index < _countTexts.length) {
      _countTexts[index].text = count.toString();
    }
  }

  void _fireMissile(int index) async {
    final playerPos = gameRef.getPlayerPosition();
    if (playerPos == null) return;

    final missile = _missiles[index];
    final sprite = await gameRef.loadSprite(missile.sprite);

    if (missile.type == MissileType.normal) {
      // For normal missile, fire 8 missiles in a straight line
      const int missileCount = 11;
      const double spacing = 40.0;

      final totalWidth = (missileCount - 1) * spacing;
      final startX = (gameRef.size.x - totalWidth) / 2;

      for (int i = 0; i < missileCount; i++) {
        final position = Vector2(
          startX + i * spacing,
          gameRef.size.y - 20,
        );

        final speedMultiplier = 1.87;
        final direction = Vector2(0, -1 * speedMultiplier);

        final missileComponent = MissileComponent(
          type: missile.type,
          sprite: sprite,
          position: position,
          initialVelocity: direction,
        );

        gameRef.add(missileComponent);
      }
    } else {
      final missileComponent = MissileComponent(
        type: missile.type,
        sprite: sprite,
        position: playerPos.clone(),
        initialVelocity: Vector2(0, -1),
      );
      gameRef.add(missileComponent);
    }

    // تحديث كمية الصاروخ في MissileManager
    try {
      final missileManager = Get.find<MissileManager>();
      String missileKey;

      switch (missile.type) {
        case MissileType.guided:
          missileKey = 'guided_missile';
          break;
        case MissileType.normal:
          missileKey = 'normal_missile';
          break;
        case MissileType.arc:
          missileKey = 'missile_arc';
          break;
      }

      missileManager.useMissile(missileKey);
    } catch (e) {
      print('Error updating missile count: $e');
    }
  }

  @override
  bool onTapDown(TapDownEvent event) {
    final localPosition = event.localPosition;

    for (var i = 0; i < _missiles.length; i++) {
      final missileY = i * (_iconSize + _spacing);
      final missileRect = Rect.fromLTWH(0, missileY, _iconSize, _iconSize);

      if (missileRect.contains(localPosition.toOffset())) {
        final currentCount = int.parse(_countTexts[i].text);
        if (currentCount > 0) {
          // Use missile
          _fireMissile(i);
          updateMissileCount(i, currentCount - 1);
        } else {
          // Show purchase message
          Get.snackbar(
            'شراء صواريخ',
            'يمكنك شراء ${_missiles[i].name} من متجر الصواريخ مقابل ${_missiles[i].price} نقطة',
            backgroundColor: Colors.blue[900],
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
            snackPosition: SnackPosition.BOTTOM,
          );
        }
        return true;
      }
    }
    return false;
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < _missiles.length; i++) {
      // Draw missile background
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            0,
            i * (_iconSize + _spacing),
            _iconSize,
            _iconSize,
          ),
          const Radius.circular(8),
        ),
        Paint()
          ..color = Colors.black54
          ..style = PaintingStyle.fill,
      );

      // Draw missile icon
      _missileSprites[i].render(
        canvas,
        position: Vector2(0, i * (_iconSize + _spacing)),
        size: Vector2.all(_iconSize),
      );

      // Draw border if missile count is 0
      if (int.parse(_countTexts[i].text) == 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              0,
              i * (_iconSize + _spacing),
              _iconSize,
              _iconSize,
            ),
            const Radius.circular(8),
          ),
          Paint()
            ..color = Colors.red.withOpacity(0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
    super.render(canvas);
  }
}
