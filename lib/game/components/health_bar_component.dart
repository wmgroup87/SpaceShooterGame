import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class HealthBarComponent extends PositionComponent {
  final int maxHealth;
  int _currentHealth;
  @override
  final double width;
  @override
  final double height;
  Color backgroundColor;
  Color _foregroundColor;
  Color borderColor;

  HealthBarComponent({
    required this.maxHealth,
    required int currentHealth,
    required this.width,
    required this.height,
    this.backgroundColor = Colors.grey,
    Color foregroundColor = Colors.red,
    this.borderColor = Colors.white,
    super.position,
    super.anchor = Anchor.topCenter,
  })  : _currentHealth = currentHealth,
        _foregroundColor = foregroundColor;

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Draw background (empty health bar)
    final backgroundPaint = Paint()..color = backgroundColor;
    final backgroundRect = Rect.fromLTWH(0, 0, width, height);
    canvas.drawRect(backgroundRect, backgroundPaint);

    // Draw foreground (filled health bar)
    final foregroundPaint = Paint()..color = _foregroundColor;
    final healthPercentage = _currentHealth / maxHealth;
    final foregroundWidth = width * healthPercentage;
    final foregroundRect = Rect.fromLTWH(0, 0, foregroundWidth, height);
    canvas.drawRect(foregroundRect, foregroundPaint);

    // Draw border
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(backgroundRect, borderPaint);
  }

  void updateHealth(int newHealth) {
    _currentHealth = newHealth.clamp(0, maxHealth);
  }

  // Agregar getters y setters para foregroundColor
  Color get foregroundColor => _foregroundColor;

  set foregroundColor(Color color) {
    _foregroundColor = color;
  }
}
