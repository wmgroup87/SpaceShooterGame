import 'dart:convert';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:shared_preferences/shared_preferences.dart';

class MissileData {
  final String id;
  bool isUnlocked;
  bool isEquipped;
  int quantity;
  final DateTime? lastUpdated;

  MissileData({
    required this.id,
    this.isUnlocked = false,
    this.isEquipped = false,
    this.quantity = 0,
    this.lastUpdated,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'isUnlocked': isUnlocked,
        'isEquipped': isEquipped,
        'quantity': quantity,
        'lastUpdated': lastUpdated?.toIso8601String(),
      };

  factory MissileData.fromJson(Map<String, dynamic> json) {
    try {
      return MissileData(
        id: json['id'] as String,
        isUnlocked: json['isUnlocked'] == true,
        isEquipped: json['isEquipped'] == true,
        quantity: (json['quantity'] is int) ? json['quantity'] as int : 0,
        lastUpdated: json['lastUpdated'] != null
            ? DateTime.parse(json['lastUpdated'] as String)
            : null,
      );
    } catch (e) {
      print('Error parsing MissileData: $e');
      rethrow;
    }
  }

  MissileData copyWith({
    String? id,
    bool? isUnlocked,
    bool? isEquipped,
    int? quantity,
    DateTime? lastUpdated,
  }) {
    return MissileData(
      id: id ?? this.id,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      isEquipped: isEquipped ?? this.isEquipped,
      quantity: quantity ?? this.quantity,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

class PlayerData {
  static const String _scoreKey = 'player_score';
  static const String _gemsKey = 'player_gems';
  static const String _remainingAdsKey = 'remaining_ads';
  static const String _missilesKey = 'player_missiles';
  static const String _equippedMissileKey = 'equipped_missile';
  static const int _maxDailyAds = 3;

  int _score = 0;
  int _gems = 0;
  int _remainingAds = _maxDailyAds;
  final Map<String, MissileData> _missiles = {
    'guided': MissileData(id: 'guided', quantity: 0, isUnlocked: false),
    'normal': MissileData(id: 'normal', quantity: 0, isUnlocked: false),
    'arc': MissileData(id: 'arc', quantity: 0, isUnlocked: false),
  };

  // إضافة setters للنقاط والجواهر
  set score(int value) => _score = value;
  set gems(int value) => _gems = value;

  // Initialize default missiles if they don't exist
  void _initializeMissiles() {
    final defaultMissiles = {
      'guided': MissileData(id: 'guided', quantity: 0, isUnlocked: false),
      'normal': MissileData(id: 'normal', quantity: 0, isUnlocked: false),
      'arc': MissileData(id: 'arc', quantity: 0, isUnlocked: false),
    };

    for (var entry in defaultMissiles.entries) {
      _missiles.putIfAbsent(entry.key, () => entry.value);
    }

    // إضافة تأكيد إضافي
    if (kDebugMode) {
      print('PlayerData: Initialized missiles: ${_missiles.keys.toList()}');
      _missiles.forEach((key, value) {
        print('  - $key: ${value.toJson()}');
      });
    }
  }

  // إضافة method لإضافة نوع صاروخ جديد إذا لم يكن موجوداً
  void ensureMissileExists(String missileId) {
    if (!_missiles.containsKey(missileId)) {
      _missiles[missileId] = MissileData(
        id: missileId,
        quantity: 0,
        isUnlocked: false,
        isEquipped: false,
      );

      if (kDebugMode) {
        print('PlayerData: Added missing missile: $missileId');
      }
    }
  }

  String? _equippedMissileId;

  // Getters
  int get score => _score;
  int get gems => _gems;
  int get remainingAds => _remainingAds;
  int get maxDailyAds => _maxDailyAds;

  // Initialize from shared preferences
  Future<void> load() async {
    if (kDebugMode) {
      print('PlayerData: Loading data from SharedPreferences');
    }

    final prefs = await SharedPreferences.getInstance();
    _score = prefs.getInt(_scoreKey) ?? 0;
    _gems = prefs.getInt(_gemsKey) ?? 0;
    _remainingAds = prefs.getInt(_remainingAdsKey) ?? _maxDailyAds;
    _equippedMissileId = prefs.getString(_equippedMissileKey);

    // تهيئة الصواريخ الافتراضية أولاً
    _initializeMissiles();

    // تحميل بيانات الصواريخ المحفوظة
    final missilesJson = prefs.getStringList(_missilesKey);
    if (missilesJson != null && missilesJson.isNotEmpty) {
      final loadedMissiles = <String, MissileData>{};

      for (final missileJson in missilesJson) {
        try {
          final missileMap = Map<String, dynamic>.from(
              Map.castFrom<dynamic, dynamic, String, dynamic>(
                  json.decode(missileJson)));
          final missile = MissileData.fromJson(missileMap);
          loadedMissiles[missile.id] = missile;

          if (kDebugMode) {
            print(
                'Loaded missile: ${missile.id}, quantity: ${missile.quantity}');
          }
        } catch (e) {
          if (kDebugMode) {
            print('Error loading missile data: $e');
          }
        }
      }

      // دمج البيانات المحفوظة مع الافتراضية
      _missiles.forEach((id, defaultMissile) {
        if (loadedMissiles.containsKey(id)) {
          final loaded = loadedMissiles[id]!;
          _missiles[id] = defaultMissile.copyWith(
            isUnlocked: loaded.isUnlocked,
            isEquipped: loaded.isEquipped,
            quantity: loaded.quantity,
            lastUpdated: loaded.lastUpdated,
          );
        }
      });
    }

    // تأكيد إضافي على وجود جميع الصواريخ المطلوبة
    ensureMissileExists('guided');
    ensureMissileExists('normal');
    ensureMissileExists('arc');

    if (kDebugMode) {
      print(
          'PlayerData: Final missiles after load: ${_missiles.keys.toList()}');
      _missiles.forEach((key, value) {
        print(
            '  - $key: quantity=${value.quantity}, unlocked=${value.isUnlocked}');
      });
    }
  }

  // Add score and save
  Future<void> addScore(int points) async {
    if (kDebugMode) {
      print('PlayerData: Adding $points to score (current: $_score)');
    }
    _score += points;
    await _saveToPrefs();
  }

  // Add gems
  Future<void> addGems(int amount) async {
    if (amount == 0) return;

    _gems = (_gems + amount).clamp(0, 999999);
    await _saveToPrefs();

    if (kDebugMode) {
      print('PlayerData: Added $amount gems. New total: $_gems');
    }
  }

  // Set gems to a specific value
  Future<void> setGems(int value) async {
    if (value < 0) {
      if (kDebugMode) {
        print('PlayerData: Cannot set gems to negative value: $value');
      }
      return;
    }

    _gems = value.clamp(0, 999999);
    await _saveToPrefs();

    if (kDebugMode) {
      print('PlayerData: Gems set to: $_gems');
    }
  }

  // Remove a missile from the player's inventory
  Future<void> removeMissile(String missileId) async {
    if (!_missiles.containsKey(missileId)) {
      if (kDebugMode) {
        print('PlayerData: Missile not found: $missileId');
      }
      return;
    }

    _missiles.remove(missileId);

    // If the removed missile was equipped, clear the equipped missile
    if (_equippedMissileId == missileId) {
      _equippedMissileId = null;
      if (kDebugMode) {
        print('PlayerData: Unequipped missile: $missileId');
      }
    }

    await _saveToPrefs();

    if (kDebugMode) {
      print('PlayerData: Removed missile: $missileId');
    }
  }

  // Reset all data
  Future<void> reset() async {
    _score = 0;
    _gems = 0;
    _remainingAds = _maxDailyAds;
    await _saveToPrefs();
  }

  // Reset daily ads counter
  Future<void> resetDailyAds() async {
    if (kDebugMode) {
      print('PlayerData: Resetting daily ads counter to $_maxDailyAds');
    }
    _remainingAds = _maxDailyAds;
    await _saveToPrefs();
  }

  // Decrement remaining ads
  Future<void> decrementRemainingAds() async {
    if (_remainingAds > 0) {
      _remainingAds--;
      if (kDebugMode) {
        print('PlayerData: Decremented remaining ads to $_remainingAds');
      }
      await _saveToPrefs();
    }
  }

  // Save current state to shared preferences
  Future<void> save() async {
    try {
      if (kDebugMode) {
        print(
            'PlayerData: Saving to SharedPreferences - Score: $_score, Gems: $_gems');
      }

      final prefs = await SharedPreferences.getInstance();

      // حفظ النقاط والجواهر الفعلية
      await prefs.setInt(_scoreKey, _score);
      await prefs.setInt(_gemsKey, _gems);
      await prefs.setInt(_remainingAdsKey, _remainingAds);

      // حفظ الصاروخ المجهز
      if (_equippedMissileId != null) {
        await prefs.setString(_equippedMissileKey, _equippedMissileId!);
      }

      // حفظ بيانات الصواريخ
      final missilesJsonList = _missiles.values
          .map((missile) => json.encode(missile.toJson()))
          .toList();
      await prefs.setStringList(_missilesKey, missilesJsonList);

      if (kDebugMode) {
        print('PlayerData: Missiles to save: ${_missiles.length}');
        _missiles.forEach((key, value) {
          print(
              '  - $key: ${value.quantity} (unlocked: ${value.isUnlocked}, equipped: ${value.isEquipped})');
        });

        print('PlayerData: _missiles content:');
        _missiles.forEach((key, value) {
          print('  $key: ${value.toJson()}');
        });
      }

      if (kDebugMode) {
        print('PlayerData: Successfully saved to SharedPreferences');
      }
    } catch (e) {
      if (kDebugMode) {
        print('PlayerData: Error saving to SharedPreferences: $e');
      }
      rethrow;
    }
  }

  // Missile related methods
  MissileData? getMissile(String id) {
    if (kDebugMode) {
      print('PlayerData: Getting missile $id');
      print('PlayerData: Available missiles: ${_missiles.keys.toList()}');
      print('PlayerData: Missile data: ${_missiles[id]?.toJson()}');
    }
    return _missiles[id];
  }

  bool isMissileUnlocked(String id) => _missiles[id]?.isUnlocked ?? false;
  bool isMissileEquipped(String id) => _equippedMissileId == id;
  String? get equippedMissileId => _equippedMissileId;

  Future<void> unlockMissile(String id, {int quantity = 1}) async {
    if (kDebugMode) {
      print('PlayerData: Unlocking missile $id, quantity: $quantity');
    }

    // Ensure the missile exists
    if (!_missiles.containsKey(id)) {
      _missiles[id] = MissileData(
        id: id,
        isUnlocked: true,
        quantity: 0,
      );
    }

    // Update the missile
    final missile = _missiles[id]!;
    missile.isUnlocked = true;
    missile.quantity += quantity;

    if (kDebugMode) {
      print('PlayerData: After unlock - ${missile.quantity} $id missiles');
      print('PlayerData: Missile $id data: ${missile.toJson()}');
    }

    await _saveToPrefs();
  }

  Future<void> updateMissileQuantity(String id, int newQuantity) async {
    if (newQuantity < 0) return;

    if (kDebugMode) {
      print('PlayerData: Updating missile $id quantity to $newQuantity');
    }

    _missiles.update(
      id,
      (missile) => missile..quantity = newQuantity,
      ifAbsent: () => MissileData(
        id: id,
        isUnlocked: true,
        quantity: newQuantity,
      ),
    );

    if (kDebugMode) {
      print(
          'PlayerData: After update - ${_missiles[id]?.quantity} $id missiles');
    }

    await _saveToPrefs();
  }

  Future<void> equipMissile(String id) async {
    if (_missiles[id]?.isUnlocked ?? false) {
      _equippedMissileId = id;
      await _saveToPrefs();
    }
  }

  // Save to shared preferences
  Future<void> _saveToPrefs() async {
    if (kDebugMode) {
      print(
          'PlayerData: Saving to SharedPreferences - Score: $_score, Gems: $_gems');
      print('PlayerData: Missiles to save: ${_missiles.length}');
      _missiles.forEach((id, missile) {
        print(
            '  - $id: ${missile.quantity} (unlocked: ${missile.isUnlocked}, equipped: ${missile.isEquipped})');
      });

      // Debug: Print the actual content of _missiles
      print('PlayerData: _missiles content:');
      _missiles.forEach((id, missile) {
        print('  $id: ${missile.toJson()}');
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      // Update lastUpdated timestamp for all missiles
      final now = DateTime.now();
      _missiles.updateAll((id, missile) {
        return missile.copyWith(lastUpdated: now);
      });

      // Convert missiles to JSON strings
      final missilesJson = _missiles.values.map((missile) {
        final jsonMap = missile.toJson();
        return json.encode(jsonMap);
      }).toList();

      // Save all data in a single transaction
      final success = await prefs.setStringList(_missilesKey, missilesJson);

      if (!success) {
        throw Exception('Failed to save missiles data');
      }

      // Save other data
      await Future.wait([
        prefs.setInt(_scoreKey, _score),
        prefs.setInt(_gemsKey, _gems),
        prefs.setInt(_remainingAdsKey, _remainingAds),
        if (_equippedMissileId != null)
          prefs.setString(_equippedMissileKey, _equippedMissileId!)
        else
          prefs.remove(_equippedMissileKey),
      ]);

      if (kDebugMode) {
        print('PlayerData: Successfully saved to SharedPreferences');
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('PlayerData: Error saving to SharedPreferences: $e');
        print('Stack trace: $stackTrace');
      }
      rethrow;
    }
  }

  // إضافة method لاستخدام الصاروخ
  Future<void> useMissile(String missileId, int quantity) async {
    final missile = _missiles[missileId];
    if (missile != null && missile.quantity >= quantity) {
      _missiles[missileId] = missile.copyWith(
        quantity: missile.quantity - quantity,
        lastUpdated: DateTime.now(),
      );

      if (kDebugMode) {
        print(
            'PlayerData: Used $quantity $missileId missiles. Remaining: ${_missiles[missileId]!.quantity}');
      }

      // حفظ البيانات
      await save();
    }
  }
}
