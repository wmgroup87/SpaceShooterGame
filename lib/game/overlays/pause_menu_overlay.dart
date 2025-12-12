import 'dart:ui';
import 'package:flutter/material.dart';
import '../space_shooter_game.dart';
import 'package:get/get.dart';
import '../../screens/home_screen.dart';

class PauseMenuOverlay extends StatelessWidget {
  final SpaceShooterGame game;

  const PauseMenuOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    // الحصول على بيانات اللعبة
    final gameData = game.getGameData();

    return Center(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
        child: Card(
          color: Colors.black.withOpacity(0.7),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Colors.blueAccent, width: 2),
          ),
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // عنوان القائمة
                const Text(
                  'إيقاف مؤقت',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 10),

                // معلومات اللعبة
                const Divider(color: Colors.blueAccent),
                _buildGameInfoRow('المستوى', '${gameData['level']}'),
                _buildGameInfoRow('النقاط', '${gameData['score']}'),
                _buildGameInfoRow('المجوهرات', '${gameData['gems']}'),
                const Divider(color: Colors.blueAccent),

                const SizedBox(height: 20),

                // أزرار التحكم
                _buildMenuButton(
                  icon: Icons.play_arrow,
                  text: 'استئناف',
                  color: Colors.green,
                  onPressed: game.resumeGame,
                ),

                const SizedBox(height: 10),

                _buildMenuButton(
                  icon: Icons.refresh,
                  text: 'إعادة تشغيل',
                  color: Colors.orange,
                  onPressed: game.restart,
                ),

                const SizedBox(height: 10),

                _buildMenuButton(
                  icon: Icons.home,
                  text: 'الصفحة الرئيسية',
                  color: Colors.red,
                  onPressed: () {
                    game.overlays.clear();
                    Get.offAll(() => HomeScreen());
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGameInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton({
    required IconData icon,
    required String text,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: Icon(icon),
        label: Text(
          text,
          style: const TextStyle(fontSize: 16),
        ),
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
