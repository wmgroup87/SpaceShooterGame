import 'dart:async';
import 'package:flutter/material.dart';

class GameTip extends StatefulWidget {
  final String message;
  final Duration duration;
  final VoidCallback? onDismiss;

  const GameTip({
    super.key,
    required this.message,
    this.duration = const Duration(seconds: 3),
    this.onDismiss,
  });

  @override
  State<GameTip> createState() => _GameTipState();
}

class _GameTipState extends State<GameTip> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, -0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();

    // Set up dismiss timer
    _dismissTimer = Timer(widget.duration, () {
      _dismiss();
    });
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      if (widget.onDismiss != null) {
        widget.onDismiss!();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.8),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: Colors.blue.withOpacity(0.5),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lightbulb_outline,
                color: Colors.yellow.shade600,
                size: 24,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  widget.message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontFamily: 'Cairo',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GameTipsManager {
  static final List<String> _tips = [
    'اجمع المجوهرات لشراء مركبات جديدة!',
    'احذر من الأعداء المدرعين - تحتاج لضربات أكثر لتدميرهم',
    'المركبات المساعدة تزيد من قوتك النارية',
    'التقط القوى المساعدة للحصول على تحسينات مؤقتة',
    'كل 3 مستويات ستواجه زعيماً قوياً',
    'يمكنك إيقاف اللعبة مؤقتاً بالضغط على زر الإيقاف',
    'بعض الأعداء لديهم قدرات خاصة - راقب تحركاتهم',
    'استخدم المجوهرات لترقية مركبتك في المتجر',
    'جرب المركبات المختلفة - كل منها له مميزاته الخاصة',
    'احتفظ بالقوى المساعدة لمواجهة الزعماء',
  ];

  static int _lastTipIndex = -1;

  static String getRandomTip() {
    if (_tips.isEmpty) return '';

    int index;
    do {
      index = DateTime.now().millisecondsSinceEpoch % _tips.length;
    } while (index == _lastTipIndex && _tips.length > 1);

    _lastTipIndex = index;
    return _tips[index];
  }
}
