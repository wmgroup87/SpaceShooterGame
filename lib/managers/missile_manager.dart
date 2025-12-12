import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class MissileManager extends GetxController {
  final RxMap<String, int> _missiles = <String, int>{}.obs;

  // بيانات الصواريخ المتاحة
  final Map<String, Map<String, dynamic>> availableMissiles = {
    'guided_missile': {
      'name': 'صاروخ موجه',
      'description': 'صاروخ ذكي يتبع الأهداف تلقائياً',
      'price': 50,
      'damage': 150,
      'sprite': 'guided_missile.png',
    },
    'normal_missile': {
      'name': 'صاروخ عادي',
      'description': 'صاروخ قوي يطلق 11 صاروخ في خط مستقيم',
      'price': 30,
      'damage': 100,
      'sprite': 'normal_missile.png',
    },
    'missile_arc': {
      'name': 'صاروخ قوسي',
      'description': 'صاروخ منحني يتجه نحو وسط الشاشة',
      'price': 70,
      'damage': 200,
      'sprite': 'missile_arc.png',
    },
  };

  Map<String, int> get missiles => _missiles;

  @override
  Future<void> onInit() async {
    super.onInit();
    await loadMissiles();
  }

  Future<void> loadMissiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final missilesData = prefs.getString('missiles');

      if (missilesData != null) {
        final Map<String, dynamic> data = json.decode(missilesData);
        _missiles.clear();
        data.forEach((key, value) {
          _missiles[key] = value as int;
        });
      } else {
        // إعطاء اللاعب بعض الصواريخ في البداية
        _missiles['normal_missile'] = 3;
        _missiles['guided_missile'] = 1;
        _missiles['missile_arc'] = 0;
        await saveMissiles();
      }
    } catch (e) {
      print('خطأ في تحميل الصواريخ: $e');
      // قيم افتراضية في حالة الخطأ
      _missiles['normal_missile'] = 3;
      _missiles['guided_missile'] = 1;
      _missiles['missile_arc'] = 0;
    }
  }

  Future<void> saveMissiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final missilesData = json.encode(_missiles);
      await prefs.setString('missiles', missilesData);
    } catch (e) {
      print('خطأ في حفظ الصواريخ: $e');
    }
  }

  Future<void> addMissile(String missileId, int quantity) async {
    _missiles[missileId] = (_missiles[missileId] ?? 0) + quantity;
    await saveMissiles();
  }

  Future<void> useMissile(String missileId) async {
    if ((_missiles[missileId] ?? 0) > 0) {
      _missiles[missileId] = _missiles[missileId]! - 1;
      await saveMissiles();
    }
  }

  int getMissileQuantity(String missileId) {
    return _missiles[missileId] ?? 0;
  }

  bool hasMissile(String missileId) {
    return getMissileQuantity(missileId) > 0;
  }

  Future<void> reloadMissiles() async {
    await loadMissiles();
  }

  void updateMissileCount(String missileId, int count) {
    _missiles[missileId] = count;
  }

  // إضافة method جديد
  Map<String, int> getAllQuantities() {
    return Map<String, int>.from(_missiles);
  }

  // إضافة method لإجمالي الصواريخ
  int getTotalMissiles() {
    return _missiles.values.fold(0, (sum, count) => sum + count);
  }

  // إضافة method لأعلى كمية صاروخ
  String getMostAvailableMissile() {
    if (_missiles.isEmpty) return 'normal_missile';

    String topMissile = _missiles.keys.first;
    int maxCount = _missiles[topMissile] ?? 0;

    for (final entry in _missiles.entries) {
      if (entry.value > maxCount) {
        maxCount = entry.value;
        topMissile = entry.key;
      }
    }

    return topMissile;
  }

  // إضافة method لقائمة الصواريخ المتاحة فقط
  List<String> getAvailableMissileIds() {
    return _missiles.entries
        .where((entry) => entry.value > 0)
        .map((entry) => entry.key)
        .toList();
  }
}
