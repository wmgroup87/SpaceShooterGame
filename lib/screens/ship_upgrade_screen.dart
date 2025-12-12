import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:velocity_x/velocity_x.dart';
import '../managers/game_manager.dart';
import '../managers/mock_purchase_manager.dart';
import '../managers/purchase_manager.dart';
import '../models/player_model.dart';
import '../controllers/player_controller.dart';
import '../widgets/bullet_widget.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart';

class ShipUpgradeScreen extends StatefulWidget {
  const ShipUpgradeScreen({super.key});

  @override
  State<ShipUpgradeScreen> createState() => _ShipUpgradeScreenState();
}

class _ShipUpgradeScreenState extends State<ShipUpgradeScreen>
    with SingleTickerProviderStateMixin {
  final GameManager gameManager = Get.find<GameManager>();
  final PlayerController playerController = Get.find<PlayerController>();
  late AnimationController _animationController;
  bool _showUpgradeOptions = false;

  // إضافة متغيرات للـ purchase managers
  late MockPurchaseManager? mockPurchaseManager;
  late PurchaseManager? realPurchaseManager;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();

    // تهيئة مدير الشراء المناسب
    if (kDebugMode) {
      mockPurchaseManager = Get.put(MockPurchaseManager());
      realPurchaseManager = null;
    } else {
      realPurchaseManager = Get.put(PurchaseManager());
      mockPurchaseManager = null;
    }

    // تحميل بيانات اللاعب والتأكد من تحديث قائمة المركبات
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeShipData();
    });
  }

  // إضافة دالة لتهيئة وتحديث بيانات المركبات
  Future<void> _initializeShipData() async {
    try {
      // قم بتحديث بيانات اللاعب أولاً
      await playerController.loadPlayerData();

      // تحقق من وجود جميع المركبات المطلوبة
      final availableShips = playerController.player.value.ships;
      print(
          '🚢 المركبات المتوفرة بعد التحميل: ${availableShips.keys.join(', ')}');

      // تحقق من وجود المركبة الجديدة
      if (!availableShips.containsKey('ship8')) {
        print('⚠️ المركبة ship8 غير موجودة - إعادة تحميل البيانات');

        // أعد تحميل البيانات مرة أخرى لضمان تحديث المركبات من FirebaseUpdateManager
        await playerController.init();

        // تحقق مرة أخرى
        print(
            '🚢 المركبات بعد إعادة التحميل: ${playerController.player.value.ships.keys.join(', ')}');

        // تحديث واجهة المستخدم
        setState(() {});
      }
    } catch (e) {
      print('❌ خطأ في تهيئة بيانات المركبات: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _purchaseWithGems(ShipModel ship) async {
    final playerController = Get.find<PlayerController>();

    // طباعة معلومات للتشخيص
    print('💎 محاولة شراء المركبة: ${ship.id}');
    print('💰 الجواهر المتاحة: ${playerController.player.value.gems}, السعر: ${ship.price}');

    if (ship.isUnlocked) {
      // إذا كانت مفتوحة بالفعل، فقط قم بتجهيزها
      playerController.equipShip(ship.id);
      return;
    }

    // استخدام دالة purchaseShip مباشرة من PlayerController
    playerController.purchaseShip(ship.id);

    // تحديث الإنجازات المرتبطة بشراء مركبة رئيسية
    try {
      Get.find<AchievementManager>().onMainShipPurchased();
    } catch (e) {
      print('AchievementManager not found: $e');
    }
  }

  Future<void> _purchaseWithDollars(ShipModel ship) async {
    try {
      // تحديد product ID بناءً على المركبة
      String productId;
      switch (ship.id) {
        case 'ship2':
          productId =
              kDebugMode ? MockPurchaseManager.ship2 : PurchaseManager.ship2;
          break;
        case 'ship3':
          productId =
              kDebugMode ? MockPurchaseManager.ship3 : PurchaseManager.ship3;
          break;
        case 'ship4':
          productId =
              kDebugMode ? MockPurchaseManager.ship4 : PurchaseManager.ship4;
          break;
        case 'ship5':
          productId =
              kDebugMode ? MockPurchaseManager.ship5 : PurchaseManager.ship5;
          break;
        case 'ship6':
          productId =
              kDebugMode ? MockPurchaseManager.ship6 : PurchaseManager.ship6;
          break;
        case 'ship7':
          productId =
              kDebugMode ? MockPurchaseManager.ship7 : PurchaseManager.ship7;
        case 'ship8':
          productId =
              kDebugMode ? MockPurchaseManager.ship8 : PurchaseManager.ship8;
          break;
        default:
          Get.snackbar(
            'خطأ',
            'هذه المركبة غير متاحة للشراء بالدولار',
            backgroundColor: Colors.red,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
          );
          return;
      }

      // تنفيذ عملية الشراء باستخدام المدير المناسب
      if (kDebugMode) {
        await mockPurchaseManager!.buyProduct(productId);
      } else {
        await realPurchaseManager!.buyProduct(productId);
      }
    } catch (e) {
      Get.snackbar(
        'خطأ في الشراء',
        'فشل في إتمام عملية الشراء: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void _equipShip(ShipModel ship) {
    playerController.equipShip(ship.id);
    Get.back();
  }

  void _toggleUpgradeOptions() {
    setState(() {
      _showUpgradeOptions = !_showUpgradeOptions;
    });
  }

  Widget _buildUpgradeButton() {
    return Positioned(
      top: -10,
      right: -10,
      child: GestureDetector(
        onTap: _toggleUpgradeOptions,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withOpacity(0.3),
                blurRadius: 8,
                spreadRadius: 2,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(
                    0, -3 * math.sin(_animationController.value * math.pi * 2)),
                child: const Icon(
                  Icons.arrow_upward,
                  color: Colors.white,
                  size: 28,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildUpgradeOptions() {
    if (!_showUpgradeOptions) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A237E), Color(0xFF0D47A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue[400]!, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 15,
            spreadRadius: 2,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with title and close button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              border: Border(
                bottom: BorderSide(
                  color: Colors.blue[400]!,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ترقيات المركبة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _showUpgradeOptions = false),
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white70,
                    size: 24,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white10,
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ],
            ),
          ),

          // Upgrade options
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildUpgradeOptionWithPrice(
                  'ترقية الهيكل',
                  Icons.shield,
                  1000,
                  'زيادة قوة الدرع بنسبة 20%',
                  () => _upgradeShip('hull'),
                  playerController.player.value.hullLevel,
                ),
                const Divider(color: Colors.blue, height: 24),
                _buildUpgradeOptionWithPrice(
                  'ترقية المحرك',
                  Icons.speed,
                  1500,
                  'زيادة السرعة بنسبة 15%',
                  () => _upgradeShip('engine'),
                  playerController.player.value.engineLevel,
                ),
                const Divider(color: Colors.blue, height: 24),
                _buildUpgradeOptionWithPrice(
                  'ترقية الأسلحة',
                  Icons.gps_fixed,
                  2000,
                  'زيادة قوة الأسلحة بنسبة 25%',
                  () => _upgradeShip('weapons'),
                  playerController.player.value.weaponsLevel,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpgradeOptionWithPrice(String title, IconData icon, int price,
      String description, VoidCallback onTap, int currentLevel) {
    final playerScore = playerController.player.value.score;
    final canAfford = playerScore >= price;
    final maxLevel = 5; // الحد الأقصى للمستوى
    final isMaxLevel = currentLevel >= maxLevel;

    return InkWell(
      onTap: (canAfford && !isMaxLevel)
          ? () {
              onTap();
              setState(() => _showUpgradeOptions = false);
            }
          : null,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isMaxLevel
                ? Colors.grey
                : canAfford
                    ? Colors.green[400]!
                    : Colors.red[400]!,
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      color: isMaxLevel
                          ? Colors.grey
                          : canAfford
                              ? Colors.green[300]
                              : Colors.red[300],
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: isMaxLevel
                                ? Colors.grey
                                : canAfford
                                    ? Colors.white
                                    : Colors.red[100],
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Level indicator
                Row(
                  children: List.generate(maxLevel, (index) {
                    return Container(
                      width: 20,
                      height: 4,
                      margin: const EdgeInsets.only(right: 2),
                      decoration: BoxDecoration(
                        color: index < currentLevel
                            ? Colors.green
                            : Colors.grey[700],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }),
                ),
                if (!isMaxLevel)
                  // Price tag
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: canAfford
                          ? Colors.green.withOpacity(0.2)
                          : Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          price.toString(),
                          style: TextStyle(
                            color:
                                canAfford ? Colors.green[300] : Colors.red[300],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.star,
                          color:
                              canAfford ? Colors.green[300] : Colors.red[300],
                          size: 14,
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'أقصى مستوى',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _upgradeShip(String type) async {
    final player = playerController.player.value;
    Get.find<GameManager>();
    int upgradeCost;
    String upgradeType;
    int currentLevel;

    switch (type) {
      case 'hull':
        upgradeCost = 1000;
        upgradeType = 'هيكل المركبة';
        currentLevel = player.hullLevel;
        break;
      case 'engine':
        upgradeCost = 1500;
        upgradeType = 'محرك المركبة';
        currentLevel = player.engineLevel;
        break;
      case 'weapons':
        upgradeCost = 2000;
        upgradeType = 'أسلحة المركبة';
        currentLevel = player.weaponsLevel;
        break;
      default:
        return;
    }

    if (currentLevel >= 5) {
      Get.snackbar(
        'تنبيه',
        'تم الوصول للمستوى الأقصى',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (player.score >= upgradeCost) {
      try {
        // خصم النقاط من النتيجة (ليس الجواهر)
        playerController.player.update((val) {
          if (val != null) {
            val.score -= upgradeCost;
            switch (type) {
              case 'hull':
                val.hullLevel++;
                val.currentShip.health = (val.currentShip.health * 1.2).round();
                break;
              case 'engine':
                val.engineLevel++;
                val.currentShip.speed = val.currentShip.speed * 1.15;
                break;
              case 'weapons':
                val.weaponsLevel++;
                val.currentShip.bulletDamage =
                    (val.currentShip.bulletDamage * 1.25).round();
                break;
            }
          }
        });

        // Save the updated player data
        await playerController.savePlayerData();

        Get.snackbar(
          'تم التحديث',
          'تم ترقية $upgradeType بنجاح!',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );

        // Force UI update
        setState(() {});
      } catch (e) {
        Get.snackbar(
          'خطأ',
          'حدث خطأ أثناء الترقية',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } else {
      Get.snackbar(
        'نقاط غير كافية',
        'تحتاج إلى ${upgradeCost - player.score} نقطة إضافية',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue[900]!.withOpacity(0.8),
              Colors.black.withOpacity(0.9),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Custom AppBar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue[900]!.withOpacity(0.8),
                      Colors.blue[800]!.withOpacity(0.6),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(
                            -3 *
                                math.sin(_animationController.value *
                                    math.pi *
                                    2), // حركة أفقية
                            0, // لا توجد حركة عمودية
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios,
                            color: Colors.white,
                            size: 28,
                          ),
                        );
                      },
                    ).onTap(() => Get.back()),
                    Obx(() => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.purpleAccent[700]!,
                                Colors.amber[600]!,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amber.withOpacity(0.3),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.diamond,
                                  size: 20, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                '${gameManager.gems}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )),
                    const Text(
                      'تطوير المركبة',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Audiowide',
                      ),
                    ),
                    Obx(() => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.amber[700]!,
                                Colors.amber[600]!,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amber.withOpacity(0.3),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star,
                                  color: Colors.white, size: 20),
                              const SizedBox(width: 4),
                              Text(
                                '${gameManager.score}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),

              // Current Ship Display
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.blue[900]!.withOpacity(0.8),
                        Colors.indigo[800]!.withOpacity(0.6),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.blue[400]!,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            height: 180,
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Obx(() {
                                final currentShip =
                                    playerController.player.value.currentShip;
                                return Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Glow effect
                                    Container(
                                      width: 140,
                                      height: 140,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: [
                                            Colors.blue[400]!.withOpacity(0.3),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                    // Ship image with animation
                                    AnimatedBuilder(
                                      animation: _animationController,
                                      builder: (context, child) {
                                        return Transform.translate(
                                          offset: Offset(
                                              0,
                                              4 *
                                                  math.sin(_animationController
                                                          .value *
                                                      math.pi *
                                                      2)),
                                          child: Image.asset(
                                            'assets/images/${currentShip.imagePath}',
                                            width: 120,
                                            height: 120,
                                            fit: BoxFit.contain,
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                          _buildUpgradeButton(),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(18)),
                        ),
                        child: Column(
                          children: [
                            Obx(() {
                              final ship =
                                  playerController.player.value.currentShip;
                              return Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _buildStatBadge(
                                    Icons.favorite,
                                    'الصحة',
                                    '${ship.health}',
                                    Colors.red[400]!,
                                  ),
                                  _buildStatBadge(
                                    Icons.speed,
                                    'السرعة',
                                    ship.speed.toStringAsFixed(1),
                                    Colors.green[400]!,
                                  ),
                                  _buildStatBadge(
                                    Icons.gps_fixed,
                                    'القوة',
                                    '${ship.bulletDamage}',
                                    Colors.amber[400]!,
                                  ),
                                ],
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Upgrade Options Panel
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildUpgradeOptions(),
                      // Ships List
                      Container(
                        margin: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1A237E), Color(0xFF0D47A1)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Border.all(color: Colors.blue[400]!, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.5),
                              blurRadius: 15,
                              spreadRadius: 2,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Header
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.black26,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(18),
                                ),
                                border: Border(
                                  bottom: BorderSide(
                                    color: Colors.blue[400]!,
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'المركبات المتوفرة',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Ships Grid
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Obx(() {
                                final ships =
                                    playerController.player.value.ships;
                                final currentShipId =
                                    playerController.player.value.currentShipId;

                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.8,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                  ),
                                  itemCount: ships.length,
                                  itemBuilder: (context, index) {
                                    final ship = ships.values.elementAt(index);
                                    final isCurrentShip =
                                        ship.id == currentShipId;
                                    final isUnlocked = ship.isUnlocked;

                                    return GestureDetector(
                                      onTap: () => _showShipDetails(ship),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: isCurrentShip
                                                ? [
                                                    Colors.green[900]!,
                                                    Colors.green[700]!
                                                  ]
                                                : [
                                                    Colors.blue[900]!,
                                                    Colors.blue[700]!
                                                  ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(15),
                                          border: Border.all(
                                            color: isCurrentShip
                                                ? Colors.green[400]!
                                                : Colors.blue[400]!,
                                            width: 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  Colors.black.withOpacity(0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            // Ship Image
                                            Image.asset(
                                              'assets/images/${ship.imagePath}',
                                              height: 80,
                                              width: 80,
                                            ),
                                            const SizedBox(height: 8),
                                            // Ship Name
                                            Text(
                                              ship.name,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            // Status Text
                                            Text(
                                              isCurrentShip
                                                  ? 'مستخدمة'
                                                  : isUnlocked
                                                      ? 'مملوكة'
                                                      : '${ship.price} 💎',
                                              style: TextStyle(
                                                color: isCurrentShip
                                                    ? Colors.green[300]
                                                    : isUnlocked
                                                        ? Colors.blue[300]
                                                        : Colors.amber[300],
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBadge(
      IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[300],
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  void _showShipDetails(ShipModel ship) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A237E), Color(0xFF0D47A1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blue[400]!, width: 2),
          ),
          child: SingleChildScrollView(
            child: Obx(() {
              final currentPlayer = playerController.player.value;
              final currentShip = currentPlayer.ships[ship.id];
              final isCurrentShip = ship.id == currentPlayer.currentShipId;
              final isUnlocked = currentShip?.isUnlocked ?? false;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Ship preview with live demo
                  Container(
                    height: 300,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue[400]!.withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: GameWidget<ShipPreviewGame>(
                        game: ShipPreviewGame(ship),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Ship Name
                  Text(
                    ship.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Ship Stats
                  _buildStatRow(
                      Icons.favorite, 'الصحة', ship.health.toString()),
                  const SizedBox(height: 8),

                  _buildStatRow(
                      Icons.speed, 'السرعة', ship.speed.toStringAsFixed(1)),
                  const SizedBox(height: 8),

                  _buildStatRow(
                      Icons.gps_fixed, 'القوة', ship.bulletDamage.toString()),
                  const SizedBox(height: 8),
                  _buildStatRow(Icons.timer, 'معدل النار', '${ship.fireRate}x'),
                  const SizedBox(height: 16),
                  // Description
                  Text(
                    ship.description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Price or Status
                  if (!isUnlocked)
                    Column(
                      children: [
                        Text(
                          'السعر: ${ship.price} 💎',
                          style: TextStyle(
                            color: Colors.amber[300],
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'أو ${ship.priceUSD}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    )
                  else if (isCurrentShip)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green),
                      ),
                      child: const Text(
                        'المركبة الحالية',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  // Action Button
                  if (!isCurrentShip)
                    ElevatedButton(
                      onPressed: isUnlocked
                          ? () => _equipShip(ship)
                          : () => _showPurchaseOptions(ship),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isUnlocked ? Colors.green : Colors.blue,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 32, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: Text(
                        isUnlocked ? 'استخدام' : 'شراء',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  // Close Button
                  TextButton(
                    onPressed: () => Get.back(),
                    child: const Text(
                      'إغلاق',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow(IconData icon, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white70, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  void _showPurchaseOptions(ShipModel ship) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A237E), Color(0xFF0D47A1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blue[400]!, width: 2),
          ),
          child: Obx(() {
            final currentPlayer = playerController.player.value;
            final currentShip = currentPlayer.ships[ship.id];
            final isUnlocked = currentShip?.isUnlocked ?? false;

            if (isUnlocked) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Get.back();
                Get.snackbar(
                  'تم الشراء',
                  'تم شراء ${ship.name} بنجاح! يمكنك الآن استخدامها.',
                  backgroundColor: Colors.green,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 2),
                );
              });
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'اختر طريقة الشراء',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),

                if (kDebugMode)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bug_report, color: Colors.orange, size: 16),
                        SizedBox(width: 8),
                        Text(
                          'وضع التطوير',
                          style: TextStyle(color: Colors.orange, fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                if (kDebugMode) const SizedBox(height: 16),

                // Gems Purchase Button
                ElevatedButton.icon(
                  onPressed: () {
                    Get.back();
                    _purchaseWithGems(ship);
                  },
                  icon: const Icon(Icons.diamond, size: 20),
                  label: Text('${ship.price} 💎 شراء بالجواهر'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber[700],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Real Money Purchase Button
                Obx(() {
                  // تحديد حالة التحميل والتوفر
                  bool isAvailable = true;
                  bool isLoading = false;

                  String price =
                      '\$${ship.priceUSD.toStringAsFixed(2)}'; // تحويل إلى String مع تنسيق

                  // في حالة وجود purchase manager حقيقي
                  if (kDebugMode) {
                    if (mockPurchaseManager != null) {
                      isAvailable = mockPurchaseManager!.isAvailable.value;
                      isLoading = mockPurchaseManager!.isLoading.value;

                      String productId;
                      switch (ship.id) {
                        case 'ship2':
                          productId = MockPurchaseManager.ship2;
                          break;
                        case 'ship3':
                          productId = MockPurchaseManager.ship3;
                          break;
                        case 'ship4':
                          productId = MockPurchaseManager.ship4;
                          break;
                        case 'ship5':
                          productId = MockPurchaseManager.ship5;
                          break;
                        case 'ship6':
                          productId = MockPurchaseManager.ship6;
                          break;
                        case 'ship7':
                          productId = MockPurchaseManager.ship7;
                          break;
                        default:
                          productId = MockPurchaseManager.ship2; // fallback
                      }
                      price = mockPurchaseManager!.getFormattedPrice(productId);
                    }
                  } else {
                    if (realPurchaseManager != null) {
                      isAvailable = realPurchaseManager!.isAvailable.value;
                      isLoading = realPurchaseManager!.isLoading.value;

                      String productId;
                      switch (ship.id) {
                        case 'ship2':
                          productId = PurchaseManager.ship2;
                          break;
                        case 'ship3':
                          productId = PurchaseManager.ship3;
                          break;
                        case 'ship4':
                          productId = PurchaseManager.ship4;
                          break;
                        case 'ship5':
                          productId = PurchaseManager.ship5;
                          break;
                        case 'ship6':
                          productId = PurchaseManager.ship6;
                          break;
                        case 'ship7':
                          productId = PurchaseManager.ship7;
                          break;
                        default:
                          productId = PurchaseManager.ship2; // fallback
                      }
                      price = realPurchaseManager!.getFormattedPrice(productId);
                    }
                  }

                  return ElevatedButton.icon(
                    onPressed: (isAvailable && !isLoading)
                        ? () {
                            _purchaseWithDollars(ship);
                          }
                        : null,
                    icon: isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.attach_money, size: 20),
                    label: Text(
                      isLoading
                          ? 'جاري الشراء...'
                          : isAvailable
                              ? '$price شراء بالدولار'
                              : 'غير متاح',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isAvailable ? Colors.green : Colors.grey,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 12),

                // Cancel Button
                TextButton(
                  onPressed: () => Get.back(),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class ShipPreviewGame extends FlameGame {
  final ShipModel ship;
  late SpriteComponent shipSprite;
  Timer? _shootTimer;
  Timer? _missileTimer;
  Timer? _laserTimer;
  Timer? _bombTimer;
  final List<SpriteComponent> projectiles = [];
  double _elapsedTime = 0;
  double _laserAngle = 0;
  bool _laserMovingRight = true;

  ShipPreviewGame(this.ship);

  @override
  Future<void> onLoad() async {
    // Load ship sprite
    final sprite = await loadSprite(ship.imagePath);
    shipSprite = SpriteComponent(
      sprite: sprite,
      size: Vector2(80, 80),
      position: Vector2(size.x / 2, size.y / 2),
      anchor: Anchor.center,
    );
    add(shipSprite);

    // Setup shooting timer based on ship type
    double shootInterval = 0.5 / ship.fireRate;
    _shootTimer = Timer(shootInterval, onTick: _shoot, repeat: true);

    // Setup missile timer for ship6
    if (ship.id == 'ship6') {
      _missileTimer = Timer(5.0, onTick: _shootMissile, repeat: true);
    }

    // Setup laser timer for ship7
    if (ship.id == 'ship7') {
      _laserTimer = Timer(3.0, onTick: _shootLaser, repeat: true);
    }

    // Setup missile timer for ship8
    if (ship.id == 'ship8') {
      _missileTimer =
          Timer(4.0, onTick: () => _shootMissile(count: 2), repeat: true);
      _bombTimer = Timer(6.0, onTick: _shootBomb, repeat: true);
    }
  }

  void _shoot() async {
    switch (ship.id) {
      case 'ship1':
        _shootSingleBullet('bullet.png');
        break;
      case 'ship2':
        _shootDoubleBullets('bullet_plasma.png');
        break;
      case 'ship3':
        _shootDoubleBullets('bullet.png');
        break;
      case 'ship4':
        _shootTripleBullets('bullet_plasma.png');
        break;
      case 'ship5':
        _shootTripleBullets('bullet.png');
        break;
      case 'ship6':
        _shootQuadBullets('bullet_plasma.png');
        break;
      case 'ship7':
        _shootLegendBullets('arc.png');
        _shootLaser();
        break;
      case 'ship8':
        // Ship8 fires 6 bullets in a spread pattern
        const int bulletCount = 6;
        const double totalAngle = 0.8; // Radians
        final angleStep = totalAngle / (bulletCount - 1);
        final startAngle = -totalAngle / 2;

        for (int i = 0; i < bulletCount; i++) {
          final angle = startAngle + i * angleStep;
          final bullet = Bullet(
              position: shipSprite.position.clone(),
              angle: angle,
              bulletType: 'thunder');
          add(bullet);
        }
        break;
    }
  }

  void _shootSingleBullet(String bulletImage) async {
    final bulletSprite = await loadSprite(bulletImage);
    final bullet = SpriteComponent(
      sprite: bulletSprite,
      size: Vector2(10, 20),
      position: Vector2(
        shipSprite.position.x,
        shipSprite.position.y - shipSprite.size.y / 2,
      ),
      anchor: Anchor.center,
    );
    projectiles.add(bullet);
    add(bullet);
  }

  void _shootDoubleBullets(String bulletImage) async {
    final bulletSprite = await loadSprite(bulletImage);
    final spacing = 15.0;

    for (double offset in [-spacing, spacing]) {
      final bullet = SpriteComponent(
        sprite: bulletSprite,
        size: Vector2(10, 20),
        position: Vector2(
          shipSprite.position.x + offset,
          shipSprite.position.y - shipSprite.size.y / 2,
        ),
        anchor: Anchor.center,
      );
      projectiles.add(bullet);
      add(bullet);
    }
  }

  void _shootTripleBullets(String bulletImage) async {
    final bulletSprite = await loadSprite(bulletImage);
    final spacing = 20.0;

    for (double offset in [-spacing, 0, spacing]) {
      final bullet = SpriteComponent(
        sprite: bulletSprite,
        size: Vector2(10, 20),
        position: Vector2(
          shipSprite.position.x + offset,
          shipSprite.position.y - shipSprite.size.y / 2,
        ),
        anchor: Anchor.center,
      );
      projectiles.add(bullet);
      add(bullet);
    }
  }

  void _shootQuadBullets(String bulletImage) async {
    final bulletSprite = await loadSprite(bulletImage);
    final spacing = 15.0;

    for (double offset in [
      -spacing * 1.5,
      -spacing * 0.5,
      spacing * 0.5,
      spacing * 1.5
    ]) {
      final bullet = SpriteComponent(
        sprite: bulletSprite,
        size: Vector2(10, 20),
        position: Vector2(
          shipSprite.position.x + offset,
          shipSprite.position.y - shipSprite.size.y / 2,
        ),
        anchor: Anchor.center,
      );
      projectiles.add(bullet);
      add(bullet);
    }
  }

  void _shootLegendBullets(String bulletImage) async {
    final bulletSprite = await loadSprite(bulletImage);
    final spacing = 15.0;

    for (double offset in [
      -spacing * 1.9,
      -spacing * 0.6,
      spacing * 0.6,
      spacing * 1.9
    ]) {
      final bullet = SpriteComponent(
        sprite: bulletSprite,
        size: Vector2(20, 30),
        position: Vector2(
          shipSprite.position.x + offset,
          shipSprite.position.y - shipSprite.size.y / 2,
        ),
        anchor: Anchor.center,
      );
      projectiles.add(bullet);
      add(bullet);
    }
  }

  void _shootMissile({int count = 1}) async {
    String missileImage;
    if (ship.id == 'ship7') {
      missileImage = 'missile_arc.png';
    } else if (ship.id == 'ship8') {
      missileImage = 'missile.png'; // Placeholder, you can change this
    } else {
      missileImage = 'normal_missile.png';
    }

    final missileSprite = await loadSprite(missileImage);
    final missileCount =
        count > 1 ? count : (ship.id == 'ship6' || ship.id == 'ship7' ? 2 : 1);
    final spacing = 30.0;

    for (int i = 0; i < missileCount; i++) {
      double offset = missileCount == 1 ? 0 : (i == 0 ? -spacing : spacing);
      final missile = SpriteComponent(
        sprite: missileSprite,
        size: Vector2(25, 40),
        position: Vector2(
          shipSprite.position.x + offset,
          shipSprite.position.y - shipSprite.size.y / 2,
        ),
        anchor: Anchor.center,
      );
      projectiles.add(missile);
      add(missile);
    }
  }

  void _shootLaser() async {
    if (ship.id != 'ship7') return;

    final laserSprite = await loadSprite('bullet_photon.png');
    final laser = SpriteComponent(
      sprite: laserSprite,
      size: Vector2(8, 400),
      position: Vector2(
        shipSprite.position.x,
        shipSprite.position.y - 200,
      ),
      anchor: Anchor.center,
    );
    laser.angle = _laserAngle;
    projectiles.add(laser);
    add(laser);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsedTime += dt;
    _shootTimer?.update(dt);
    _missileTimer?.update(dt);
    _laserTimer?.update(dt);
    _bombTimer?.update(dt);

    if (ship.id == 'ship7') {
      // Update laser angle
      if (_laserMovingRight) {
        _laserAngle += dt * 2;
        if (_laserAngle > 0.4) _laserMovingRight = false;
      } else {
        _laserAngle -= dt * 2;
        if (_laserAngle < -0.4) _laserMovingRight = true;
      }
    }

    // Update projectiles
    for (final projectile in projectiles.toList()) {
      if (projectile.position.y < -projectile.size.y) {
        projectile.removeFromParent();
        projectiles.remove(projectile);
        continue;
      }

      // Different movement for different projectile types
      if (projectile.size.y == 400) {
        // Laser
        projectile.angle = _laserAngle;
        projectile.position = Vector2(
          shipSprite.position.x + math.sin(_laserAngle) * 200,
          shipSprite.position.y - 200,
        );
      } else if (projectile.size.y == 30) {
        // Missile
        projectile.position.y -= 200 * dt; // Slower than bullets
      } else {
        // Regular bullets
        projectile.position.y -= 300 * dt;
      }
    }

    // Add floating animation to ship
    shipSprite.position.y += math.sin(_elapsedTime * 2) * 0.5;
  }

  @override
  void onRemove() {
    _shootTimer?.stop();
    if (['ship3', 'ship5', 'ship6', 'ship7'].contains(ship.id)) {
      _missileTimer?.stop();
    }
    if (ship.id == 'ship7') {
      _laserTimer?.stop();
    }
    if (ship.id == 'ship8') {
      _bombTimer?.stop();
    }
    super.onRemove();
  }

  void _shootBomb() {
    for (int i = 0; i < 3; i++) {
      final bomb = Bomb(position: shipSprite.position.clone());
      add(bomb);
    }
  }
}

// Using existing components from the project structure
class Bullet extends SpriteComponent with HasGameRef<ShipPreviewGame> {
  @override
  final double angle;
  final String bulletType;

  Bullet({required Vector2 position, this.angle = 0, required this.bulletType})
      : super(position: position);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite =
        await gameRef.loadSprite(BulletWidget.getBulletImagePath(bulletType));
    size = Vector2(10, 20);
    anchor = Anchor.center;
    angle = angle;
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y += math.cos(angle) * -400 * dt;
    position.x += math.sin(angle) * -400 * dt;
    if (position.y < -size.y) {
      removeFromParent();
    }
  }
}

class Bomb extends SpriteComponent with HasGameRef<ShipPreviewGame> {
  late Vector2 velocity;

  Bomb({required Vector2 position}) : super(position: position);

  @override
  Future<void> onLoad() async {
    super.onLoad();
    sprite = await gameRef.loadSprite('bomb.png'); // Placeholder image
    size = Vector2(20, 20);
    anchor = Anchor.center;

    final random = math.Random();
    final angle = (random.nextDouble() * math.pi) - (math.pi * 1.5);
    velocity = Vector2(math.cos(angle), math.sin(angle)) *
        (150 + random.nextDouble() * 50);
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.add(velocity * dt);
    if (position.y < -size.y) {
      removeFromParent();
    }
  }
}
