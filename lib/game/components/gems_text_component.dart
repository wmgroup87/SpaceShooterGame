import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../space_shooter_game.dart';

class GemsTextComponent extends TextComponent
    with HasGameRef<SpaceShooterGame> {
  GemsTextComponent({required Vector2 position})
      : super(
          position: position,
          anchor: Anchor.topRight,
          textRenderer: TextPaint(
            style: const TextStyle(
              color: Colors.amber,
              fontSize: 20,
              fontFamily: 'Audiowide',
              shadows: [
                Shadow(
                  color: Colors.black,
                  offset: Offset(2, 2),
                  blurRadius: 2,
                ),
              ],
            ),
          ),
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    text = 'الجواهر: 0';
  }

  // تحديث عدد المجوهرات
  void updateGems(int gems) {
    text = 'الجواهر: $gems';
  }
}
