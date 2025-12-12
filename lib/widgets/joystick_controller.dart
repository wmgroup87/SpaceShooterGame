import 'package:flutter/material.dart';

class JoystickController extends StatelessWidget {
  final Function(Offset) onDirectionChanged;

  const JoystickController({
    super.key,
    required this.onDirectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    // تنفيذ عصا التحكم
    return Container(
        // ...
        );
  }
}
