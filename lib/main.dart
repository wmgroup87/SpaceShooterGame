import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:space_shooter_game/firebase_options.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart';
import 'package:space_shooter_game/managers/purchase_manager.dart';
import 'package:space_shooter_game/managers/mock_purchase_manager.dart';
import 'package:space_shooter_game/screens/debug_remote_config_screen.dart';
import 'package:space_shooter_game/screens/game_screen.dart';
import 'package:space_shooter_game/screens/levels_screen.dart';
import 'package:space_shooter_game/screens/missiles_shop_screen.dart';
import 'package:space_shooter_game/screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'bindings/game_binding.dart';
import 'package:space_shooter_game/managers/tutorial_manager.dart';
import 'package:space_shooter_game/managers/audio_manager.dart';
import 'package:space_shooter_game/managers/game_manager.dart';
import 'package:space_shooter_game/controllers/player_controller.dart';
import 'package:space_shooter_game/controllers/game_controller.dart';
import 'package:space_shooter_game/managers/applovin_manager.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'dart:io' show Platform;
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:space_shooter_game/managers/missile_manager.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تفعيل محرك Impeller
  if (Platform.isIOS) {
    await SystemChannels.platform
        .invokeMethod('FlutterView.setUseImpeller', true);
  }

  // تهيئة Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // تهيئة MobileAds
  await MobileAds.instance.initialize();

  // طلب إذن التتبع
  await _requestTrackingPermission();

  // تهيئة المدراء والمتحكمات بالترتيب الصحيح
  Get.put(AudioManager());

  // إضافة FirebaseUpdateManager قبل GameManager
  Get.put(FirebaseUpdateManager());

  Get.put(GameManager());
  Get.put(PlayerController());
  Get.put(GameController());
  Get.put(TutorialManager());
  Get.put(AppLovinManager());

  // استخدام المحاكي في وضع التطوير أو الجهاز الحقيقي في الإنتاج
  if (kDebugMode) {
    Get.put(MockPurchaseManager()); // للاختبار في المحاكي
  } else {
    Get.put(PurchaseManager()); // للأجهزة الحقيقية
  }

  Get.put(MissileManager());

  // تهيئة نظام الإنجازات
  Get.put(AchievementManager());

  runApp(const MyApp());
}

Future<void> _requestTrackingPermission() async {
  try {
    await Future.delayed(const Duration(milliseconds: 500));
    final status = await AppTrackingTransparency.requestTrackingAuthorization();
    if (status == TrackingStatus.authorized) {
      print('✅ تم منح إذن التتبع');
    } else {
      print('❌ لم يتم منح إذن التتبع: $status');
    }
  } catch (e) {
    print('❌ خطأ في طلب إذن التتبع: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Space Shooter',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Colors.blue,
          secondary: Colors.cyanAccent,
          surface: Color(0xFF050A30),
        ),
        scaffoldBackgroundColor: const Color(0xFF050A30),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Colors.white),
          bodyMedium: TextStyle(color: Colors.white70),
        ),
      ),
      debugShowCheckedModeBanner: false,
      defaultTransition: Transition.fade,
      initialBinding: GameBinding(),
      home: const SplashScreen(),
      getPages: [
        GetPage(
          name: '/',
          page: () => const SplashScreen(),
        ),
        GetPage(
          name: '/home',
          page: () => const HomeScreen(),
        ),
        GetPage(
          name: '/game',
          page: () => const GameScreen(),
          transition: Transition.zoom,
        ),
        GetPage(
          name: '/levels',
          page: () => const LevelsScreen(),
          transition: Transition.fadeIn,
        ),
        GetPage(
          name: '/missiles_shop',
          page: () => const MissilesShopScreen(),
          transition: Transition.rightToLeft,
        ),
        GetPage(
          name: '/debug-remote-config',
          page: () => const DebugRemoteConfigScreen(),
        ),
      ],
    );
  }
}
