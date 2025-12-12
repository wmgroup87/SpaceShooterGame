import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../space_shooter_game.dart';

// Custom background elements
class Star {
  final SpaceShooterGame gameRef;
  final math.Random _random = math.Random();
  Vector2 position;
  final double speed;
  final double size;
  final double twinkleSpeed;
  final Color _baseColor;
  late bool _hasGlow;
  late double _streakFactor;
  double _opacity = 1000.0;
  double currentSize = 1000.0;
  double time = 0.0;

  Star({
    required this.gameRef,
    required this.position,
    required this.speed,
    required this.size,
    required this.twinkleSpeed,
    Color? baseColor,
    bool? hasGlow,
    double? streakFactor,
  }) : _baseColor = baseColor ?? _generateStarColor() {
    _hasGlow = hasGlow ?? _random.nextDouble() > 0.7;
    _streakFactor = streakFactor ?? _random.nextDouble() * 0.05;
  }

  static Color _generateStarColor() {
    final random = math.Random();
    final colorType = random.nextInt(10);

    if (colorType < 5) {
      // 50% white stars
      return Colors.white;
    } else if (colorType < 7) {
      // 20% blue stars
      return const Color(0xFFADD8E6);
    } else if (colorType < 9) {
      // 20% yellow stars
      return const Color(0xFFFFFACD);
    } else {
      // 10% red stars
      return const Color(0xFFFFCCCB);
    }
  }

  void update(double dt, double time) {
    this.time = time;
    _opacity = (math.sin(time * twinkleSpeed * 1.5) + 1) / 2 * 0.8 + 0.2;
    final sizeVariation = math.sin(time * twinkleSpeed * 2) * 5.5 + 5.5;
    currentSize = size * (0.4 + sizeVariation * 0.06);

    // Move star downward based on its speed
    position.y += speed * dt;

    // Reset star to top when it goes off screen
    if (position.y > gameRef.size.y + 20) {
      position.y = -20;
      position.x = _random.nextDouble() * gameRef.size.x;
    }
  }

  void render(Canvas canvas) {
    // Calculate speed effect (star streaks at high speeds)
    final speedEffect = (speed / 50000.0) * _streakFactor;
    final streakLength = math.max(0.0, speedEffect * 5.0);

    // Draw streak effect for fast-moving stars
    if (streakLength > 0.2) {
      final streakPaint = Paint()
        ..color = _baseColor.withValues(alpha: _opacity * 0.5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.0);

      final path = Path()
        ..moveTo(position.x, position.y)
        ..lineTo(position.x, position.y - streakLength * 10);

      canvas.drawPath(path, streakPaint);
    }

    // Draw star glow (for special stars only)
    if (_hasGlow) {
      final glowPaint = Paint()
        ..color = _baseColor.withValues(alpha: _opacity * 0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, currentSize * 4);

      canvas.drawCircle(
          Offset(position.x, position.y), currentSize * 2.5, glowPaint);
    }

    // Draw the star itself
    final starPaint = Paint()
      ..color = _baseColor.withValues(alpha: _opacity)
      ..maskFilter =
          MaskFilter.blur(BlurStyle.normal, currentSize > 1.5 ? 2.0 : 1.0);

    // Draw the star with varying size
    canvas.drawCircle(Offset(position.x, position.y),
        currentSize * (1 + math.sin(time * 3) * 0.1), starPaint);
  }
}

class BackgroundComponent extends Component with HasGameRef<SpaceShooterGame> {
  // Random number generator for background elements
  final _random = math.Random();
  double _time = 0.0;

  // Background elements
  final List<Star> _stars = [];
  final List<Comet> _comets = [];
  final List<SpaceDebris> _debris = [];
  final List<EnergyWave> _energyWaves = [];
  final List<CosmicDust> _cosmicDust = [];

  @override
  Future<void> onLoad() async {
    super.onLoad();
    _initializeStars(110);
    _initializeComets(30);
    _initializeDebris(30);
    _initializeEnergyWaves(3);
    _initializeCosmicDust(50);
  }

