import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class ScoreTextComponent extends TextComponent {
  ScoreTextComponent({required Vector2 position})
      : super(
          position: position,
          anchor: Anchor.topLeft,
          textRenderer: TextPaint(
            style: const TextStyle(
              color: Colors.white,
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
    text = 'النقاط: 0';
  }

  void updateScore(int score) {
    text = 'النقاط: $score';
  }
}
