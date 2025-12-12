import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:flutter_animate/flutter_animate.dart';

class LevelsScreen extends StatelessWidget {
  const LevelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final playerController = Get.find<PlayerController>();
    
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'المراحل',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Audiowide',
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
      ),
      body: Stack(
        children: [
          // Animated Space Background
          const SpaceBackground(),

          // Levels Grid
          GetBuilder<PlayerController>(
            builder: (controller) {
              final currentLevel = controller.player.value.level;
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 32,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.8,
                ),
                itemCount: 150,
                itemBuilder: (context, index) {
                  final levelNumber = index + 1;
                  return LevelCircle(
                    levelNumber: levelNumber,
                    isUnlocked: levelNumber <= currentLevel,
                    isCompleted: playerController.player.value.completedLevels.contains(levelNumber),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class SpaceBackground extends StatefulWidget {
  const SpaceBackground({super.key});

  @override
  State<SpaceBackground> createState() => _SpaceBackgroundState();
}

class _SpaceBackgroundState extends State<SpaceBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Star> _stars = [];
  final _random = math.Random();
  final List<Nebula> _nebulas = [];

  @override
  void initState() {
    super.initState();
    // Create stars with different sizes and colors
    for (int i = 0; i < 150; i++) {
      _stars.add(Star(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        size: _random.nextDouble() * 1.5 + 0.5,
        brightness: _random.nextDouble() * 0.5 + 0.3,
        speed: _random.nextDouble() * 0.1 + 0.05,
        color: _getRandomStarColor(),
      ));
    }

    // Create nebulas
    for (int i = 0; i < 3; i++) {
      _nebulas.add(Nebula(
        x: _random.nextDouble() * 0.8 + 0.1,
        y: _random.nextDouble() * 0.8 + 0.1,
        size: _random.nextDouble() * 0.3 + 0.1,
        color: _getRandomNebulaColor(),
      ));
    }

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat();
  }

  Color _getRandomStarColor() {
    final colors = [
      Colors.white,
      const Color(0xFF64B5F6), // Light blue
      const Color(0xFF9575CD), // Light purple
      const Color(0xFF4FC3F7), // Cyan
      const Color(0xFFFFB74D), // Amber
    ];
    return colors[_random.nextInt(colors.length)].withOpacity(0.8);
  }

  Color _getRandomNebulaColor() {
    final colors = [
      const Color(0xFF1A237E).withOpacity(0.4), // Deep blue
      const Color(0xFF4A148C).withOpacity(0.4), // Deep purple
      const Color(0xFF0D47A1).withOpacity(0.4), // Dark blue
    ];
    return colors[_random.nextInt(colors.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: SpacePainter(_stars, _nebulas, _controller.value),
          size: Size.infinite,
        );
      },
    );
  }
}

class Star {
  double x;
  double y;
  final double size;
  final double brightness;
  final double speed;
  final Color color;

  Star({
    required this.x,
    required this.y,
    required this.size,
    required this.brightness,
    required this.speed,
    required this.color,
  });
}

class Nebula {
  final double x;
  final double y;
  final double size;
  final Color color;

  Nebula({
    required this.x,
    required this.y,
    required this.size,
    required this.color,
  });
}

class SpacePainter extends CustomPainter {
  final List<Star> stars;
  final List<Nebula> nebulas;
  final double animation;
  final Paint _paint = Paint()..isAntiAlias = true;

  SpacePainter(this.stars, this.nebulas, this.animation);

  @override
  void paint(Canvas canvas, Size size) {
    // Draw deep space gradient background
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final gradient = RadialGradient(
      center: Alignment.center,
      radius: 1.0,
      colors: [
        const Color(0xFF0F0C29), // Deep space blue
        const Color(0xFF24243E), // Dark purple
        Colors.black,
      ],
      stops: const [0.1, 0.5, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));

    // Draw distant galaxies (subtle)
    _paint.color = Colors.white.withOpacity(0.03);
    for (int i = 0; i < 10; i++) {
      canvas.drawCircle(
        Offset(size.width * (i * 0.1 + 0.05), size.height * 0.15),
        size.width * 0.1,
        _paint,
      );
    }

    // Draw nebulas
    for (final nebula in nebulas) {
      final center = Offset(
        size.width * (nebula.x + math.sin(animation * 0.2) * 0.02),
        size.height * (nebula.y + math.cos(animation * 0.15) * 0.02),
      );
      final radius = size.width * nebula.size;

      // Glow effect
      _paint.color = nebula.color.withOpacity(0.15);
      canvas.drawCircle(center, radius * 2, _paint);

      _paint.color = nebula.color.withOpacity(0.1);
      canvas.drawCircle(center, radius * 3, _paint);

      // Main nebula
      _paint.color = nebula.color.withOpacity(0.2);
      canvas.drawCircle(center, radius, _paint);
    }

    // Draw stars
    for (final star in stars) {
      // Update star position with parallax effect
      star.y = (star.y + star.speed * animation) % 1.0;

      // Twinkle effect
      final twinkle = (math.sin(animation * 5 + star.x * 10) + 1) / 2;
      _paint.color =
          star.color.withOpacity(star.brightness * (0.7 + twinkle * 0.3));

      // Draw star with subtle glow
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.size * 1.5,
        _paint..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );

      // Star core
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.size,
        _paint..color = star.color.withOpacity(1.0),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class LevelCircle extends StatelessWidget {
  final int levelNumber;
  final bool isUnlocked;
  final bool isCompleted;
  late final PlayerController playerController;

  LevelCircle({
    super.key,
    required this.levelNumber,
    required this.isUnlocked,
    required this.isCompleted,
  }) {
    playerController = Get.find<PlayerController>();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Level Badge with 3D effect
        Container(
          width: 90,
          height: 90,
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Shadow
              if (isUnlocked)
                Positioned(
                  bottom: 2,
                  child: Container(
                    width: 75,
                    height: 75,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF00B4FF).withOpacity(0.5),
                          blurRadius: isCompleted ? 20 : 10,
                          spreadRadius: isCompleted ? 5 : 2,
                        ),
                      ],
                    ),
                  ),
                ),

              // Main Circle with 3D effect
              Transform(
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateX(0.1)
                  ..rotateY(0.1),
                alignment: FractionalOffset.center,
                child: Container(
                  width: 75,
                  height: 75,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isUnlocked
                        ? RadialGradient(
                            colors: isCompleted
                                ? [
                                    const Color(0xFFFFD700),
                                    const Color(0xFFFFA500),
                                    const Color(0xFFFF8C00),
                                  ]
                                : [
                                    const Color(0xFF00B4FF),
                                    const Color(0xFF0062FF),
                                    const Color(0xFF0038A8),
                                  ],
                            center: const Alignment(-0.2, -0.2),
                            radius: 0.8,
                          )
                        : RadialGradient(
                            colors: [
                              Colors.grey[800]!,
                              Colors.grey[900]!,
                            ],
                            center: Alignment.center,
                            radius: 0.8,
                          ),
                    border: Border.all(
                      color: isCompleted
                          ? Colors.amber.withOpacity(0.8)
                          : isUnlocked
                              ? Colors.white.withOpacity(0.3)
                              : Colors.grey[700]!,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isUnlocked
                            ? (isCompleted
                                ? Colors.amber.withOpacity(0.3)
                                : const Color(0xFF00B4FF).withOpacity(0.3))
                            : Colors.transparent,
                        blurRadius: 15,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: isUnlocked ? () => _onLevelTap(context) : null,
                      customBorder: const CircleBorder(),
                      child: Stack(
                        children: [
                          // Glow effect
                          if (isUnlocked)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      Colors.white.withOpacity(0.1),
                                      Colors.transparent,
                                    ],
                                    radius: 0.7,
                                  ),
                                ),
                              ),
                            ),

                          // Level number
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  levelNumber.toString(),
                                  style: TextStyle(
                                    color: isUnlocked
                                        ? Colors.white
                                        : Colors.grey[600],
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'Audiowide',
                                    shadows: [
                                      if (isUnlocked)
                                        const Shadow(
                                          color: Colors.black45,
                                          blurRadius: 2,
                                          offset: Offset(1, 1),
                                        ),
                                    ],
                                  ),
                                ),
                                if (!isUnlocked)
                                  Icon(
                                    Icons.lock_outline,
                                    color: Colors.grey[600],
                                    size: 16,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                    .animate(
                      onPlay: (controller) => controller.repeat(reverse: true),
                    )
                    .scale(
                      duration: const Duration(seconds: 2),
                      begin: Offset(
                          isUnlocked ? 1.0 : 0.9, isUnlocked ? 1.0 : 0.9),
                      end: Offset(
                          isUnlocked ? 1.05 : 0.9, isUnlocked ? 1.05 : 0.9),
                      curve: Curves.easeInOut,
                    ),
              ),

              // Stars for completed levels
              if (isCompleted)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.star,
                      color: Colors.amber,
                      size: 16,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _completeLevel() async {
    await playerController.completeLevel(levelNumber);
    
    // Trigger UI update
    playerController.update();
  }

  void _onLevelTap(BuildContext context) {
    // Play tap sound
    // AudioManager.instance.playSound('button_tap.wav');
    
    // Mark level as completed if it's unlocked and not already completed
    if (isUnlocked && !isCompleted) {
      _completeLevel();
    }

    // Show level info dialog with animation
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black.withOpacity(0.7),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, anim1, anim2) {
        return AlertDialog(
          backgroundColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          elevation: 0,
          content: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1A237E),
                  Color(0xFF0D47A1),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.blueAccent.withOpacity(0.5),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blueAccent.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Level Title
                Text(
                  'المرحلة $levelNumber',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Audiowide',
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),

                const SizedBox(height: 20),

                // Status Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? Colors.amber.withOpacity(0.2)
                        : Colors.blue.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isCompleted ? Colors.amber : Colors.blueAccent,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCompleted
                            ? Icons.check_circle
                            : Icons.videogame_asset,
                        color: isCompleted ? Colors.amber : Colors.blueAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isCompleted ? 'مكتملة' : 'غير مكتملة',
                        style: TextStyle(
                          color: isCompleted ? Colors.amber : Colors.blueAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Level Info
                if (levelNumber % 3 == 0) ...[
                  const Text(
                    '⚡ مرحلة رئيسية',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'ستواجه زعيماً قوياً في هذه المرحلة!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Difficulty Indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 12,
                      height: 4,
                      decoration: BoxDecoration(
                        color: index < (levelNumber % 3) + 1
                            ? Colors.orange
                            : Colors.grey[800],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }),
                ),
                Text(
                  _getDifficultyText(levelNumber),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 24),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Cancel Button
                    TextButton(
                      onPressed: () => Get.back(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        backgroundColor: Colors.red.withOpacity(0.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.red.withOpacity(0.5)),
                        ),
                      ),
                      child: const Text(
                        'إلغاء',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    // Start Button
                    ElevatedButton(
                      onPressed: () {
                        // Play start sound
                        // AudioManager.instance.playSound('level_start.wav');
                        Get.back();
                        Get.toNamed(
                          '/game',
                          arguments: {'selectedLevel': levelNumber},
                          // Removed unsupported transition parameter
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        backgroundColor: Colors.greenAccent[700],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 5,
                        shadowColor: Colors.greenAccent.withOpacity(0.5),
                      ),
                      child: const Text(
                        'ابدأ اللعب',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: anim1.value,
          child: child,
        );
      },
    );
  }

  String _getDifficultyText(int level) {
    if (level % 3 == 0) return 'صعوبة: صعبة';
    if (level % 2 == 0) return 'صعوبة: متوسطة';
    return 'صعوبة: سهلة';
  }
}
