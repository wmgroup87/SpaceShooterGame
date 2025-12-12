import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';

class PlayerAchievements extends StatefulWidget {
  const PlayerAchievements({super.key});

  @override
  State<PlayerAchievements> createState() => _PlayerMissilesState();
}

class _PlayerMissilesState extends State<PlayerAchievements>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final PlayerController playerController = Get.find<PlayerController>();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Player Missiles
        Container(
          width: 60,
          height: 65,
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
            child: Icon(Icons.emoji_events),
            //  Image.asset(
            //   'assets/images/missile_drone.png',
            //   width: 70,
            //   height: 70,
            //   fit: BoxFit.contain,
            // ),
          ),
        ),
      ],
    );
  }
}
