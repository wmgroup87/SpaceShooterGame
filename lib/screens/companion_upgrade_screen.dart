import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:velocity_x/velocity_x.dart';
import 'package:flame/game.dart';
import '../models/companion_ship.dart';
import '../widgets/stat_bar.dart';
import '../controllers/player_controller.dart';
import '../game/companion_preview_game.dart';
import 'package:space_shooter_game/managers/achievement_manager_new.dart';

class CompanionUpgradeScreen extends StatefulWidget {
  final bool isLeftCompanion;

  const CompanionUpgradeScreen({
    super.key,
    required this.isLeftCompanion,
  });

  @override
  State<CompanionUpgradeScreen> createState() => _CompanionUpgradeScreenState();
}

class _CompanionUpgradeScreenState extends State<CompanionUpgradeScreen>
    with TickerProviderStateMixin {
  final CompanionShipController shipController =
      Get.put(CompanionShipController());

  final PlayerController playerController = Get.find<PlayerController>();

  final selectedShipId = RxString('');
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0B2D),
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
        title: const Text('ترقية المركبات المساعدة'),
      ),
      body: Column(
        children: [
          // شريط الموارد (الجواهر والنقاط)
          _buildResourceBar(),

          // المحتوى الرئيسي
          Expanded(
            child: Obx(() {
              final selectedShip = selectedShipId.value.isEmpty
                  ? (widget.isLeftCompanion
                      ? shipController.equippedLeftShip.value
                      : shipController.equippedRightShip.value)
                  : shipController.availableShips.firstWhere(
                      (ship) => ship.id == selectedShipId.value,
                      orElse: () => widget.isLeftCompanion
                          ? shipController.equippedLeftShip.value!
                          : shipController.equippedRightShip.value!);

              return Column(
                children: [
                  // عرض المركبة المحددة أو رسالة
                  Expanded(
                    child: SingleChildScrollView(
                      child: selectedShip != null
                          ? _buildSelectedShipDetails(selectedShip)
                          : const Text('لم يتم تجهيز أي مركبة')
                              .centered()
                              .py16(),
                    ),
                  ),

                  // قائمة المركبات المتاحة
                  _buildShipsList(),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildResourceBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Obx(() => Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // الجواهر
              HStack([
                const Icon(Icons.diamond, color: Colors.lightBlueAccent),
                8.widthBox,
                "${playerController.player.value.gems}"
                    .text
                    .xl
                    .bold
                    .color(Colors.lightBlueAccent)
                    .make(),
              ]),

              // النقاط
              HStack([
                const Icon(Icons.star, color: Colors.amber),
                8.widthBox,
                "${playerController.player.value.score}"
                    .text
                    .xl
                    .bold
                    .color(Colors.amber)
                    .make(),
              ]),
            ],
          )),
    );
  }

  Widget _buildSelectedShipDetails(CompanionShip ship) {
    return VStack([
      // عرض المركبة التفاعلي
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
          child: GameWidget<CompanionPreviewGame>(
            game: CompanionPreviewGame(ship),
          ),
        ),
      ).p16(),

      // معلومات المركبة
      VStack([
        // اسم المركبة
        ship.name.text.xl2.bold.make().centered(),

        // الوصف
        ship.description.text.make().centered().px16().py8(),

        // الإحصائيات
        VStack([
          StatBar(
            label: "الصحة",
            value: ship.health,
            maxValue: 150,
            color: Colors.green,
          ),
          StatBar(
            label: "القوة",
            value: ship.power,
            maxValue: 100,
            color: Colors.red,
          ),
          StatBar(
            label: "السرعة",
            value: ship.speed,
            maxValue: 100,
            color: Colors.blue,
          ),
          StatBar(
            label: "معدل إطلاق النار",
            value: ship.fireRate * 100,
            maxValue: 100,
            color: Colors.orange,
          ),
        ]).p12(),

        // زر الشراء أو الترقية
        if (!ship.isUnlocked)
          MaterialButton(
            onPressed: () => _purchaseShip(ship),
            color: Colors.green,
            child: "${ship.price} شراء - جوهرة ".text.white.make(),
          ).h(40).px16().py8()
        else if (widget.isLeftCompanion
            ? shipController.equippedLeftShip.value?.id != ship.id
            : shipController.equippedRightShip.value?.id != ship.id)
          MaterialButton(
            onPressed: () =>
                shipController.equipShip(ship.id, widget.isLeftCompanion),
            color: Colors.blue,
            child: "تجهيز".text.white.make(),
          ).h(40).px16().py8()
        else
          MaterialButton(
            onPressed: () => _upgradeShip(ship),
            color: Colors.amber,
            child: "ترقية (100 نقطة)".text.white.make(),
          ).h(40).px16().py8(),
      ]).card.make().p16(),
    ]);
  }

  Widget _buildShipsList() {
    return Container(
      height: 190,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          "المركبات المتاحة".text.xl.bold.make().py8(),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: shipController.availableShips.length,
              itemBuilder: (context, index) {
                final ship = shipController.availableShips[index];
                return _buildShipCard(ship);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShipCard(CompanionShip ship) {
    final isSelected = selectedShipId.value == ship.id;
    final isEquipped = widget.isLeftCompanion
        ? shipController.equippedLeftShip.value?.id == ship.id
        : shipController.equippedRightShip.value?.id == ship.id;

    return GestureDetector(
      onTap: () {
        if (selectedShipId.value == ship.id) {
          selectedShipId.value = '';
        } else {
          selectedShipId.value = ship.id;
        }
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? Colors.amber
                : (isEquipped
                    ? Colors.blue
                    : (ship.isUnlocked ? Colors.grey : Colors.green)),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: VStack([
          // صورة المركبة
          Image.asset(
            ship.imagePath,
            height: 60,
            width: 60,
          ).centered().py8(),

          // اسم المركبة
          ship.name.text.bold.make().centered(),

          if (!ship.isUnlocked)
            "${ship.price} جوهرة"
                .text
                .color(Colors.lightBlueAccent)
                .make()
                .centered(),
        ]).p8(),
      ),
    );
  }

  void _purchaseShip(CompanionShip ship) async {
    if (playerController.player.value.gems >= ship.price) {
      final success = await shipController.purchaseShip(ship.id);
      if (success) {
        // خصم الجواهر
        playerController.player.update((val) {
          if (val != null) {
            val.gems -= ship.price;
          }
        });
        await playerController.savePlayerData();

        // تحديث الإنجازات المرتبطة بشراء مركبة مساعدة
        try {
          Get.find<AchievementManager>().onCompanionShipPurchased();
        } catch (e) {
          print('AchievementManager not found: $e');
        }

        Get.snackbar(
          'تم الشراء بنجاح',
          'تم شراء ${ship.name} بنجاح',
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
        shipController.equipShip(ship.id, widget.isLeftCompanion);
      }
    } else {
      Get.snackbar(
        'خطأ في الشراء',
        'لا تملك جواهر كافية لشراء هذه المركبة',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void _upgradeShip(CompanionShip ship) {
    if (playerController.player.value.score >= 100) {
      // خصم النقاط وترقية المركبة
      playerController.player.update((val) {
        if (val != null) {
          val.score -= 100;
        }
      });
      playerController.savePlayerData();

      // تحديث إحصائيات المركبة
      final index =
          shipController.availableShips.indexWhere((s) => s.id == ship.id);
      if (index != -1) {
        final updatedShip = CompanionShip(
          id: ship.id,
          name: ship.name,
          imagePath: ship.imagePath,
          price: ship.price,
          health: ship.health * 1.2,
          power: ship.power * 1.2,
          speed: ship.speed * 1.1,
          description: ship.description,
          fireRate: ship.fireRate * 0.9,
          isUnlocked: true,
          isEquipped: true,
          bulletType: ship.bulletType,
          bulletSpeed: ship.bulletSpeed * 1.1,
          bulletDamage: (ship.bulletDamage * 1.2).toInt(),
        );
        shipController.availableShips[index] = updatedShip;

        if (widget.isLeftCompanion) {
          shipController.equippedLeftShip.value = updatedShip;
        } else {
          shipController.equippedRightShip.value = updatedShip;
        }
      }

      Get.snackbar(
        'تم الترقية بنجاح',
        'تم ترقية ${ship.name}',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } else {
      Get.snackbar(
        'خطأ في الترقية',
        'لا تملك نقاط كافية للترقية',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }
}
