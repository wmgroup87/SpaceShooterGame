import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/input.dart';
import '../models/companion_ship.dart';

class CompanionPreviewGame extends FlameGame with TapDetector {
  final CompanionShip ship;
  late SpriteComponent shipSprite;
  late Timer _shootTimer;
  late Timer _missileTimer;
  final List<SpriteComponent> projectiles = [];
  bool isFiring = true;

  CompanionPreviewGame(this.ship) {
    print(
        'Initializing CompanionPreviewGame with ship: ${ship.id}, ${ship.imagePath}');
  }

  @override
  Future<void> onLoad() async {
    try {
      // تحميل صورة المركبة
      final shipFileName = ship.imagePath.split('assets/images/').last;
      final shipImage = await images.load(shipFileName);

      // إعداد المركبة بنفس إعدادات المركبة الرئيسية
      shipSprite = SpriteComponent(
        sprite: Sprite(shipImage),
        size: Vector2(80, 80),
        position: Vector2(size.x / 2, size.y / 1.3),
        anchor: Anchor.center,
      );
      add(shipSprite);

      // إعداد مؤقت إطلاق النار بناءً على نوع المركبة
      double shootInterval = 0.5 / ship.fireRate;
      _shootTimer = Timer(
        shootInterval,
        onTick: _shoot,
        repeat: true,
      );

      // إعداد مؤقت الصواريخ للمركبة السادسة
      _missileTimer = Timer(
        2.0, // إطلاق الصواريخ كل ثانيتين
        onTick: _shootMissile,
        repeat: true,
      );

      // تفعيل الإطلاق التلقائي للمركبات المتقدمة
      if (['drone4', 'drone5', 'drone6'].contains(ship.id)) {
        _shootTimer.start();
        if (ship.id == 'drone6') {
          _missileTimer.start();
        }
        isFiring = true;
      }
    } catch (e, stackTrace) {
      print('Error in onLoad: $e');
      print('Stack trace: $stackTrace');
    }
  }

  void _shoot() async {
    final bulletFileName = _getBulletImage();
    final bulletSprite = await loadSprite(bulletFileName);

    switch (ship.id) {
      case 'drone1':
      case 'drone2':
      case 'drone3':
        if (isFiring) {
          _shootSingleBullet(bulletSprite);
        }
        break;
      case 'drone4':
      case 'drone5':
      case 'drone6':
        _shootDualBullets(bulletSprite);
        break;
    }
  }

  void _shootMissile() async {
    if (ship.id != 'drone6') return;

    final missileSprite = await loadSprite('missile_computer.png');
    final spacing = 25.0;

    // إطلاق صاروخين
    for (double offset in [-spacing, spacing]) {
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

  String _getBulletImage() {
    return switch (ship.id) {
      'drone1' => 'bullet_d1.png',
      'drone2' => 'bullet_d2.png',
      'drone3' => 'bullet.png',
      'drone4' => 'bullet_d4.png',
      'drone5' => 'bullet_d5.png',
      'drone6' => 'bullet_d6.png',
      _ => 'bullet_d1.png',
    };
  }

  void _shootSingleBullet(Sprite bulletSprite) {
    final bullet = SpriteComponent(
      sprite: bulletSprite,
      size: Vector2(15, 20),
      position: Vector2(
        shipSprite.position.x,
        shipSprite.position.y - shipSprite.size.y / 2,
      ),
      anchor: Anchor.center,
    );
    projectiles.add(bullet);
    add(bullet);
  }

  void _shootDualBullets(Sprite bulletSprite) {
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

  @override
  void update(double dt) {
    super.update(dt);

    // تحديث مؤقتات الإطلاق
    if (isFiring || ['drone4', 'drone5', 'drone6'].contains(ship.id)) {
      _shootTimer.update(dt);
    }

    if (ship.id == 'drone6') {
      _missileTimer.update(dt);
    }

    // تحديث موقع المقذوفات
    for (final projectile in [...projectiles]) {
      projectile.position.y -= ship.bulletSpeed * dt;

      // إزالة المقذوفات خارج الشاشة
      if (projectile.position.y < -50) {
        projectile.removeFromParent();
        projectiles.remove(projectile);
      }
    }
  }

  @override
  void onTapDown(TapDownInfo info) {
    if (!['drone4', 'drone5', 'drone6'].contains(ship.id)) {
      isFiring = true;
      _shoot();
    }
  }

  @override
  void onTapUp(TapUpInfo info) {
    if (!['drone4', 'drone5', 'drone6'].contains(ship.id)) {
      isFiring = false;
    }
  }

  @override
  void onTapCancel() {
    if (!['drone4', 'drone5', 'drone6'].contains(ship.id)) {
      isFiring = false;
    }
  }
}
