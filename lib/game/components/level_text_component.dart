import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../space_shooter_game.dart';

class LevelTextComponent extends TextComponent
    with HasGameRef<SpaceShooterGame> {
  int _level = 1;

  LevelTextComponent({required Vector2 position})
      : super(
          text: 'المستوى: 1',
          textRenderer: TextPaint(
            style: const TextStyle(
              color: Colors.deepPurpleAccent,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  blurRadius: 5,
                  color: Colors.black,
                  offset: Offset(1, 1),
                ),
              ],
            ),
          ),
          position: position,
          anchor: Anchor.topRight,
        );

  // تحديث مستوى اللعبة
  void updateLevel(int level) {
    _level = level;
    text = 'المستوى: $_level';

    // إضافة تأثير بصري عند الانتقال لمستوى جديد
    scale = Vector2.all(1.5);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!isRemoved) {
        scale = Vector2.all(1.0);
      }
    });
  }
}
