// lib/models/achievement_model.dart

class Achievement {
  final String id;
  final String title;
  final String description;
  final String type; // 'daily' أو 'weekly'
  final int targetValue;
  final int rewardGems;
  final String icon;
  int dayOfWeek;
  int currentValue = 0;
  DateTime? completedAt;
  DateTime? createdAt;
  DateTime? expiresAt;
  bool isActive;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.targetValue,
    required this.rewardGems,
    required this.icon,
    this.dayOfWeek = 0,
    this.currentValue = 0,
    this.completedAt,
    this.createdAt,
    this.expiresAt,
    this.isActive = true,
  });

  bool get isCompleted => completedAt != null;
  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  // إنشاء من Remote Config
  factory Achievement.fromRemoteConfig(Map<String, dynamic> data) {
    return Achievement(
      id: data['id'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      type: data['type'] ?? 'daily',
      targetValue: data['targetValue'] ?? 1,
      rewardGems: data['rewardGems'] ?? 10,
      icon: data['icon'] ?? 'star',
      dayOfWeek: data['dayOfWeek'] ?? 0,
      isActive: data['isActive'] ?? true,
    );
  }

  // إنشاء من Map محلي
  factory Achievement.fromMap(Map<String, dynamic> map) {
    return Achievement(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      type: map['type'] ?? 'daily',
      targetValue: map['targetValue'] ?? 1,
      rewardGems: map['rewardGems'] ?? 10,
      icon: map['icon'] ?? 'star',
      dayOfWeek: map['dayOfWeek'] ?? 0,
      currentValue: map['currentValue'] ?? 0,
      isActive: map['isActive'] ?? true,
      completedAt: map['completedAt'] != null
          ? DateTime.parse(map['completedAt'])
          : null,
      createdAt:
          map['createdAt'] != null ? DateTime.parse(map['createdAt']) : null,
      expiresAt:
          map['expiresAt'] != null ? DateTime.parse(map['expiresAt']) : null,
    );
  }

  // تحويل إلى Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type,
      'targetValue': targetValue,
      'rewardGems': rewardGems,
      'icon': icon,
      'dayOfWeek': dayOfWeek,
      'currentValue': currentValue,
      'isActive': isActive,
      'completedAt': completedAt?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
    };
  }

  // نسخ مع تعديل
  Achievement copyWith({
    String? id,
    String? title,
    String? description,
    String? type,
    int? targetValue,
    int? rewardGems,
    String? icon,
    int? dayOfWeek,
    int? currentValue,
    DateTime? completedAt,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isActive,
  }) {
    return Achievement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      targetValue: targetValue ?? this.targetValue,
      rewardGems: rewardGems ?? this.rewardGems,
      icon: icon ?? this.icon,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      currentValue: currentValue ?? this.currentValue,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isActive: isActive ?? this.isActive,
    );
  }

  double get progress {
    if (isCompleted) return 1.0;
    return (currentValue / targetValue).clamp(0.0, 1.0);
  }

  // تحديث التقدم
  bool updateProgress(int value) {
    if (isCompleted) return false;

    currentValue = value < 0 ? 0 : value;

    if (currentValue >= targetValue) {
      completedAt = DateTime.now();
      return true;
    }
    return false;
  }
}
