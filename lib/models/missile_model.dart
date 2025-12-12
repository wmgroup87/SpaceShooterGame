class Missile {
  final String id;
  final String name;
  final String description;
  final String imagePath;
  final int price;
  final int damage;
  final double speed;
  final String type;

  Missile({
    required this.id,
    required this.name,
    required this.description,
    required this.imagePath,
    required this.price,
    required this.damage,
    required this.speed,
    required this.type,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'imagePath': imagePath,
      'price': price,
      'damage': damage,
      'speed': speed,
      'type': type,
    };
  }

  factory Missile.fromJson(Map<String, dynamic> json) {
    return Missile(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      imagePath: json['imagePath'],
      price: json['price'],
      damage: json['damage'],
      speed: json['speed'].toDouble(),
      type: json['type'],
    );
  }

  Missile copyWith({
    String? id,
    String? name,
    String? description,
    String? imagePath,
    int? price,
    int? damage,
    double? speed,
    String? type,
  }) {
    return Missile(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      price: price ?? this.price,
      damage: damage ?? this.damage,
      speed: speed ?? this.speed,
      type: type ?? this.type,
    );
  }

  @override
  String toString() {
    return 'Missile(id: $id, name: $name, description: $description, imagePath: $imagePath, price: $price, damage: $damage, speed: $speed, type: $type)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Missile &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.imagePath == imagePath &&
        other.price == price &&
        other.damage == damage &&
        other.speed == speed &&
        other.type == type;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        description.hashCode ^
        imagePath.hashCode ^
        price.hashCode ^
        damage.hashCode ^
        speed.hashCode ^
        type.hashCode;
  }
}
