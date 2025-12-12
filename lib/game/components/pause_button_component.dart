import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:space_shooter_game/game/space_shooter_game.dart';
import 'package:space_shooter_game/game/challenge_game.dart';

class PauseButtonComponent extends PositionComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  final Paint _buttonPaint = Paint()..color = Colors.white.withOpacity(0.5);
  final Paint _iconPaint = Paint()..color = Colors.white;
  bool _isHovered = false;
  bool _isPressed = false;

  PauseButtonComponent({required Vector2 position, required Vector2 size})
      : super(position: position, size: size, anchor: Anchor.center);

  @override
  void onLoad() {
    super.onLoad();
    // توسيع منطقة النقر للتأكد من استقبال النقر بشكل صحيح
    final hitBox = RectangleHitbox(
      size: Vector2(size.x * 1.5, size.y * 1.5),
      anchor: Anchor.center,
      position: Vector2(size.x / 2, size.y / 2),
      isSolid: true,
      collisionType: CollisionType.active,
    );
    add(hitBox);
  }

  @override
  void render(Canvas canvas) {
    // رسم خلفية الزر
    final buttonColor = _isHovered
        ? Colors.white.withOpacity(0.8)
        : Colors.white.withOpacity(0.5);
    _buttonPaint.color = buttonColor;

    // زيادة حجم الزر عند الضغط
    final scale = _isPressed ? 1.1 : 1.0;
    final scaledSize = size.x * scale / 2;

    canvas.drawCircle(
      Offset(size.x / 2, size.y / 2),
      scaledSize,
      _buttonPaint,
    );

    // رسم أيقونة الإيقاف المؤقت
    _iconPaint.strokeWidth = 3;
    _iconPaint.style = PaintingStyle.stroke;

    final padding = size.x * 0.25 * scale;
    final barWidth = size.x * 0.2 * scale;
    final barHeight = (size.y - padding * 2) * scale;

    // رسم علامة الإيقاف المؤقت
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(padding + (size.x / 2 - scaledSize),
            padding + (size.y / 2 - scaledSize), barWidth, barHeight),
        const Radius.circular(2),
      ),
      _iconPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.x - padding - barWidth + (size.x / 2 - scaledSize),
            padding + (size.y / 2 - scaledSize), barWidth, barHeight),
        const Radius.circular(2),
      ),
      _iconPaint,
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    _isHovered = true;
    _isPressed = true;
  }

  @override
  void onTapUp(TapUpEvent event) {
    _isHovered = false;
    _isPressed = false;
    // التحقق من نوع اللعبة والتعامل معها بناءً على النوع
    if (game is SpaceShooterGame) {
      final spaceGame = game as SpaceShooterGame;
      spaceGame.pauseGame();
    } else if (game is ChallengeGame) {
      final challengeGame = game as ChallengeGame;
      challengeGame.pauseGame();
    }
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    _isHovered = false;
    _isPressed = false;
  }
}
