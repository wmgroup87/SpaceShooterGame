import 'package:flame/components.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/game/space_shooter_game.dart';

import '../../controllers/game_controller.dart';

class Gem extends SpriteComponent with HasGameRef<SpaceShooterGame> {
  final int value;

  Gem({required this.value});

  // ... الكود الموجود ...

  void collect() {
    // إرسال حدث جمع الجوهرة
    final gameController = Get.find<GameController>();
    gameController.onGemCollected(value);

    removeFromParent();
  }
}
