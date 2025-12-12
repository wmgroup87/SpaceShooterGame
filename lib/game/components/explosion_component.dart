import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';

class ExplosionComponent extends SpriteAnimationComponent
    with HasGameRef<FlameGame> {
  // قائمة الجزيئات للانفجار
  final List<ExplosionParticle> _particles = [];
  final Random _random = Random();
  bool _isInitialized = false;

  ExplosionComponent({
    required Vector2 position,
    required Vector2 size,
  }) : super(
          position: position,
          size: Vector2(80, 80),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    if (_isInitialized) return;
    _isInitialized = true;

    try {
      // إنشاء جزيئات الانفجار
      for (int i = 0; i < 30; i++) {
        final angle = _random.nextDouble() * 2 * pi;
        final speed = _random.nextDouble() * 60 + 30;
        final size = _random.nextDouble() * 5 + 2;
        final lifetime = _random.nextDouble() * 0.6 + 0.2;

        _particles.add(ExplosionParticle(
          position: Vector2(0, 0),
          velocity: Vector2(cos(angle) * speed, sin(angle) * speed),
          size: size,
          color: _getRandomExplosionColor(),
          lifetime: lifetime,
        ));
      }

      // إنشاء الرسوم المتحركة
      final List<Sprite> sprites = [];
      for (int i = 0; i < 6; i++) {
        sprites.add(await _createExplosionSprite(i / 6));
      }

      animation = SpriteAnimation.spriteList(
        sprites,
        stepTime: 0.09,
        loop: false,
      );

      // إزالة المكون بعد انتهاء الانفجار
      removeOnFinish = true;

      await super.onLoad();
    } catch (e) {
      debugPrint('Error in ExplosionComponent onLoad: $e');
      rethrow;
    }
  }

  @override
  void update(double dt) {
    if (!_isInitialized) return;

    super.update(dt);

    // تحديث جزيئات الانفجار
    for (final particle in _particles) {
      particle.update(dt);
    }

    // إزالة الجزيئات المنتهية
    _particles.removeWhere((particle) => particle.isDead);
  }

  @override
  void render(Canvas canvas) {
    if (!_isInitialized) return;

    // رسم توهج خلفي للانفجار
    final glowPaint = Paint()
      ..color = Colors.orange.withOpacity(0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);

    if (animation != null && animation!.frames.isNotEmpty) {
      final progress =
          animationTicker?.currentIndex ?? 0 / (animation?.frames.length ?? 1);
      canvas.drawCircle(
          Offset(size.x / 2, size.y / 2), size.x / 3 * progress, glowPaint);
    }

    // رسم الجزيئات
    for (final particle in _particles) {
      particle.render(canvas);
    }

    // رسم الانفجار الأساسي
    super.render(canvas);
  }

  Future<Sprite> _createExplosionSprite(double progress) async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final size = Vector2(80, 80);
    final center = Offset(size.x / 2, size.y / 2);
    final radius = size.x / 3;

    // رسم دائرة متوهجة
    final Paint glowPaint = Paint()
      ..color = Colors.orange.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(center, radius * (1 - progress), glowPaint);

    // رسم الحلقة الخارجية
    final Paint ringPaint = Paint()
      ..color = Colors.red.withOpacity(1 - progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius * (1 + progress), ringPaint);

    // رسم النواة
    final Paint corePaint = Paint()
      ..color = Colors.yellow.withOpacity(1 - progress)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * (0.5 - progress * 0.3), corePaint);

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.x.toInt(), size.y.toInt());
    return Sprite(image);
  }

  Color _getRandomExplosionColor() {
    final colors = [
      Colors.red,
      Colors.orange,
      Colors.yellow,
      Colors.white,
    ];
    return colors[_random.nextInt(colors.length)];
  }
}

// فئة لجزيئات الانفجار
class ExplosionParticle {
  Vector2 position;
  Vector2 velocity;
  double size;
  Color color;
  double lifetime;
  double age = 0;

  ExplosionParticle({
    required this.position,
    required this.velocity,
    required this.size,
    required this.color,
    required this.lifetime,
  });

  bool get isDead => age >= lifetime;

  void update(double dt) {
    position += velocity * dt;
    velocity *= 0.95; // تباطؤ تدريجي
    age += dt;
  }

  void render(Canvas canvas) {
    final opacity = 1.0 - (age / lifetime);
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
        Offset(position.x, position.y),
        size * (1.0 - age / lifetime), // تقليص الحجم مع الوقت
        paint);
  }
}
