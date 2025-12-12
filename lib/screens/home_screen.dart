import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';
import 'package:space_shooter_game/managers/missile_manager.dart';
import 'package:space_shooter_game/screens/enhanced_achievements_screen.dart';
import 'package:space_shooter_game/screens/events_screen.dart';
import 'package:space_shooter_game/screens/levels_screen.dart';
import 'package:space_shooter_game/screens/survival_screen.dart';
import 'package:space_shooter_game/widgets/player_achievements.dart';
import 'package:space_shooter_game/widgets/player_missiles.dart';
import 'package:space_shooter_game/widgets/player_survival.dart';
import 'dart:math' as math;
import '../controllers/player_controller.dart';
import '../managers/game_manager.dart';
import '../widgets/top_bar.dart';
import '../widgets/player_ship.dart';
import '../widgets/start_button.dart';
import 'package:space_shooter_game/widgets/upgrade_arrow.dart';
import './game_screen.dart';
import './companion_upgrade_screen.dart';
import 'package:velocity_x/velocity_x.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../managers/ad_manager.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  final PlayerController playerController = Get.put(PlayerController());
  final GameManager _gameManager = Get.put(GameManager());

  // متغيرات توقيت الإعلان
  DateTime? _lastAdWatchedTime;
  bool _canWatchAd = true;
  final String _lastAdWatchedKey = 'lastAdWatched';
  final int _rewardAmount = 20;

  // متحكمات الحركة المحسنة
  late final AnimationController _shipHoverController;
  late final AnimationController _assistantShipController;
  late final AnimationController _backgroundStarsController;
  late final AnimationController _nebulaPulseController;
  late final AnimationController _planetRotationController;

  // نجوم وتأثيرات الخلفية المحسنة
  final List<Star> _stars = [];
  final List<Planet> _planets = [];
  final List<Nebula> _nebulae = [];

  // إضافة مرجع للـ UpdateManager
  late final FirebaseUpdateManager updateManager;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshGameData();
    _loadAdWatchedTime();
    _initializeBackground();
    _initializeAnimations();
    // تهيئة UpdateManager
    updateManager = Get.find<FirebaseUpdateManager>();
    updateManager.dailyRewardAdEnabled.listen((_) => _updateAdAvailability());
  }

  void _initializeBackground() {
    // إنشاء نجوم متنوعة
    _stars.clear();
    for (int i = 0; i < 150; i++) {
      _stars.add(Star());
    }

    // إنشاء كواكب
    _planets.clear();
    for (int i = 0; i < 3; i++) {
      _planets.add(Planet());
    }

    // إنشاء سدم
    _nebulae.clear();
    for (int i = 0; i < 5; i++) {
      _nebulae.add(Nebula());
    }
  }

  void _initializeAnimations() {
    // تحكم في حركة المركبة
    _shipHoverController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    // تحكم في المركبات المساعدة
    _assistantShipController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // تحكم في النجوم (أبطأ للحصول على تأثير أفضل)
    _backgroundStarsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    // تحكم في نبضات السديم
    _nebulaPulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    // تحكم في دوران الكواكب
    _planetRotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 30),
    )..repeat();
  }

  @override
  void dispose() {
    _shipHoverController.dispose();
    _assistantShipController.dispose();
    _backgroundStarsController.dispose();
    _nebulaPulseController.dispose();
    _planetRotationController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // تحميل وقت آخر مشاهدة إعلان
  Future<void> _loadAdWatchedTime() async {
    final prefs = await SharedPreferences.getInstance();
    final lastWatched = prefs.getString(_lastAdWatchedKey);

    if (lastWatched != null) {
      setState(() {
        _lastAdWatchedTime = DateTime.parse(lastWatched);
        _updateAdAvailability();
      });
    }
  }

  // تحديث حالة توفر الإعلان
  void _updateAdAvailability() {
    final adEnabled = updateManager.dailyRewardAdEnabled.value;
    if (!adEnabled) {
      if (mounted) setState(() => _canWatchAd = false);
      return;
    }

    if (_lastAdWatchedTime == null) {
      if (mounted) setState(() => _canWatchAd = true);
      return;
    }

    final timeSinceLastWatch = DateTime.now().difference(_lastAdWatchedTime!);
    final bool isReady = timeSinceLastWatch.inHours >= 24;

    if (mounted) setState(() => _canWatchAd = isReady);
  }

  // حفظ وقت مشاهدة الإعلان
  Future<void> _saveAdWatchedTime() async {
    final now = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastAdWatchedKey, now.toIso8601String());

    setState(() {
      _lastAdWatchedTime = now;
      _canWatchAd = false;
    });
  }

  // عرض إعلان مكافأة
  Future<void> _showRewardedAd() async {
    if (!_canWatchAd) {
      _showCooldownMessage();
      return;
    }

    // Show loading message
    Get.snackbar(
      'جاري التحميل',
      'جاري تحميل اعلان المكافأة',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.blue.withOpacity(0.7),
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
    );

    try {
      final adManager = Get.find<AdManager>();

      // Show the ad and wait for it to complete
      final success =
          await adManager.showRewardedAd(rewardAmount: _rewardAmount);

      if (success) {
        // Only save the watched time if the ad was successfully shown and completed
        await _saveAdWatchedTime();
        // تحديث المهام المرتبطة بمشاهدة إعلان
        try {
          Get.find<AchievementManager>().onAdWatched();
        } catch (e) {
          print('AchievementManager not found: $e');
        }
      } else {
        // If ad failed to show, make sure the button stays visible
        setState(() {
          _canWatchAd = true;
        });
      }
    } catch (e) {
      print('خطأ في عرض الإعلان: $e');
      if (mounted) {
        Get.snackbar(
          'خطأ',
          'حدث خطأ أثناء محاولة عرض الإعلان',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );

        // Make sure the button stays visible on error
        setState(() {
          _canWatchAd = true;
        });
      }
    }

    // Always try to load a new ad for next time
    try {
      final adManager = Get.find<AdManager>();
      await adManager.loadRewardedAd();
    } catch (e) {
      print('Error reloading ad: $e');
    }

    // Update the UI
    if (mounted) {
      setState(() {
        _updateAdAvailability();
      });
    }
  }

  // عرض رسالة التبريد
  void _showCooldownMessage() {
    if (_lastAdWatchedTime == null) return;

    final nextAvailable = _lastAdWatchedTime!.add(const Duration(hours: 24));
    final timeLeft = nextAvailable.difference(DateTime.now());

    final hours = timeLeft.inHours;
    final minutes = timeLeft.inMinutes.remainder(60);

    Get.snackbar(
      'جاري التبريد',
      'يمكنك مشاهدة إعلان آخر بعد $hours ساعة و $minutes دقيقة',
      backgroundColor: Colors.orange,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // عندما يعود المستخدم للتطبيق، تحقق من حالة الإعلان
      _updateAdAvailability();
      _refreshGameData();
    }
  }

  Future<void> _refreshGameData() async {
    await _gameManager.refreshData();

    // تحديث الصواريخ أيضاً
    try {
      final missileManager = Get.find<MissileManager>();
      await missileManager.reloadMissiles();
    } catch (e) {
      print('Error refreshing missiles: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0a0a2e),
              Color(0xFF16213e),
              Color(0xFF0f3460),
              Color(0xFF16213e),
              Color(0xFF0a0a2e),
            ],
            stops: [0.0, 0.25, 0.5, 0.75, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // الخلفية الفضائية المتحركة
            AnimatedBuilder(
              animation: Listenable.merge([
                _backgroundStarsController,
                _nebulaPulseController,
                _planetRotationController,
              ]),
              builder: (context, child) {
                return CustomPaint(
                  painter: SpaceBackgroundPainter(
                    stars: _stars,
                    planets: _planets,
                    nebulae: _nebulae,
                    starsAnimation: _backgroundStarsController.value,
                    nebulaAnimation: _nebulaPulseController.value,
                    planetAnimation: _planetRotationController.value,
                  ),
                  size: MediaQuery.of(context).size,
                );
              },
            ),

            // طبقة إضافية من التأثيرات
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.2,
                  colors: [
                    Colors.transparent,
                    Colors.blue.withOpacity(0.05),
                    Colors.purple.withOpacity(0.08),
                    Colors.indigo.withOpacity(0.06),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.3, 0.6, 0.8, 1.0],
                ),
              ),
            ),

            // شعاع ضوئي متحرك
            AnimatedBuilder(
              animation: _backgroundStarsController,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _backgroundStarsController.value * 2 * math.pi,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: SweepGradient(
                        colors: [
                          Colors.transparent,
                          Colors.cyan.withOpacity(0.1),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.02, 0.04],
                      ),
                    ),
                  ),
                );
              },
            ),

            // محتوى الصفحة
            SafeArea(
              child: Stack(
                children: [
                  // المحتوى الرئيسي
                  Column(
                    children: [
                      // الشريط العلوي
                      TopBar().h(60),
                      // المساحة المتبقية
                      Expanded(
                        child: VStack([
                          // مساحة مرنة في الأعلى
                          VxBox().make().h(20),
                          // الصواريخ
                          Row(
                            children: [
                              Transform.translate(
                                offset: Offset(
                                    0, _shipHoverController.value * 15 - 5),
                                child: PlayerMissiles()
                                    .box
                                    .alignCenter
                                    .makeCentered()
                                    .h(80)
                                    .w(100),
                              ),
                            ],
                          ).onTap(() => Get.toNamed('/missiles_shop')),
                          5.heightBox,
                          // الإنجازات والتحدي
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                children: [
                                  Row(
                                    children: [
                                      Transform.translate(
                                        offset: Offset(
                                            0,
                                            _shipHoverController.value * 15 -
                                                5),
                                        child: PlayerAchievements()
                                            .box
                                            .alignCenter
                                            .makeCentered()
                                            .h(80)
                                            .w(100),
                                      ),
                                    ],
                                  ).onTap(() => Get.to(
                                      () => EnhancedAchievementsScreen())),
                                  // تحدي الأقوى
                                  Row(
                                    children: [
                                      Transform.translate(
                                        offset: Offset(
                                            0,
                                            _shipHoverController.value * 15 -
                                                5),
                                        child: PlayerSurvival()
                                            .box
                                            .alignCenter
                                            .makeCentered()
                                            .h(80)
                                            .w(100),
                                      ),
                                    ],
                                  ).onTap(() => showDialog(
                                        context: context,
                                        builder: (context) =>
                                            const SurvivalScreen(),
                                      )),
                                ],
                              ),
                              50.widthBox,
                              // المركبة الرئيسية
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Transform.translate(
                                    offset: Offset(
                                        0, _shipHoverController.value * 15 - 5),
                                    child: PlayerShip()
                                        .box
                                        .alignCenter
                                        .makeCentered()
                                        .h(140),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          70.heightBox,

                          // المركبات المساعدة
                          HStack([
                            // المركبة المساعدة اليسرى
                            40.widthBox,
                            Stack(
                              children: [
                                UpgradeArrow(
                                  onTap: () => _navigateToUpgradeScreen(
                                      isLeftShip: true),
                                )
                                    .box
                                    .margin(const EdgeInsets.only(
                                        bottom: 70, left: 70))
                                    .make(),
                                Container(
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
                                    child: VStack([
                                      AnimatedBuilder(
                                        animation: _assistantShipController,
                                        builder: (context, child) {
                                          return Transform.translate(
                                            offset: Offset(
                                                0,
                                                3 *
                                                    math.sin(
                                                        _assistantShipController
                                                                .value *
                                                            math.pi *
                                                            2)),
                                            child: Image.asset(
                                              'assets/images/companion_drone1.png',
                                              width: 60,
                                              height: 80,
                                            ),
                                          );
                                        },
                                      ),
                                    ])
                                        .onTap(() {
                                          print('Left ship tapped');
                                          _navigateToUpgradeScreen(
                                              isLeftShip: true);
                                        })
                                        .box
                                        .color(Colors.transparent)
                                        .make()
                                        .h(80),
                                  ),
                                ),
                              ],
                            ),

                            100.widthBox,

                            // المركبة المساعدة اليمنى
                            Stack(
                              children: [
                                UpgradeArrow(
                                  onTap: () => _navigateToUpgradeScreen(
                                      isLeftShip: false),
                                )
                                    .box
                                    .margin(const EdgeInsets.only(
                                        bottom: 70, left: 70))
                                    .make(),
                                Container(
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
                                    child: VStack([
                                      AnimatedBuilder(
                                        animation: _assistantShipController,
                                        builder: (context, child) {
                                          return Transform.translate(
                                            offset: Offset(
                                                0,
                                                -3 *
                                                    math.sin(
                                                        _assistantShipController
                                                                .value *
                                                            math.pi *
                                                            2)),
                                            child: Image.asset(
                                              'assets/images/companion_drone2.png',
                                              width: 60,
                                              height: 80,
                                            ),
                                          );
                                        },
                                      ),
                                    ])
                                        .onTap(() {
                                          print('Right ship tapped');
                                          _navigateToUpgradeScreen(
                                              isLeftShip: false);
                                        })
                                        .box
                                        .color(Colors.transparent)
                                        .make()
                                        .h(80),
                                  ),
                                ),
                              ],
                            ),
                          ]).centered(),
                          30.heightBox,
                          // زر البدء
                          Transform.scale(
                            scale: 1.0,
                            child: StartButton(
                              onPressed: _startGame,
                              text: 'بدء اللعبة',
                            ).box.makeCentered(),
                          ).h(80).p1(),
                          // زر المستويات
                          Transform.scale(
                            scale: 1.0,
                            child: StartButton(
                              onPressed: _levelsGame,
                              text: 'المستويات',
                            ).box.makeCentered(),
                          ).h(80).p16(),
                          // مساحة مرنة في الأسفل
                          VxBox().make().expand(),
                        ]),
                      ),
                    ],
                  ),
                  // زر مشاهدة الإعلان
                  Positioned(
                    bottom: 20,
                    left: 20,
                    child: _buildWatchAdButton(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.to(() => const EventsScreen()),
        backgroundColor: Colors.purple[700],
        child: Stack(
          children: [
            const Icon(Icons.event, color: Colors.white),
            // نقطة تنبيه إذا كان هناك حدث نشط
            if (updateManager.isChristmasEventActive ||
                updateManager.isDoubleXpWeekendActive ||
                updateManager.isNewBossAvailable)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _startGame() {
    Get.to(
      () => const GameScreen(),
      transition: Transition.zoom,
      duration: const Duration(milliseconds: 800),
    );
  }

  void _levelsGame() {
    Get.to(
      () => const LevelsScreen(),
      transition: Transition.zoom,
      duration: const Duration(milliseconds: 800),
    );
  }

  // زر مشاهدة الإعلان
  Widget _buildWatchAdButton() {
    // التحقق من تفعيل الإعلان من خلال Remote Config
    if (!updateManager.dailyRewardAdEnabled.value) {
      return const SizedBox.shrink(); // لا تعرض أي شيء إذا كان الإعلان معطلاً
    }
    if (!_canWatchAd) return const SizedBox.shrink();

    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.amber, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _showRewardedAd,
          borderRadius: BorderRadius.circular(35),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.play_circle_fill,
                color: Colors.amber,
                size: 30,
              ),
              const SizedBox(height: 4),
              Text(
                '20',
                style: TextStyle(
                  color: Colors.amber,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Icon(
                Icons.diamond,
                color: Colors.amber,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToUpgradeScreen({required bool isLeftShip}) {
    Get.to(
      () => CompanionUpgradeScreen(
        isLeftCompanion: isLeftShip,
      ),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 500),
    );
  }
}

// فئات الخلفية المحسنة
class Star {
  double x = math.Random().nextDouble();
  double y = math.Random().nextDouble();
  double brightness = 0.3 + math.Random().nextDouble() * 0.7;
  double speed = 0.5 + math.Random().nextDouble() * 2;
  double size = 0.5 + math.Random().nextDouble() * 3;
  Color color = _getRandomStarColor();
  double twinklePhase = math.Random().nextDouble() * 2 * math.pi;

  static Color _getRandomStarColor() {
    final colors = [
      Colors.white,
      Colors.blue[100]!,
      Colors.cyan[100]!,
      Colors.purple[100]!,
      Colors.pink[100]!,
      Colors.yellow[100]!,
    ];
    return colors[math.Random().nextInt(colors.length)];
  }
}

class Planet {
  double x = math.Random().nextDouble();
  double y = math.Random().nextDouble();
  double size = 20 + math.Random().nextDouble() * 60;
  Color color = _getRandomPlanetColor();
  double rotationSpeed = 0.1 + math.Random().nextDouble() * 0.3;

  static Color _getRandomPlanetColor() {
    final colors = [
      Colors.blue.withOpacity(0.3),
      Colors.red.withOpacity(0.3),
      Colors.green.withOpacity(0.3),
      Colors.purple.withOpacity(0.3),
      Colors.orange.withOpacity(0.3),
    ];
    return colors[math.Random().nextInt(colors.length)];
  }
}

class Nebula {
  double x = math.Random().nextDouble();
  double y = math.Random().nextDouble();
  double size = 100 + math.Random().nextDouble() * 200;
  Color color = _getRandomNebulaColor();
  double pulseSpeed = 0.1 + math.Random().nextDouble() * 0.5;

  static Color _getRandomNebulaColor() {
    final colors = [
      Colors.purple.withOpacity(0.1),
      Colors.pink.withOpacity(0.1),
      Colors.blue.withOpacity(0.1),
      Colors.cyan.withOpacity(0.1),
      Colors.indigo.withOpacity(0.1),
    ];
    return colors[math.Random().nextInt(colors.length)];
  }
}

// رسام الخلفية الفضائية المحسن
class SpaceBackgroundPainter extends CustomPainter {
  final List<Star> stars;
  final List<Planet> planets;
  final List<Nebula> nebulae;
  final double starsAnimation;
  final double nebulaAnimation;
  final double planetAnimation;

  SpaceBackgroundPainter({
    required this.stars,
    required this.planets,
    required this.nebulae,
    required this.starsAnimation,
    required this.nebulaAnimation,
    required this.planetAnimation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // رسم السدم أولاً (في الخلف)
    for (final nebula in nebulae) {
      final nebulaX = nebula.x * size.width;
      final nebulaY = nebula.y * size.height;
      final pulseFactor = 0.8 +
          0.2 * math.sin(nebulaAnimation * 2 * math.pi + nebula.pulseSpeed);

      final nebulaPaint = Paint()
        ..color = nebula.color.withOpacity(nebula.color.opacity * pulseFactor)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);

      canvas.drawCircle(
        Offset(nebulaX, nebulaY),
        nebula.size * pulseFactor,
        nebulaPaint,
      );
    }

    // رسم الكواكب
    for (final planet in planets) {
      final planetX = planet.x * size.width;
      final planetY = planet.y * size.height;
      final rotation = planetAnimation * planet.rotationSpeed * 2 * math.pi;

      final planetPaint = Paint()
        ..color = planet.color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

      // رسم الكوكب مع تأثير الدوران
      canvas.save();
      canvas.translate(planetX, planetY);
      canvas.rotate(rotation);

      // رسم الكوكب الأساسي
      canvas.drawCircle(Offset.zero, planet.size, planetPaint);

      // رسم حلقات الكوكب (اختياري)
      if (planet.size > 40) {
        final ringPaint = Paint()
          ..color = planet.color.withOpacity(0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;

        canvas.drawCircle(Offset.zero, planet.size * 1.5, ringPaint);
        canvas.drawCircle(Offset.zero, planet.size * 1.8, ringPaint);
      }

      canvas.restore();
    }

    // رسم النجوم
    for (final star in stars) {
      final starX = star.x * size.width;
      final starY =
          ((star.y + starsAnimation * star.speed) % 1.0) * size.height;

      // تأثير الوميض
      final twinkle = 0.5 +
          0.5 * math.sin(starsAnimation * 4 * math.pi + star.twinklePhase);
      final brightness = star.brightness * twinkle;

      final starPaint = Paint()
        ..color = star.color.withOpacity(brightness)
        ..maskFilter =
            star.size > 2 ? const MaskFilter.blur(BlurStyle.normal, 1) : null;

      // رسم النجمة
      if (star.size > 2.5) {
        // نجوم كبيرة مع تأثير صليبي
        _drawCrossStar(canvas, Offset(starX, starY), star.size, starPaint);
      } else {
        // نجوم صغيرة دائرية
        canvas.drawCircle(Offset(starX, starY), star.size, starPaint);
      }

      // تأثير الهالة للنجوم الساطعة
      if (star.brightness > 0.8 && star.size > 1.5) {
        final haloPaint = Paint()
          ..color = star.color.withOpacity(0.1 * brightness)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

        canvas.drawCircle(Offset(starX, starY), star.size * 3, haloPaint);
      }
    }

    // رسم الشهب العابرة
    _drawShootingStars(canvas, size);
  }

  void _drawCrossStar(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();

    // رسم الخطوط الصليبية للنجمة
    path.moveTo(center.dx - size, center.dy);
    path.lineTo(center.dx + size, center.dy);
    path.moveTo(center.dx, center.dy - size);
    path.lineTo(center.dx, center.dy + size);

    // خطوط قطرية أقصر
    final diagonalSize = size * 0.7;
    path.moveTo(center.dx - diagonalSize, center.dy - diagonalSize);
    path.lineTo(center.dx + diagonalSize, center.dy + diagonalSize);
    path.moveTo(center.dx - diagonalSize, center.dy + diagonalSize);
    path.lineTo(center.dx + diagonalSize, center.dy - diagonalSize);

    final strokePaint = Paint()
      ..color = paint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, strokePaint);

    // نقطة في الوسط
    canvas.drawCircle(center, size * 0.3, paint);
  }

  void _drawShootingStars(Canvas canvas, Size size) {
    // رسم بعض الشهب العابرة
    for (int i = 0; i < 2; i++) {
      final shootingStarProgress = (starsAnimation + i * 0.5) % 1.0;
      final startX = size.width * (0.8 + 0.2 * i);
      final startY = size.height * (0.1 + 0.3 * i);
      final endX = startX - 200 * shootingStarProgress;
      final endY = startY + 150 * shootingStarProgress;

      if (shootingStarProgress > 0.7) {
        final fade = 1.0 - (shootingStarProgress - 0.7) / 0.3;
        final tailPaint = Paint()
          ..color = Colors.white.withOpacity(fade * 0.8)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;

        // رسم ذيل الشهاب
        canvas.drawLine(
          Offset(startX, startY),
          Offset(endX, endY),
          tailPaint,
        );

        // رسم نقطة الشهاب
        final meteorPaint = Paint()
          ..color = Colors.cyan.withOpacity(fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

        canvas.drawCircle(Offset(endX, endY), 3, meteorPaint);
      }
    }
  }

  @override
  bool shouldRepaint(SpaceBackgroundPainter oldDelegate) => true;
}