  void _initializeStars(int count) {
    _stars.clear();
    final random = math.Random();
    for (int i = 0; i < count; i++) {
      _stars.add(Star(
        gameRef: gameRef,
        position: Vector2(
          random.nextDouble() * gameRef.size.x,
          random.nextDouble() * gameRef.size.y,
        ),
        speed: 100 + random.nextDouble() * 200, // Random speed between 100-300
        size: 1.0 + random.nextDouble() * 3.0,
        twinkleSpeed: 1.0 + random.nextDouble() * 2.0, // Random twinkle speed
        baseColor:
            Colors.white.withValues(alpha: 0.8 + random.nextDouble() * 0.2),
        hasGlow: random.nextDouble() > 0.7,
        streakFactor: random.nextDouble() * 0.05,
      ));
    }
  }

  void _initializeComets(int count) {
    _comets.clear();
    for (int i = 0; i < count; i++) {
      _comets.add(Comet(
        position: Vector2(
          _random.nextDouble() * gameRef.size.x,
          _random.nextDouble() * gameRef.size.y,
        ),
        speed: 1000 + _random.nextDouble() * 2000,
        angle: _random.nextDouble() * math.pi * 2,
        length: 20.0 + _random.nextDouble() * 30.0,
      ));
    }
  }

  void _initializeDebris(int count) {
    _debris.clear();
    for (int i = 0; i < count; i++) {
      _debris.add(SpaceDebris(
        position: Vector2(
          _random.nextDouble() * gameRef.size.x,
          _random.nextDouble() * gameRef.size.y,
        ),
        speed:
            500 + _random.nextDouble() * 100, // Random speed between 50 and 150
        rotationSpeed:
            0.5 + _random.nextDouble() * 2.0, // Random rotation speed
        size: 1.0 + _random.nextDouble() * 3.0,
      ));
    }
  }

  void _initializeEnergyWaves(int count) {
    _energyWaves.clear();
    for (int i = 0; i < count; i++) {
      _energyWaves.add(EnergyWave(
        position: Vector2(
          _random.nextDouble() * gameRef.size.x,
          _random.nextDouble() * gameRef.size.y,
        ),
        radius: 10.0,
        speed: 20.0 + _random.nextDouble() * 30.0,
        size: 50.0 + _random.nextDouble() * 100.0,
        color: _getRandomEnergyColor(),
      ));
    }
  }

  void _initializeCosmicDust(int count) {
    _cosmicDust.clear();
    for (int i = 0; i < count; i++) {
      _cosmicDust.add(CosmicDust(
        position: Vector2(
          _random.nextDouble() * gameRef.size.x,
          _random.nextDouble() * gameRef.size.y,
        ),
        speed: 10 + _random.nextDouble() * 40,
        baseOpacity: 0.3 + _random.nextDouble() * 0.5,
        size: 1.0 + _random.nextDouble() * 2.0,
      ));
    }
  }

  Color _getRandomEnergyColor() {
    final colors = [
      Colors.blue.withOpacity(0.5),
      Colors.purple.withOpacity(0.5),
      Colors.cyan.withOpacity(0.5),
      Colors.pink.withOpacity(0.5),
    ];
    return colors[_random.nextInt(colors.length)];
  }

  @override
  void update(double dt) {
    _time += dt;

    for (final star in _stars) {
      star.update(dt, _time);
    }

    for (final comet in _comets) {
      comet.update(dt);
      if (comet.position.x < -50 ||
          comet.position.y < -50 ||
          comet.position.y > gameRef.size.y + 50) {
        comet.position.setValues(
          gameRef.size.x + 50,
          _random.nextDouble() * gameRef.size.y,
        );
      }
    }

    for (final debris in _debris) {
      debris.update(dt);
      if (debris.position.x < -500 ||
          debris.position.y < -500 ||
          debris.position.y > gameRef.size.y + 50) {
        debris.position.setValues(
          gameRef.size.x + 50,
          _random.nextDouble() * gameRef.size.y,
        );
      }
    }

    for (final wave in _energyWaves) {
      wave.update(dt);
    }

    for (final dust in _cosmicDust) {
      dust.update(dt, _time);
      if (dust.position.x < -50) {
        dust.position.x = gameRef.size.x + 50;
        dust.position.y = _random.nextDouble() * gameRef.size.y;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final size = gameRef.size;
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);

    // Draw space background
    final backgroundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF0A0B30),
          const Color(0xFF000000),
        ],
      ).createShader(rect);

    canvas.drawRect(rect, backgroundPaint);

    for (final star in _stars) {
      star.render(canvas);
    }

    for (final comet in _comets) {
      comet.render(canvas);
    }

    for (final debris in _debris) {
      debris.render(canvas);
    }

    for (final wave in _energyWaves) {
      wave.render(canvas);
    }

    for (final dust in _cosmicDust) {
      dust.render(canvas);
    }

    // Draw subtle glow in the center
    final glowEffect = Paint()
      ..color = Colors.blue.withOpacity(0.05)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 100);
    canvas.drawCircle(
      Offset(size.x * 0.5, size.y * 0.5),
      size.x * 0.8,
      glowEffect,
    );
  }
}

