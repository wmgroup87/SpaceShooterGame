import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/player_controller.dart';

class AssistantShips extends StatelessWidget {
  final PlayerController playerController = Get.find<PlayerController>();

  AssistantShips({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildAssistantShip(Colors.lightBlue),
        const SizedBox(width: 50),
        _buildAssistantShip(Colors.lightBlue),
      ],
    );
  }

  Widget _buildAssistantShip(Color color) {
    return Container(
      width: 60,
      height: 80,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Center(
        child: Icon(
          Icons.rocket_launch,
          color: Colors.white,
          size: 40,
        ),
      ),
    );
  }
}
