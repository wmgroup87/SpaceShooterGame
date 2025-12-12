import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/screens/gems_shop_screen.dart';
import 'package:space_shooter_game/screens/settings_screen.dart'; // إضافة استيراد صفحة الإعدادات
import '../managers/game_manager.dart';

class TopBar extends StatelessWidget {
  const TopBar({super.key});

  // Helper method to format numbers with thousands separators
  String _formatNumber(int number) {
    // Convert number to string and add thousands separators
    String numberStr = number.toString();
    String result = '';
    int length = numberStr.length;

    for (int i = 0; i < length; i++) {
      // Add thousands separator every 3 digits from right
      if (i > 0 && (length - i) % 3 == 0) {
        result += ',';
      }
      result += numberStr[i];
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final gameManager = Get.find<GameManager>();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.indigo.withOpacity(0.2),
            Colors.blue.withOpacity(0.2),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Gems counter
          Flexible(
            child: InkWell(
              onTap: () => Get.to(() => GemsShopScreen()),
              child: Obx(() {
                final gems = gameManager.gemsRx.value;
                return _buildInfoItem(
                  Icons.diamond,
                  _formatNumber(gems),
                  Colors.amber,
                  Icons.add,
                  Colors.blue,
                  18,
                );
              }),
            ),
          ),

          // Settings button
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            child: IconButton(
              icon: const Icon(Icons.settings, color: Colors.white, size: 26),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () {
                Get.to(() => const SettingsScreen());
              },
            ),
          ),

          // Score counter
          Flexible(
            child: Obx(() {
              final score = gameManager.scoreRx.value;
              return _buildInfoItem(
                Icons.star,
                _formatNumber(score),
                Colors.orange,
                Icons.add,
                Colors.transparent,
                1,
              );
            }),
          ),
        ],
      ),
    );
  }

  // Build info item with icon, value, and optional secondary icon
  Widget _buildInfoItem(IconData icon, String value, Color color,
      IconData icon2, Color iconColor, double iconSize) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.black.withOpacity(0.7),
            Colors.black.withOpacity(0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.7), width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 8,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 6),
          Icon(icon2, color: iconColor, size: iconSize),
        ],
      ),
    );
  }
}
