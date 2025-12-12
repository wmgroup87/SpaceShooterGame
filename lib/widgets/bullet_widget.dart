import 'package:flutter/material.dart';

class BulletWidget extends StatelessWidget {
  final String type;
  final double size;

  const BulletWidget({
    super.key,
    required this.type,
    this.size = 10,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * (type == 'missile' ? 2 : 1), // صواريخ أطول
      child: Image.asset(
        getBulletImagePath(type),
        fit: BoxFit.contain,
      ),
    );
  }

  static String getBulletImagePath(String type) {
    switch (type) {
      case 'drone1':
        return 'bullet_d1.png';
      case 'drone2':
        return 'bullet_d2.png';
      case 'drone3':
        return 'bullet_d3.png';
      case 'drone4':
        return 'bullet_d4.png';
      case 'drone5':
        return 'bullet_d5.png';
      case 'drone6':
        return 'bullet_d6.png';
      case 'fire':
        return 'bullet_fire.png';
      case 'ice':
        return 'bullet_ice.png';
      case 'photon':
        return 'bullet_photon.png';
      case 'plasma':
        return 'bullet_plasma.png';
      case 'thunder':
        return 'bullet_thunder.png';
      case 'missile':
        return 'missile_drone.png';
      default:
        return 'bullet_d1.png';
    }
  }
}
