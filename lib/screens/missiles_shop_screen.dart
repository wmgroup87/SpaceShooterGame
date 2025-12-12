import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/game/components/missile_component_main.dart';
import 'package:velocity_x/velocity_x.dart';
import '../managers/firebase_update_manager.dart';
import '../managers/missile_manager.dart';
import '../managers/game_manager.dart';
import '../game/components/missiles_ballistic_main.dart';

class MissilesShopScreen extends StatefulWidget {
  const MissilesShopScreen({super.key});

  @override
  State<MissilesShopScreen> createState() => _MissilesShopScreenState();
}

class _MissilesShopScreenState extends State<MissilesShopScreen>
    with TickerProviderStateMixin {
  late final FirebaseUpdateManager updateManager;
  late final MissileManager missileManager;
  late final GameManager gameManager;
  late AnimationController _animationController;

  // قائمة الصواريخ المتاحة
  final List<MissileInfo> missiles = [
    MissileInfo(
      id: 'guided_missile',
      name: 'صاروخ موجه',
      description: 'صاروخ ذكي يتبع الأهداف ويسبب انفجار منطقي',
      sprite: 'guided_missile.png',
      price: 50,
      originalPrice: 50,
      damage: 150,
      type: MissileType.guided,
    ),
    MissileInfo(
      id: 'normal_missile',
      name: 'صاروخ عادي',
      description: 'صاروخ قوي يطلق 11 صاروخ في خط مستقيم',
      sprite: 'normal_missile.png',
      price: 30,
      originalPrice: 30,
      damage: 100,
      type: MissileType.normal,
    ),
    MissileInfo(
      id: 'missile_arc',
      name: 'صاروخ قوسي',
      description: 'صاروخ ينفجر في الوسط ويطلق 70 طلقة دائرية',
      sprite: 'missile_arc.png',
      price: 70,
      originalPrice: 70,
      damage: 200,
      type: MissileType.arc,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
    updateManager = Get.find<FirebaseUpdateManager>();
    missileManager = Get.find<MissileManager>();
    gameManager = Get.find<GameManager>();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(
                -3 *
                    math.sin(
                        _animationController.value * math.pi * 2), // حركة أفقية
                0, // لا توجد حركة عمودية
              ),
              child: const Icon(
                Icons.arrow_back_ios,
                color: Colors.white,
                size: 28,
              ),
            );
          },
        )
            .onTap(() => Get.back())
            .box
            .padding(EdgeInsetsGeometry.only(left: 20))
            .make(),
        title: const Text('متجر الصواريخ'),
        //backgroundColor: Colors.blue[900],
        actions: [
          // عرض عدد الجواهر
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Icon(Icons.diamond, color: Colors.amber),
                const SizedBox(width: 4),
                Obx(() => Text(
                      '${gameManager.gems}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // عرض خاص للكريسماس
          if (updateManager.hasActiveChristmasOffer()) _buildChristmasOffer(),

          // قائمة الصواريخ
          Expanded(
            child: ListView.builder(
              itemCount: missiles.length,
              itemBuilder: (context, index) {
                final missile = missiles[index];

                // الحصول على السعر من Remote Config
                final price = updateManager.getMissilePrice(missile.id);

                return _buildMissileCard(missile, price);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChristmasOffer() {
    final offers = updateManager.getSpecialOffers();
    final christmasBundle = offers.firstWhere(
      (offer) => offer['id'] == 'christmas_bundle',
      orElse: () => <String, dynamic>{},
    ) as Map<String, dynamic>?;

    if (christmasBundle == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red[700]!, Colors.green[700]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            '🎄 عرض الكريسماس الخاص! 🎁',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${christmasBundle['gems']} جوهرة بخصم ${christmasBundle['discount']}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => _purchaseChristmasBundle(christmasBundle),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.red[700],
            ),
            child: Text('اشتري الآن - \$${christmasBundle['price']}'),
          ),
        ],
      ),
    );
  }

  Widget _buildMissileCard(MissileInfo missile, int price) {
    final isDiscounted = price < missile.originalPrice;
    final currentQuantity = missileManager.getMissileQuantity(missile.id);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // صورة الصاروخ
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.asset(
                'assets/images/${missile.sprite}',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.rocket_launch, size: 30);
                },
              ),
            ),
            const SizedBox(width: 16),

            // معلومات الصاروخ
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    missile.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    missile.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // السعر
                  Row(
                    children: [
                      if (isDiscounted) ...[
                        Text(
                          '${missile.originalPrice}',
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'خصم!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      const Icon(Icons.diamond, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '$price',
                        style: TextStyle(
                          color: isDiscounted ? Colors.green : Colors.blue,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),

                  // الكمية الحالية
                  if (currentQuantity > 0)
                    Text(
                      'لديك: $currentQuantity',
                      style: TextStyle(
                        color: Colors.green[600],
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),

            // زر الشراء
            ElevatedButton(
              onPressed: () => _purchaseMissile(missile, price),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('شراء'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _purchaseMissile(MissileInfo missile, int price) async {
    // التحقق من توفر الجواهر
    if (gameManager.gems < price) {
      Get.snackbar(
        'جواهر غير كافية',
        'تحتاج إلى $price جوهرة لشراء ${missile.name}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        icon: const Icon(Icons.error, color: Colors.white),
      );
      return;
    }

    try {
      // خصم الجواهر
      await gameManager.spendGems(price);

      // إضافة الصاروخ
      await missileManager.addMissile(missile.id, 1);

      // تحديث الواجهة
      setState(() {});

      // إظهار رسالة نجاح
      Get.snackbar(
        '✅ تم الشراء بنجاح',
        'تم شراء ${missile.name}',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        icon: const Icon(Icons.check_circle, color: Colors.white),
      );
    } catch (e) {
      Get.snackbar(
        'خطأ',
        'فشل في شراء الصاروخ: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        icon: const Icon(Icons.error, color: Colors.white),
      );
    }
  }

  void _purchaseChristmasBundle(Map<String, dynamic> bundle) {
    // منطق شراء عرض الكريسماس
    Get.snackbar(
      '🎄 تهانينا!',
      'تم شراء عرض الكريسماس بنجاح!',
      backgroundColor: Colors.green,
      colorText: Colors.white,
      icon: const Icon(Icons.card_giftcard, color: Colors.white),
    );
  }
}
