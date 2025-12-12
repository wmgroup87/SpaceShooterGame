import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:math' as math;
import '../controllers/player_controller.dart';
import '../screens/ship_upgrade_screen.dart';
import '../managers/game_manager.dart';

class PlayerShip extends StatefulWidget {
  const PlayerShip({super.key});

  @override
  State<PlayerShip> createState() => _PlayerShipState();
}

class _PlayerShipState extends State<PlayerShip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  final PlayerController playerController = Get.find<PlayerController>();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _animation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutSine,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _navigateToUpgradeScreen() {
    Get.to(() => ShipUpgradeScreen())?.then((_) {
      // Force a rebuild when returning from the upgrade screen
      setState(() {});
      // Notify game to update the ship
      final gameManager = Get.find<GameManager>();
      gameManager.update();

      // Log the current ship after update
      playerController.player.value.currentShip;
      // print('After upgrade, current ship: ${currentShip.id}');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // This will make the widget rebuild when player data changes
      playerController.player.value.currentShip;

      // Log the current ship being rendered

      return AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return GestureDetector(
            onTap: _navigateToUpgradeScreen,
            child: _buildShipContent(),
          );
        },
      );
    });
  }

  Widget _buildShipContent() {
    final currentShip = playerController.player.value.currentShip;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // تأثير الهالة حول السفينة
        Container(
          width: 130,
          height: 160,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
        ),

        // Player Ship
        Container(
          width: 120,
          height: 150,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [
                Colors.blue.withOpacity(0.3),
                Colors.blue.withOpacity(0.1),
              ],
              radius: 0.8,
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.blue.withOpacity(0.8),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Center(
            child: Image.asset(
              'assets/images/${currentShip.imagePath}',
              width: 100,
              height: 120,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.rocket,
                color: Colors.white,
                size: 60,
              ),
            ),
          ),
        ),

        // Upgrade Button
        Positioned(
          top: -10,
          right: -10,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Transform.translate(
              offset: Offset(0, -2 * math.sin(_animation.value * math.pi * 2)),
              child: const Icon(
                Icons.arrow_upward,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),

        // Ship Level
        Positioned(
          bottom: -10,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.blue[900],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Text(
              'Lv. ${playerController.player.value.level}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
