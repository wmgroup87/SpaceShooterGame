import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class TimerTextComponent extends TextComponent {
  TimerTextComponent({required Vector2 position})
      : super(
          position: position,
          anchor: Anchor.topCenter,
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
    text = 'الوقت: 00:00';
  }

  void updateTime(Duration remaining) {
    final minutes =
        remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds =
        remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    text = 'الوقت: $minutes:$seconds';
  }
}
