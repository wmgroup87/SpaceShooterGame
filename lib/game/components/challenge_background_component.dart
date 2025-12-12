import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:space_shooter_game/game/challenge_game.dart';

class Star {
  Vector2 position;
  final double speed;
  final double size;
  final double twinkleSpeed;
  double opacity = 1.0;
  final Color color;

  Star({
    required this.position,
    required this.speed,
    required this.size,
    required this.twinkleSpeed,
    required this.color,
  });

  void update(double dt, double time) {
    opacity = (math.sin(time * twinkleSpeed) + 1) / 2;
    position.y += speed * dt;
  }
}

class Comet {
  Vector2 position;
  final double speed;
  final double angle;
  final List<Vector2> trail = [];

  Comet({
    required this.position,
    required this.speed,
    required this.angle,
  });

  void update(double dt) {
    position.x += math.cos(angle) * speed * dt;
    position.y += math.sin(angle) * speed * dt;
    trail.add(position.clone());
    if (trail.length > 20) {
      trail.removeAt(0);
    }
  }
}

class ChallengeBackgroundComponent extends Component
    with HasGameRef<ChallengeGame> {
  final List<Star> _stars = [];
  late Color _backgroundColor;
  late Color _starColor;
  late int _starCount;
  double _time = 0;
  final _random = math.Random();
  final List<Comet> _comets = [];
  static const int cometCount = 5;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Get theme data from the boss
    final theme = gameRef.currentBossTheme;
    _backgroundColor = Color(
        int.parse(theme['backgroundColor'].substring(1, 7), radix: 16) +
            0xFF000000);
    _starColor = Color(
        int.parse(theme['starColor'].substring(1, 7), radix: 16) + 0xFF000000);
    _starCount = theme['starCount'] as int;

    _initializeStars();
    _initializeComets();
  }

  void _initializeStars() {
    for (int i = 0; i < _starCount; i++) {
      _stars.add(Star(
        position: Vector2(
          _random.nextDouble() * gameRef.size.x,
          _random.nextDouble() * gameRef.size.y,
        ),
        speed: 20 + _random.nextDouble() * 30,
        size: 1 + _random.nextDouble() * 2,
        twinkleSpeed: 1 + _random.nextDouble() * 2,
        color: _starColor,
      ));
    }
  }

  void _initializeComets() {
    for (int i = 0; i < cometCount; i++) {
      _comets.add(Comet(
        position: Vector2(
          _random.nextDouble() * gameRef.size.x,
          -50,
        ),
        speed: 200 + _random.nextDouble() * 300,
        angle: math.pi / 4 + (_random.nextDouble() - 0.5) * 0.5,
      ));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    for (final star in _stars) {
      star.update(dt, _time);
      if (star.position.y > gameRef.size.y) {
        star.position.y = 0;
        star.position.x = _random.nextDouble() * gameRef.size.x;
      }
    }

    // Update comets
    for (final comet in _comets) {
      comet.update(dt);
      if (comet.position.y > gameRef.size.y + 50 ||
          comet.position.x < -50 ||
          comet.position.x > gameRef.size.x + 50) {
        comet.position.setValues(
          _random.nextDouble() * gameRef.size.x,
          -50,
        );
        comet.trail.clear();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Draw background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, gameRef.size.x, gameRef.size.y),
      Paint()..color = _backgroundColor,
    );

    // Draw stars with twinkle effect
    for (final star in _stars) {
      canvas.drawCircle(
        Offset(star.position.x, star.position.y),
        star.size,
        Paint()
          ..color = star.color.withOpacity(star.opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
      );
    }

    // Draw comets
    for (final comet in _comets) {
      if (comet.trail.isEmpty) continue;

      final cometPaint = Paint()
        ..color = Colors.white
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      for (int i = 0; i < comet.trail.length - 1; i++) {
        final opacity = i / comet.trail.length;
        cometPaint.color = Colors.white.withOpacity(opacity);

        canvas.drawLine(
          Offset(comet.trail[i].x, comet.trail[i].y),
          Offset(comet.trail[i + 1].x, comet.trail[i + 1].y),
          cometPaint,
        );
      }

      // Draw comet head
      final headPaint = Paint()
        ..color = Colors.white
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      canvas.drawCircle(
        Offset(comet.position.x, comet.position.y),
        3,
        headPaint,
      );
    }

    // Add additional visual effects based on the boss type
    _renderSpecialEffects(canvas);
  }

  void _renderSpecialEffects(Canvas canvas) {
    final bossId = gameRef.currentBossId;

    switch (bossId) {
      case 'fire_lord':
        _renderFireEffects(canvas);
        break;
      case 'ice_king':
        _renderIceEffects(canvas);
        break;
      case 'thunder_lord':
        _renderThunderEffects(canvas);
        break;
    }
  }

  void _renderFireEffects(Canvas canvas) {
    // Add floating embers
    for (int i = 0; i < 20; i++) {
      final x =
          math.sin(_time * (1 + i * 0.1)) * 50 + gameRef.size.x * (i / 20);
      final y = gameRef.size.y - ((_time * 50 + i * 30) % gameRef.size.y);

      canvas.drawCircle(
        Offset(x, y),
        2,
        Paint()
          ..color = Colors.orange.withOpacity(0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
  }

  void _renderIceEffects(Canvas canvas) {
    // Add floating snowflakes
    for (int i = 0; i < 30; i++) {
      final x =
          math.sin(_time * (0.5 + i * 0.05)) * 30 + gameRef.size.x * (i / 30);
      final y = (_time * 30 + i * 20) % gameRef.size.y;

      canvas.drawCircle(
        Offset(x, y),
        1.5,
        Paint()
          ..color = Colors.white.withOpacity(0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
      );
    }
  }

  void _renderThunderEffects(Canvas canvas) {
    // Add occasional lightning flashes
    if (_random.nextDouble() < 0.05) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, gameRef.size.x, gameRef.size.y),
        Paint()
          ..color = Colors.white.withOpacity(0.1)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }

    // Add electric arcs
    for (int i = 0; i < 5; i++) {
      if (_random.nextDouble() < 0.1) {
        final startX = _random.nextDouble() * gameRef.size.x;
        final path = Path()
          ..moveTo(startX, 0)
          ..lineTo(startX + _random.nextDouble() * 100 - 50, 50)
          ..lineTo(startX + _random.nextDouble() * 100 - 50, 100);

        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.purple.withOpacity(0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        );
      }
    }
  }
}
