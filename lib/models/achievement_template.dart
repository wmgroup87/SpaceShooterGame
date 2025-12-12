class AchievementTemplate {
  final String id;
  final String title;
  final String description;
  final int targetValue;
  final int rewardGems;
  final String icon;

  AchievementTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.targetValue,
    required this.rewardGems,
    required this.icon,
  });

  factory AchievementTemplate.fromMap(Map<String, dynamic> map) {
    return AchievementTemplate(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      targetValue: map['targetValue'] ?? 1,
      rewardGems: map['rewardGems'] ?? 10,
      icon: map['icon'] ?? 'star',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'targetValue': targetValue,
      'rewardGems': rewardGems,
      'icon': icon,
    };
  }
}
