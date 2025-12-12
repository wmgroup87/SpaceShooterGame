import 'package:flutter/material.dart';
import 'package:velocity_x/velocity_x.dart';

class StatBar extends StatelessWidget {
  final String label;
  final double value;
  final double maxValue;
  final Color color;

  const StatBar({
    super.key,
    required this.label,
    required this.value,
    required this.maxValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return VStack([
      // التسمية والقيمة
      HStack([
        label.text.make(),
        "${value.toInt()}/${maxValue.toInt()}".text.make(),
      ]).box.alignCenter.make(),

      8.heightBox,

      // شريط التقدم
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LinearProgressIndicator(
          value: value / maxValue,
          backgroundColor: color.withOpacity(0.2),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          minHeight: 8,
        ),
      ),
    ]).py4();
  }
}
