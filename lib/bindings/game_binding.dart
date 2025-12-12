import 'package:get/get.dart';
import '../controllers/player_controller.dart';
import '../managers/game_manager.dart';
import '../managers/audio_manager.dart';
import '../managers/ad_manager.dart'; // إضافة استيراد مدير الإعلانات

class GameBinding extends Bindings {
  @override
  void dependencies() async {
    // تهيئة PlayerController
    final playerController = PlayerController();
    await playerController.init();
    Get.put(playerController, permanent: true);

    // تهيئة GameManager
    Get.put(GameManager(), permanent: true);

    // تهيئة AudioManager
    Get.put(AudioManager(), permanent: true);

    // تهيئة AdManager
    Get.put(AdManager(), permanent: true);
  }
}
