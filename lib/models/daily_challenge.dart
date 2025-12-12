import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flame/components.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:space_shooter_game/game/components/enemy_component.dart';

class DailyChallenge {
  static const String _completedChallengesKey = 'completed_challenges';
  final DateTime date;
  final String title;
  final String description;
  final Map<String, dynamic> boss;
  final int reward;
  bool isCompleted;
  final DateTime expiresAt;
  final List<EnemySpawnConfig> enemies;
  final BackgroundConfig background;

  DailyChallenge({
    required this.date,
    required this.title,
    required this.description,
    required this.boss,
    required this.reward,
    required this.expiresAt,
    required this.enemies,
    required this.background,
    this.isCompleted = false,
  });

  factory DailyChallenge.fromJson(Map<String, dynamic> json) {
    return DailyChallenge(
      date: DateTime.parse(json['date']),
      title: json['title'] ?? 'تحدي جديد',
      description: json['description'] ?? 'هزيمة الزعيم في الوقت المحدد',
      boss: json['boss'],
      reward: json['reward'],
      isCompleted: json['isCompleted'] ?? false,
      expiresAt: DateTime.parse(json['expiresAt']),
      enemies: (json['enemies'] as List)
          .map((e) => EnemySpawnConfig.fromJson(e))
          .toList(),
      background: BackgroundConfig.fromJson(json['background']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'title': title,
      'description': description,
      'boss': boss,
      'reward': reward,
      'isCompleted': isCompleted,
      'expiresAt': expiresAt.toIso8601String(),
      'enemies': enemies.map((e) => e.toJson()).toList(),
      'background': background.toJson(),
    };
  }

  Duration get timeRemaining => expiresAt.difference(DateTime.now());
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  static Future<void> saveCompletedChallenge(DateTime date) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final completedDates = prefs.getStringList(_completedChallengesKey) ?? [];
      completedDates.add(date.toIso8601String());
      await prefs.setStringList(_completedChallengesKey, completedDates);
      debugPrint('✅ Saved completed challenge for date: $date');
    } catch (e) {
      debugPrint('❌ Error saving completed challenge: $e');
    }
  }

  static Future<bool> isChallengeCompleted(DateTime date) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final completedDates = prefs.getStringList(_completedChallengesKey) ?? [];
      return completedDates.contains(date.toIso8601String());
    } catch (e) {
      debugPrint('❌ Error checking completed challenge: $e');
      return false;
    }
  }

  static Future<List<DailyChallenge>> loadChallenges() async {
    try {
      debugPrint('🔍 Loading daily challenges...');
      final String jsonString =
          await rootBundle.loadString('assets/data/daily_challenges.json');
      debugPrint('📄 Loaded JSON string: $jsonString');

      final Map<String, dynamic> data = json.decode(jsonString);
      debugPrint('🔄 Decoded JSON data');

      final List<dynamic> challenges = data['challenges'];
      debugPrint('📋 Found ${challenges.length} challenges');

      // Load completed challenges
      final prefs = await SharedPreferences.getInstance();
      final completedDates = prefs.getStringList(_completedChallengesKey) ?? [];

      final result = challenges.map((json) {
        final challenge = DailyChallenge.fromJson(json);
        // Mark challenge as completed if its date is in completedDates
        challenge.isCompleted =
            completedDates.contains(challenge.date.toIso8601String());
        return challenge;
      }).toList();

      debugPrint('✅ Successfully loaded ${result.length} challenges');
      return result;
    } catch (e, stackTrace) {
      debugPrint('❌ Error loading daily challenges: $e');
      debugPrint('Stack trace: $stackTrace');
      return [];
    }
  }

  static DailyChallenge today() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Verificar si ya se completó el desafío de hoy
    final isCompleted = isCompletedOnDate(today);

    // Generar un desafío basado en la fecha
    final random = math.Random(today.millisecondsSinceEpoch);

    // Seleccionar un tipo de jefe aleatorio (1-3)
    final bossType = random.nextInt(3) + 1;

    // Nombres de jefes según el tipo
    final bossNames = ['سيد النار', 'ملك الجليد', 'سيد الرعد'];

    // Crear configuración de fondo según el tipo de jefe
    final backgroundConfig = BackgroundConfig(
      // Usar los parámetros correctos según la definición de BackgroundConfig
      primaryColor: bossType == 1
          ? Color(0xFFFF4500) // Rojo para el jefe de fuego
          : bossType == 2
              ? Color(0xFF1E90FF) // Azul para el jefe de hielo
              : Color(0xFF9400D3), // Púrpura para el jefe de trueno
      secondaryColor: Colors.transparent,
      starCount: 150,
      cometCount: 0,
      scrollSpeed: 1.0,
      nebulas: [], // Lista vacía de nebulosas
    );

    // Crear el desafío con todos los parámetros requeridos
    return DailyChallenge(
      date: today,
      title:
          'تحدي ${bossNames[bossType - 1]}', // Título basado en el tipo de jefe
      description: 'هزيمة زعيم القوات الفضائية',
      reward: 500 + random.nextInt(500), // Recompensa entre 500-1000
      isCompleted: isCompleted,
      boss: {
        'type': bossType,
        'health': 5000 + random.nextInt(2000), // Salud entre 5000-7000
      },
      background: backgroundConfig,
      expiresAt: DateTime(today.year, today.month, today.day, 23, 59,
          59), // Expira al final del día
      enemies: [
        EnemySpawnConfig(
          type: EnemyType.basic,
          spawnRate: 1.0,
          probability: 1.0,
        ),
      ],
    );
  }

  // Método para verificar si un desafío está completado en una fecha específica
  static bool isCompletedOnDate(DateTime date) {
    // Implementar lógica para verificar si el desafío está completado
    // Por ejemplo, verificar en SharedPreferences
    final completedDates = getCompletedDates();
    return completedDates.any((completedDate) =>
        completedDate.year == date.year &&
        completedDate.month == date.month &&
        completedDate.day == date.day);
  }

  // Método para obtener las fechas completadas
  static List<DateTime> getCompletedDates() {
    // Implementar lógica para obtener fechas completadas
    // Por ahora, devolvemos una lista vacía
    return [];
  }
}

