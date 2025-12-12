import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../space_shooter_game.dart';
import '../../managers/missile_manager.dart';
import '../../managers/ad_manager.dart';
import '../../screens/missiles_shop_screen.dart';
import 'missile_component_main.dart';

class MissileInfo {
  final String id;
  final String name;
  final String description;
  final String sprite;
  final int count;
  final int price;
  final int originalPrice; // إضافة السعر الأصلي
  final int damage;
  final MissileType type;

  MissileInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.sprite,
    this.count = 1,
    required this.price,
    required this.originalPrice, // إضافة السعر الأصلي
    required this.damage,
    required this.type,
  });
}

class MissilesBallisticMain extends PositionComponent
    with HasGameRef<SpaceShooterGame>, TapCallbacks {
  final List<MissileInfo> _missiles = [
    MissileInfo(
      id: 'guided_missile',
      name: 'صاروخ موجه',
      description: 'صاروخ ذكي يتبع الأهداف ويسبب انفجار منطقي',
      sprite: 'guided_missile.png',
      price: 50,
      originalPrice: 50, // السعر الأصلي
      damage: 150,
      type: MissileType.guided,
    ),
    MissileInfo(
      id: 'normal_missile',
      name: 'صاروخ عادي',
      description: 'صاروخ قوي يطلق 11 صاروخ في خط مستقيم',
      sprite: 'normal_missile.png',
      price: 30,
      originalPrice: 30, // السعر الأصلي
      damage: 100,
      type: MissileType.normal,
    ),
    MissileInfo(
      id: 'missile_arc',
      name: 'صاروخ قوسي',
      description: 'صاروخ ينفجر في الوسط ويطلق 70 طلقة دائرية',
      sprite: 'missile_arc.png',
      price: 70,
      originalPrice: 70, // السعر الأصلي
      damage: 200,
      type: MissileType.arc,
    ),
  ];

  final List<Sprite> _missileSprites = [];
  final List<TextComponent> _countTexts = [];
  final double _iconSize = 40.0;
  final double _padding = 10.0;
  final double _spacing = 15.0;

  late final MissileManager _missileManager;
  late final AdManager _adManager;
  late Timer _updateTimer;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _missileManager = Get.find<MissileManager>();
    _adManager = Get.find<AdManager>();

    // Load missile sprites
    for (var missile in _missiles) {
      try {
        _missileSprites.add(await gameRef.loadSprite(missile.sprite));
      } catch (e) {
        print('خطأ في تحميل صورة الصاروخ ${missile.sprite}: $e');
        _missileSprites.add(await gameRef.loadSprite('bullet.png'));
      }
    }

    // Create counter texts for each missile
    for (var i = 0; i < _missiles.length; i++) {
      final countText = TextComponent(
        text: '0',
        textRenderer: TextPaint(
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(offset: Offset(1, 1), color: Colors.black, blurRadius: 2),
            ],
          ),
        ),
        position: Vector2(
          _iconSize + _padding,
          (i * (_iconSize + _spacing)) + _iconSize / 2,
        ),
        anchor: Anchor.centerLeft,
      );
      _countTexts.add(countText);
      add(countText);
    }

    position = Vector2(
      20,
      gameRef.size.y / 2 - (_missiles.length * (_iconSize + _spacing)) / 2,
    );

    size = Vector2(
      _iconSize * 2.5,
      _iconSize * _missiles.length + _spacing * (_missiles.length - 1),
    );

    _updateTimer = Timer(
      0.5,
      onTick: _updateMissileCounts,
      repeat: true,
    );
    _updateTimer.start();
    _updateMissileCounts();
  }

  void _updateMissileCounts() {
    try {
      for (int i = 0; i < _missiles.length && i < _countTexts.length; i++) {
        final count = _missileManager.getMissileQuantity(_missiles[i].id);
        _countTexts[i].text = count.toString();
      }
    } catch (e) {
      print('خطأ في تحديث عدد الصواريخ: $e');
    }
  }

  void _showPurchaseMessage(MissileInfo missile) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blue[900]!.withOpacity(0.9),
                Colors.purple[900]!.withOpacity(0.9),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blue[400]!, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // أيقونة الصاروخ
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: const Icon(
                  Icons.rocket_launch,
                  size: 40,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 16),

              // العنوان
              Text(
                'صواريخ غير متوفرة',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // الوصف
              Text(
                'ليس لديك صواريخ من نوع "${missile.name}"\n${missile.description}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),

              // السعر
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amber),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.diamond, color: Colors.amber, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'السعر: ${missile.price} جوهرة',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // الأزرار
              Column(
                children: [
                  // زر مشاهدة الإعلان - الجديد
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _watchAdForMissile(missile),
                      icon: const Icon(Icons.play_circle_fill),
                      label: const Text('شاهد إعلان واحصل على صاروخ مجاني'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // الأزرار الأخرى
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // زر الشراء
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Get.back();
                            Get.to(() => MissilesShopScreen());
                          },
                          icon: const Icon(Icons.shopping_cart),
                          label: const Text('المتجر'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // زر الإلغاء
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => Get.back(),
                          icon: const Icon(Icons.close),
                          label: const Text('إلغاء'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[600],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // دالة مشاهدة الإعلان للحصول على صاروخ
  Future<void> _watchAdForMissile(MissileInfo missile) async {
    try {
      Get.back(); // إغلاق النافذة

      // عرض رسالة تحميل
      Get.snackbar(
        'جاري التحميل',
        'جاري تحميل إعلان المكافأة...',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.blue.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.hourglass_empty, color: Colors.white),
      );

      // مشاهدة الإعلان
      final success = await _adManager.showRewardedAd(rewardAmount: 0);

      if (success) {
        // إضافة صاروخ مجاني
        await _missileManager.addMissile(missile.id, 1);

        // تحديث العدادات
        _updateMissileCounts();

        // عرض رسالة نجاح
        Get.snackbar(
          '🎉 تهانينا!',
          'تم الحصول على ${missile.name} مجاناً!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withOpacity(0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
          icon: const Icon(Icons.rocket_launch, color: Colors.white),
        );
      } else {
        // فشل في عرض الإعلان
        Get.snackbar(
          'خطأ',
          'فشل في عرض الإعلان. يرجى المحاولة مرة أخرى',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
          icon: const Icon(Icons.error, color: Colors.white),
        );
      }
    } catch (e) {
      print('خطأ في مشاهدة الإعلان: $e');
      Get.snackbar(
        'خطأ',
        'حدث خطأ أثناء مشاهدة الإعلان',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.error, color: Colors.white),
      );
    }
  }

  Future<void> _fireMissile(int index) async {
    if (index < 0 || index >= _missiles.length) return;

    final missile = _missiles[index];

    // التحقق من توفر الصاروخ
    if (!_missileManager.hasMissile(missile.id)) {
      _showPurchaseMessage(missile);
      return;
    }

    // الحصول على موقع اللاعب
    final playerPos = gameRef.getPlayerPosition();
    if (playerPos == null) return;

    try {
      // تحميل صورة الصاروخ
      final sprite = await gameRef.loadSprite(missile.sprite);

      // إطلاق الصاروخ حسب نوعه
      if (missile.type == MissileType.normal) {
        // للصاروخ العادي - إطلاق 11 صاروخ في خط مستقيم
        const int missileCount = 11;
        const double spacing = 40.0;

        final totalWidth = (missileCount - 1) * spacing;
        final startX = (gameRef.size.x - totalWidth) / 2;

        for (int i = 0; i < missileCount; i++) {
          final position = Vector2(
            startX + i * spacing,
            gameRef.size.y - 20,
          );

          final speedMultiplier = 1.87;
          final direction = Vector2(0, -1 * speedMultiplier);

          final missileComponent = MissileComponentMain(
            type: missile.type,
            sprite: sprite,
            position: position,
            initialVelocity: direction,
            damage: missile.damage,
          );

          gameRef.add(missileComponent);
        }
      } else {
        // للصواريخ الأخرى - إطلاق صاروخ واحد
        final missileComponent = MissileComponentMain(
          type: missile.type,
          sprite: sprite,
          position: playerPos.clone(),
          initialVelocity: Vector2(0, -1),
          damage: missile.damage,
        );
        gameRef.add(missileComponent);
      }

      // استخدام الصاروخ
      await _missileManager.useMissile(missile.id);
      _updateMissileCounts();

      // تشغيل صوت إطلاق الصاروخ (إذا كان متاحاً)
      try {
        // gameRef.playSound('missile_launch.wav');
      } catch (e) {
        // تجاهل خطأ الصوت
      }
    } catch (e) {
      print('خطأ في إطلاق الصاروخ: $e');
      Get.snackbar(
        'خطأ',
        'فشل في إطلاق الصاروخ',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withOpacity(0.8),
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
    }
  }

  @override
  bool onTapDown(TapDownEvent event) {
    final localPosition = event.localPosition;

    for (var i = 0; i < _missiles.length; i++) {
      final missileY = i * (_iconSize + _spacing);
      final missileRect = Rect.fromLTWH(0, missileY, _iconSize, _iconSize);

      if (missileRect.contains(localPosition.toOffset())) {
        _fireMissile(i);
        return true;
      }
    }
    return false;
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < _missiles.length; i++) {
      final missileY = i * (_iconSize + _spacing);
      final hasCount = _missileManager.getMissileQuantity(_missiles[i].id) > 0;

      // رسم خلفية الصاروخ
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, missileY, _iconSize, _iconSize),
          const Radius.circular(8),
        ),
        Paint()
          ..color = hasCount
              ? Colors.blue.withOpacity(0.3)
              : Colors.grey.withOpacity(0.3)
          ..style = PaintingStyle.fill,
      );

      // رسم صورة الصاروخ
      if (i < _missileSprites.length) {
        _missileSprites[i].render(
          canvas,
          position: Vector2(0, missileY),
          size: Vector2.all(_iconSize),
        );
      }

      // رسم إطار ملون حول الصاروخ
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, missileY, _iconSize, _iconSize),
          const Radius.circular(8),
        ),
        Paint()
          ..color = hasCount
              ? Colors.blue.withOpacity(0.8)
              : Colors.red.withOpacity(0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // رسم تأثير عدم التوفر
      if (!hasCount) {
        // خلفية شفافة متدرجة
        final gradient = RadialGradient(
          colors: [
            Colors.grey.withOpacity(0.3),
            Colors.black.withOpacity(0.7),
          ],
        );

        final rect = Rect.fromLTWH(0, missileY, _iconSize, _iconSize);
        final paint = Paint()
          ..shader = gradient.createShader(rect)
          ..style = PaintingStyle.fill;

        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          paint,
        );

        // نقاط تشير لعدم التوفر
        final dotPaint = Paint()
          ..color = Colors.red.withOpacity(0.7)
          ..style = PaintingStyle.fill;

        final centerX = _iconSize / 2;
        final centerY = missileY + _iconSize / 2;
        final dotRadius = 2.0;
        final spacing = 8.0;

        // رسم 3 نقاط أفقية
        for (int i = -1; i <= 1; i++) {
          canvas.drawCircle(
            Offset(centerX + (i * spacing), centerY),
            dotRadius,
            dotPaint,
          );
        }
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _updateTimer.update(dt);
  }

  @override
  void onRemove() {
    _updateTimer.stop();
    super.onRemove();
  }

  // إعادة تحميل البيانات
  Future<void> reload() async {
    await _missileManager.reloadMissiles();
    _updateMissileCounts();
  }

  // الحصول على معلومات الصاروخ
  MissileInfo? getMissileInfo(int index) {
    if (index >= 0 && index < _missiles.length) {
      return _missiles[index];
    }
    return null;
  }

  // تحديث الموقع
  void updatePosition() {
    position = Vector2(
      20,
      gameRef.size.y / 2 - (_missiles.length * (_iconSize + _spacing)) / 2,
    );
  }

  // تحديث عدد الصواريخ يدوياً
  void updateMissileCount(int index, int count) {
    if (index >= 0 && index < _countTexts.length) {
      _countTexts[index].text = count.toString();
    }
  }

  // إضافة صاروخ مجاني (يمكن استدعاؤها من خارج الكلاس)
  Future<void> addFreeMissile(String missileId) async {
    await _missileManager.addMissile(missileId, 1);
    _updateMissileCounts();
  }

  // الحصول على قائمة الصواريخ المتاحة
  List<MissileInfo> get availableMissiles => _missiles;

  // التحقق من توفر الصاروخ
  bool hasMissile(String missileId) {
    return _missileManager.hasMissile(missileId);
  }

  // الحصول على عدد صاروخ معين
  int getMissileCount(String missileId) {
    return _missileManager.getMissileQuantity(missileId);
  }

  // تحديث كميات الصواريخ من PlayerController
  void refreshMissileQuantities() {
    _updateMissileCounts();
  }

  // تحديث البيانات من MissileManager
  Future<void> refreshData() async {
    try {
      await _missileManager.reloadMissiles();
      _updateMissileCounts();
    } catch (e) {
      print('خطأ في تحديث بيانات الصواريخ: $e');
    }
  }

  // إعادة تحميل وتحديث جميع البيانات
  Future<void> forceRefresh() async {
    try {
      // إعادة تحميل البيانات
      await _missileManager.reloadMissiles();

      // تحديث العدادات
      _updateMissileCounts();

      // إعادة تشغيل المؤقت
      _updateTimer.stop();
      _updateTimer.start();
    } catch (e) {
      print('خطأ في إعادة تحميل البيانات: $e');
    }
  }
}
