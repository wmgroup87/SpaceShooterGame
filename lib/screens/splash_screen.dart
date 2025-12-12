import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _starController;
  late AnimationController _shipController;
  late AnimationController _particleController;
  late AnimationController _textController;
  late AnimationController _progressController;
  late AnimationController _glowController;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _logoRotation;
  late Animation<double> _starAnimation;
  late Animation<double> _shipPosition;
  late Animation<double> _particleAnimation;
  late Animation<double> _textOpacity;
  late Animation<double> _glowPulse;

  final List<StarParticle> _stars = [];
  final List<FireParticle> _particles = [];
  final List<EnergyWave> _energyWaves = [];

  Timer? _loadingTimer;
  double _loadingProgress = 0.0;
  String _loadingText = 'جاري التحميل...';

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeParticles();
    _startLoading();
  }

  void _initializeAnimations() {
    // Logo animations
    _logoController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );

    _logoScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.elasticOut,
      ),
    );

    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _logoRotation = Tween<double>(begin: -0.5, end: 0.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: Curves.elasticOut,
      ),
    );

    // Star field animation
    _starController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _starAnimation =
        Tween<double>(begin: 0.0, end: 1.0).animate(_starController);

    // Ship animation
    _shipController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );

    _shipPosition = Tween<double>(begin: -200.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _shipController,
        curve: Curves.easeOutCubic,
      ),
    );

    // Particle system
    _particleController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _particleAnimation =
        Tween<double>(begin: 0.0, end: 1.0).animate(_particleController);

    // Text animation
    _textController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _textController,
        curve: Curves.easeIn,
      ),
    );

    // Progress bar animation
    _progressController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    );

    // Glow effect
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _glowPulse = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _glowController,
        curve: Curves.easeInOut,
      ),
    );
  }

  void _initializeParticles() {
    final random = math.Random();

    // Initialize stars
    for (int i = 0; i < 200; i++) {
      _stars.add(StarParticle(
        x: random.nextDouble() * Get.width,
        y: random.nextDouble() * Get.height,
        speed: 50 + random.nextDouble() * 100,
        size: 0.5 + random.nextDouble() * 2,
        brightness: random.nextDouble(),
      ));
    }

    // Initialize fire particles
    for (int i = 0; i < 50; i++) {
      _particles.add(FireParticle(
        x: Get.width / 2,
        y: Get.height / 2,
        speed: 20 + random.nextDouble() * 40,
        size: 2 + random.nextDouble() * 6,
        life: 1.0,
        angle: random.nextDouble() * math.pi * 2,
      ));
    }

    // Initialize energy waves
    for (int i = 0; i < 3; i++) {
      _energyWaves.add(EnergyWave(
        centerX: Get.width / 2,
        centerY: Get.height / 2,
        radius: 0,
        maxRadius: 200 + i * 50,
        speed: 80 + i * 20,
        opacity: 0.8 - i * 0.2,
      ));
    }
  }

  void _startLoading() {
    _logoController.forward();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _shipController.forward();
        _textController.forward();
        _progressController.forward();
      }
    });

    // Simulate loading process
    _loadingTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (mounted) {
        setState(() {
          _loadingProgress += 0.02;

          if (_loadingProgress >= 0.3 && _loadingProgress < 0.6) {
            _loadingText = 'تحميل الموارد...';
          } else if (_loadingProgress >= 0.6 && _loadingProgress < 0.9) {
            _loadingText = 'إعداد اللعبة...';
          } else if (_loadingProgress >= 0.9) {
            _loadingText = 'جاري الانتقال...';
          }

          if (_loadingProgress >= 1.0) {
            _loadingProgress = 1.0;
            timer.cancel();
            _navigateToHome();
          }
        });
      }
    });
  }

  void _navigateToHome() {
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) {
        Get.offAllNamed('/home');
      }
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _starController.dispose();
    _shipController.dispose();
    _particleController.dispose();
    _textController.dispose();
    _progressController.dispose();
    _glowController.dispose();
    _loadingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Animated background
          AnimatedBuilder(
            animation: _starAnimation,
            builder: (context, child) {
              return CustomPaint(
                painter: SpacePainter(
                  stars: _stars,
                  particles: _particles,
                  energyWaves: _energyWaves,
                  animationValue: _starAnimation.value,
                  particleValue: _particleAnimation.value,
                ),
                size: Size.infinite,
              );
            },
          ),

          // Gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.0,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.3),
                  Colors.black.withOpacity(0.8),
                ],
                stops: const [0.0, 0.7, 1.0],
              ),
            ),
          ),

          // Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo section
                AnimatedBuilder(
                  animation: _logoController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _logoScale.value,
                      child: Transform.rotate(
                        angle: _logoRotation.value,
                        child: Opacity(
                          opacity: _logoOpacity.value,
                          child: _buildLogo(),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 30),

                // Game title
                AnimatedBuilder(
                  animation: _textController,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _textOpacity.value,
                      child: _buildGameTitle(),
                    );
                  },
                ),

                const SizedBox(height: 60),

                // Flying ship
                AnimatedBuilder(
                  animation: _shipController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(_shipPosition.value, 0),
                      child: _buildFlyingShip(),
                    );
                  },
                ),

                const SizedBox(height: 80),

                // Loading section
                AnimatedBuilder(
                  animation: _progressController,
                  builder: (context, child) {
                    return _buildLoadingSection();
                  },
                ),
              ],
            ),
          ),

          // Glow effects
          AnimatedBuilder(
            animation: _glowController,
            builder: (context, child) {
              return _buildGlowEffects();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 150,
      height: 150,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Colors.blue.withOpacity(0.8),
            Colors.cyan.withOpacity(0.6),
            Colors.blue.withOpacity(0.4),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.5),
            blurRadius: 30,
            spreadRadius: 10,
          ),
        ],
      ),
      child: const Icon(
        Icons.rocket_launch,
        color: Colors.white,
        size: 80,
      ),
    );
  }

  Widget _buildGameTitle() {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Colors.cyan, Colors.blue, Colors.purple],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(bounds),
          child: const Text(
            'Space Shooter',
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFamily: 'Audiowide',
              shadows: [
                Shadow(
                  offset: Offset(2, 2),
                  blurRadius: 10,
                  color: Colors.black,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'لعبة الفضاء الرائعة',
          style: TextStyle(
            fontSize: 18,
            color: Colors.white70,
            fontWeight: FontWeight.w300,
          ),
        ),
      ],
    );
  }

  Widget _buildFlyingShip() {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [
            Colors.orange.withOpacity(0.8),
            Colors.red.withOpacity(0.6),
            Colors.transparent,
          ],
        ),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.rocket,
        color: Colors.white,
        size: 60,
      ),
    );
  }

  Widget _buildLoadingSection() {
    return Column(
      children: [
        // Loading text
        Text(
          _loadingText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(height: 20),

        // Progress bar
        Container(
          width: 250,
          height: 6,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: _loadingProgress,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(
                Colors.cyan.withOpacity(0.8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Progress percentage
        Text(
          '${(_loadingProgress * 100).toInt()}%',
          style: const TextStyle(
            color: Colors.cyan,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildGlowEffects() {
    return Positioned.fill(
      child: CustomPaint(
        painter: GlowEffectPainter(_glowPulse.value),
      ),
    );
  }
}

// Star particle class
class StarParticle {
  double x;
  double y;
  final double speed;
  final double size;
  final double brightness;

  StarParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.brightness,
  });

  void update(double dt) {
    y += speed * dt;
    if (y > Get.height + 10) {
      y = -10;
      x = math.Random().nextDouble() * Get.width;
    }
  }
}

// Fire particle class
class FireParticle {
  double x;
  double y;
  final double speed;
  final double size;
  double life;
  final double angle;

  FireParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.life,
    required this.angle,
  });

  void update(double dt) {
    x += math.cos(angle) * speed * dt;
    y += math.sin(angle) * speed * dt;
    life -= dt * 0.5;

    if (life <= 0) {
      // Reset particle
      x = Get.width / 2;
      y = Get.height / 2;
      life = 1.0;
    }
  }
}

// Energy wave class
class EnergyWave {
  final double centerX;
  final double centerY;
  double radius;
  final double maxRadius;
  final double speed;
  final double opacity;

  EnergyWave({
    required this.centerX,
    required this.centerY,
    required this.radius,
    required this.maxRadius,
    required this.speed,
    required this.opacity,
  });

  void update(double dt) {
    radius += speed * dt;
    if (radius > maxRadius) {
      radius = 0;
    }
  }
}

// Custom painter for space effects
class SpacePainter extends CustomPainter {
  final List<StarParticle> stars;
  final List<FireParticle> particles;
  final List<EnergyWave> energyWaves;
  final double animationValue;
  final double particleValue;

  SpacePainter({
    required this.stars,
    required this.particles,
    required this.energyWaves,
    required this.animationValue,
    required this.particleValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw stars
    final starPaint = Paint()..style = PaintingStyle.fill;

    for (final star in stars) {
      star.update(1 / 60); // 60 FPS

      starPaint.color = Colors.white.withOpacity(star.brightness *
          (0.5 + 0.5 * math.sin(animationValue * math.pi * 4 + star.x)));

      canvas.drawCircle(
        Offset(star.x, star.y),
        star.size *
            (0.5 + 0.5 * math.sin(animationValue * math.pi * 2 + star.y)),
        starPaint,
      );
    }

    // Draw energy waves
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (final wave in energyWaves) {
      wave.update(1 / 60);

      wavePaint.color = Colors.cyan
          .withOpacity(wave.opacity * (1 - wave.radius / wave.maxRadius));

      canvas.drawCircle(
        Offset(wave.centerX, wave.centerY),
        wave.radius,
        wavePaint,
      );
    }

    // Draw fire particles
    final particlePaint = Paint()..style = PaintingStyle.fill;

    for (final particle in particles) {
      particle.update(1 / 60);

      final colors = [Colors.orange, Colors.red, Colors.yellow];
      final colorIndex =
          (particleValue * colors.length).floor() % colors.length;

      particlePaint.color = colors[colorIndex].withOpacity(particle.life);

      canvas.drawCircle(
        Offset(particle.x, particle.y),
        particle.size * particle.life,
        particlePaint,
      );
    }

    // Draw nebula effect
    _drawNebula(canvas, size);
  }

  void _drawNebula(Canvas canvas, Size size) {
    final nebulaPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.8,
        colors: [
          Colors.purple.withOpacity(0.1),
          Colors.blue.withOpacity(0.05),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      nebulaPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// Glow effect painter
class GlowEffectPainter extends CustomPainter {
  final double pulseValue;

  GlowEffectPainter(this.pulseValue);

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..color = Colors.cyan.withOpacity(0.1 * pulseValue)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 50);

    // Draw corner glows
    canvas.drawCircle(
      Offset(0, 0),
      100 * pulseValue,
      glowPaint,
    );

    canvas.drawCircle(
      Offset(size.width, 0),
      100 * pulseValue,
      glowPaint,
    );

    canvas.drawCircle(
      Offset(0, size.height),
      100 * pulseValue,
      glowPaint,
    );

    canvas.drawCircle(
      Offset(size.width, size.height),
      100 * pulseValue,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
