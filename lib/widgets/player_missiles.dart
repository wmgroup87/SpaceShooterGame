import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../managers/missile_manager.dart';

class PlayerMissiles extends StatefulWidget {
  const PlayerMissiles({super.key});

  @override
  State<PlayerMissiles> createState() => _PlayerMissilesState();
}

class _PlayerMissilesState extends State<PlayerMissiles>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MissileManager>(
      builder: (missileManager) {
        final totalMissiles = missileManager.getTotalMissiles();
        final topMissile = missileManager.getMostAvailableMissile();
        final topMissileData = missileManager.availableMissiles[topMissile];

        return AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // تأثير الهالة
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange.withOpacity(0.3),
                        blurRadius: 15,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                ),

                // الحاوية الرئيسية
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        Colors.orange.withOpacity(0.4),
                        Colors.orange.withOpacity(0.2),
                      ],
                      radius: 0.8,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Colors.orange.withOpacity(0.8),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange.withOpacity(0.3),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // أيقونة الصاروخ
                        if (topMissileData != null)
                          Image.asset(
                            'assets/images/${topMissileData['sprite']}',
                            width: 30,
                            height: 35,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                              Icons.rocket_launch,
                              color: Colors.white,
                              size: 25,
                            ),
                          )
                        else
                          const Icon(
                            Icons.rocket_launch,
                            color: Colors.white,
                            size: 25,
                          ),

                        const SizedBox(height: 2),

                        // عدد الصواريخ
                        Text(
                          '$totalMissiles',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // مؤشر الترقية
                Positioned(
                  top: -8,
                  right: -8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Transform.translate(
                      offset: Offset(0, -1 * _animation.value * 3),
                      child: const Icon(
                        Icons.add_shopping_cart,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),
                ),

                // عدد الأنواع المتاحة
                Positioned(
                  bottom: -8,
                  left: -8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue[800],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: Text(
                      '${missileManager.getAvailableMissileIds().length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