class Comet {
  Vector2 position;
  final double speed;
  final double angle;
  final double length;
  final List<Vector2> _trail = [];
  final math.Random _random = math.Random();

  Comet({
    required this.position,
    required this.speed,
    required this.angle,
    required this.length,
  });

  void update(double dt) {
    position.x += speed * dt;
    position.y += math.sin(angle) * dt * 100;
    _trail.add(position.clone());
    if (_trail.length > 20) {
      _trail.removeAt(0);
    }
  }

  void render(Canvas canvas) {
    final paint = Paint()
      ..color = _getRandomCometColor()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    for (int i = 0; i < _trail.length - 1; i++) {
      final opacity = i / _trail.length;
      paint.color = _getRandomCometColor().withValues(alpha: opacity);
      canvas.drawLine(
        Offset(_trail[i].x, _trail[i].y),
        Offset(_trail[i + 1].x, _trail[i + 1].y),
        paint,
      );
    }
  }

  Color _getRandomCometColor() {
    final colors = [
      Colors.cyan,
      Colors.blue,
      Colors.purple,
      Colors.pink,
    ];
    return colors[_random.nextInt(colors.length)];
  }
}

class SpaceDebris {
  Vector2 position;
  final double speed;
  final double rotationSpeed;
  final double size;
  double _angle = 0;

  SpaceDebris({
    required this.position,
    required this.speed,
    required this.rotationSpeed,
    required this.size,
  });

  void update(double dt) {
    _angle += rotationSpeed * dt;
    position.y += speed * dt;
  }

  void render(Canvas canvas) {
    final paint = Paint()
      ..color = Colors.grey.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;

    canvas.save();
    canvas.translate(position.x, position.y);
    canvas.rotate(_angle);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: size, height: size),
      paint,
    );
    canvas.restore();
  }
}

class EnergyWave {
  Vector2 position;
  double radius;
  final double speed;
  final double size;
  final Color color;
  final math.Random _random = math.Random();

  EnergyWave({
    required this.position,
    required this.radius,
    required this.speed,
    required this.size,
    required this.color,
  });

  void update(double dt) {
    radius += speed * dt;
  }

  void reset() {
    radius = 50;
    position = Vector2(
      _random.nextDouble() * 800,
      _random.nextDouble() * 600,
    );
  }

  void render(Canvas canvas) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    canvas.drawCircle(Offset(position.x, position.y), radius, paint);
  }
}

class CosmicDust {
  Vector2 position;
  final double speed;
  final double baseOpacity;
  final double size;
  double _opacityVariation = 0;
  final math.Random _random = math.Random();

  CosmicDust({
    required this.position,
    required this.speed,
    required this.baseOpacity,
    required this.size,
  });

  void update(double dt, double time) {
    _opacityVariation = math.sin(time * 2 + position.x * 0.01) * 0.2;
    position.x += math.sin(time * 3 + position.y * 0.01) * 0.5;
  }

  void resetPosition(double maxWidth) {
    position = Vector2(
      _random.nextDouble() * maxWidth,
      -10 - _random.nextDouble() * 50,
    );
  }

  void render(Canvas canvas) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: baseOpacity + _opacityVariation)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 2);

    canvas.drawCircle(
      Offset(position.x, position.y),
      size * (1 + math.sin(_opacityVariation * 2)),
      paint,
    );
  }
}