class EnemySpawnConfig {
  final EnemyType type;
  final double spawnRate; // Spawns per minute
  final double probability; // 0.0 to 1.0
  final Map<String, dynamic>
      properties; // Custom properties for each enemy type

  EnemySpawnConfig({
    required this.type,
    required this.spawnRate,
    required this.probability,
    this.properties = const {},
  });

  factory EnemySpawnConfig.fromJson(Map<String, dynamic> json) {
    // Default to basic enemy type if the specified type is not found
    EnemyType enemyType;
    try {
      enemyType = EnemyType.values.firstWhere(
        (e) =>
            e.toString().toLowerCase() ==
            'enemytype.${json['type']}'.toLowerCase(),
      );
    } catch (e) {
      debugPrint('⚠️ Unknown enemy type: ${json['type']}, defaulting to basic');
      enemyType = EnemyType.basic;
    }

    return EnemySpawnConfig(
      type: enemyType,
      spawnRate: json['spawnRate'].toDouble(),
      probability: json['probability'].toDouble(),
      properties: json['properties'] ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.toString().split('.').last,
      'spawnRate': spawnRate,
      'probability': probability,
      'properties': properties,
    };
  }
}

class BackgroundConfig {
  final Color primaryColor;
  final Color secondaryColor;
  final int starCount;
  final int cometCount;
  final double scrollSpeed;
  final List<NebulaConfig> nebulas;

  BackgroundConfig({
    required this.primaryColor,
    required this.secondaryColor,
    required this.starCount,
    required this.cometCount,
    required this.scrollSpeed,
    required this.nebulas,
  });

  factory BackgroundConfig.fromJson(Map<String, dynamic> json) {
    return BackgroundConfig(
      primaryColor: Color(int.parse(json['primaryColor'], radix: 16)),
      secondaryColor: Color(int.parse(json['secondaryColor'], radix: 16)),
      starCount: json['starCount'],
      cometCount: json['cometCount'],
      scrollSpeed: json['scrollSpeed'].toDouble(),
      nebulas: (json['nebulas'] as List)
          .map((e) => NebulaConfig.fromJson(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'primaryColor': primaryColor.value.toRadixString(16),
      'secondaryColor': secondaryColor.value.toRadixString(16),
      'starCount': starCount,
      'cometCount': cometCount,
      'scrollSpeed': scrollSpeed,
      'nebulas': nebulas.map((e) => e.toJson()).toList(),
    };
  }
}

class NebulaConfig {
  final Color color;
  final double size;
  final double opacity;
  final Vector2 position;

  NebulaConfig({
    required this.color,
    required this.size,
    required this.opacity,
    required this.position,
  });

  factory NebulaConfig.fromJson(Map<String, dynamic> json) {
    return NebulaConfig(
      color: Color(int.parse(json['color'], radix: 16)),
      size: json['size'].toDouble(),
      opacity: json['opacity'].toDouble(),
      position: Vector2(
        json['position']['x'].toDouble(),
        json['position']['y'].toDouble(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'color': color.value.toRadixString(16),
      'size': size,
      'opacity': opacity,
      'position': {
        'x': position.x,
        'y': position.y,
      },
    };
  }
}
