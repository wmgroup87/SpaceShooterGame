import 'package:flutter/foundation.dart' show kDebugMode;

class ShipModel {
  final String id;
  final String name;
  final String imagePath;
  final int price;
  final double priceUSD;
  int health;
  double speed;
  int bulletDamage;
  double fireRate;
  final String description;
  bool isUnlocked;
  bool isEquipped;
  int level;

  ShipModel({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.price,
    double? priceUSD,
    required int health,
    required double speed,
    required int bulletDamage,
    required double fireRate,
    required this.description,
    this.isUnlocked = false,
    this.isEquipped = false,
    this.level = 1,
  })  : priceUSD =
            priceUSD ?? (price > 0 ? (price / 100).ceil().toDouble() : 0.0),
        health = health,
        speed = speed,
        bulletDamage = bulletDamage,
        fireRate = fireRate;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'imagePath': imagePath,
      'price': price,
      'priceUSD': priceUSD,
      'health': health,
      'speed': speed,
      'bulletDamage': bulletDamage,
      'fireRate': fireRate,
      'description': description,
      'isUnlocked': isUnlocked,
      'isEquipped': isEquipped,
      'level': level,
    };
  }

  factory ShipModel.fromJson(Map<String, dynamic> json) {
    return ShipModel(
      id: json['id'],
      name: json['name'] ?? '',
      imagePath: json['imagePath'] ?? '',
      price: json['price'] ?? 0,
      priceUSD: json['priceUSD']?.toDouble(),
      health: json['health'] ?? 100,
      speed: (json['speed'] ?? 1.0).toDouble(),
      bulletDamage: json['bulletDamage'] ?? 10,
      fireRate: (json['fireRate'] ?? 1.0).toDouble(),
      description: json['description'] ?? '',
      isUnlocked: json['isUnlocked'] ?? false,
      isEquipped: json['isEquipped'] ?? false,
      level: json['level'] ?? 1,
    );
  }

  ShipModel copyWith({
    String? id,
    String? name,
    String? imagePath,
    int? price,
    double? priceUSD,
    int? health,
    double? speed,
    int? bulletDamage,
    double? fireRate,
    String? description,
    bool? isUnlocked,
    bool? isEquipped,
    int? level,
  }) {
    return ShipModel(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      price: price ?? this.price,
      priceUSD: priceUSD ?? this.priceUSD,
      health: health ?? this.health,
      speed: speed ?? this.speed,
      bulletDamage: bulletDamage ?? this.bulletDamage,
      fireRate: fireRate ?? this.fireRate,
      description: description ?? this.description,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      isEquipped: isEquipped ?? this.isEquipped,
      level: level ?? this.level,
    );
  }
}

class PlayerModel {
  int score;
  int gems;
  int level;
  bool hasAssistantShips;
  String currentShipId;
  Map<String, ShipModel> ships;
  List<String> activeCompanions;
  List<int> completedLevels;

  // Upgrade levels for the current ship
  int hullLevel;
  int engineLevel;
  int weaponsLevel;

  ShipModel get currentShip => ships[currentShipId]!;

  PlayerModel({
    this.score = 0,
    this.gems = 0,
    this.level = 1,
    this.hasAssistantShips = false,
    this.currentShipId = 'ship1',
    Map<String, ShipModel>? ships,
    this.activeCompanions = const [],
    this.hullLevel = 1,
    this.engineLevel = 1,
    this.weaponsLevel = 1,
    List<int>? completedLevels,
  }) : completedLevels = completedLevels ?? const [],
       ships = ships ?? {};

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'gems': gems,
      'level': level,
      'hasAssistantShips': hasAssistantShips,
      'currentShipId': currentShipId,
      'ships': ships.map((key, value) => MapEntry(key, value.toJson())),
      'activeCompanions': activeCompanions,
      'hullLevel': hullLevel,
      'engineLevel': engineLevel,
      'weaponsLevel': weaponsLevel,
    'completedLevels': completedLevels,
    };
  }

  factory PlayerModel.fromJson(Map<String, dynamic> json) {
    final ships = (json['ships'] as Map<String, dynamic>?)?.map(
          (key, value) => MapEntry(
              key, ShipModel.fromJson(Map<String, dynamic>.from(value))),
        ) ??
        {};

    // Ensure at least the default ship exists
    if (!ships.containsKey('ship1')) {
      ships['ship1'] = ShipModel(
        id: 'ship1',
        name: 'المركبة الأساسية',
        imagePath: 'ship1.png',
        price: 0,
        priceUSD: 0,
        health: 100,
        speed: 1.0,
        bulletDamage: 10,
        fireRate: 1.0,
        description: 'المركبة الافتراضية للاعب',
        isUnlocked: true,
        isEquipped: true,
      );
    }

    // Make sure level is properly loaded and defaulted to 1 if not found
    final level = json['level'] is int ? json['level'] : 1;
    final List<dynamic> completedLevelsJson = json['completedLevels'] is List ? json['completedLevels'] : [];
    final completedLevels = completedLevelsJson.map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0).where((e) => e > 0).toList();
    
    if (kDebugMode) {
      print('PlayerModel: Loading level from JSON: $level');
      print('PlayerModel: Loaded completed levels: $completedLevels');
    }

    return PlayerModel(
      score: json['score'] ?? 0,
      gems: json['gems'] ?? 0,
      level: level is int ? level : 1,
      hasAssistantShips: json['hasAssistantShips'] ?? false,
      currentShipId: json['currentShipId'] ?? 'ship1',
      ships: ships,
      activeCompanions: List<String>.from(json['activeCompanions'] ?? []),
      completedLevels: completedLevels,
      hullLevel: json['hullLevel'] ?? 1,
      engineLevel: json['engineLevel'] ?? 1,
      weaponsLevel: json['weaponsLevel'] ?? 1,
    );
  }

  PlayerModel copyWith({
    int? score,
    int? gems,
    int? level,
    bool? hasAssistantShips,
    String? currentShipId,
    Map<String, ShipModel>? ships,
    List<String>? activeCompanions,
    List<int>? completedLevels,
    int? hullLevel,
    int? engineLevel,
    int? weaponsLevel,
  }) {
    return PlayerModel(
      score: score ?? this.score,
      gems: gems ?? this.gems,
      level: level ?? this.level,
      hasAssistantShips: hasAssistantShips ?? this.hasAssistantShips,
      currentShipId: currentShipId ?? this.currentShipId,
      ships: ships ?? this.ships,
      activeCompanions: activeCompanions ?? this.activeCompanions,
      completedLevels: completedLevels ?? this.completedLevels,
      hullLevel: hullLevel ?? this.hullLevel,
      engineLevel: engineLevel ?? this.engineLevel,
      weaponsLevel: weaponsLevel ?? this.weaponsLevel,
    );
  }
}
