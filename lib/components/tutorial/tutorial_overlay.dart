import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TutorialOverlay extends StatefulWidget {
  final Function() onComplete;

  const TutorialOverlay({
    super.key,
    required this.onComplete,
  });

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  int _currentStep = 0;
  final bool _isVisible = true;

  final List<TutorialStep> _tutorialSteps = [
    TutorialStep(
      title: 'مرحباً بك في لعبة مطلق النار الفضائي!',
      description: 'دعني أريك كيف تلعب...',
      position: TutorialPosition.center,
    ),
    TutorialStep(
      title: 'التحكم في المركبة',
      description: 'اسحب على الشاشة للتحرك. المركبة ستطلق النار تلقائياً.',
      position: TutorialPosition.bottom,
    ),
    TutorialStep(
      title: 'جمع المجوهرات',
      description: 'اجمع المجوهرات لشراء مركبات وترقيات جديدة!',
      position: TutorialPosition.top,
    ),
    TutorialStep(
      title: 'قوى خاصة',
      description: 'التقط القوى المساعدة للحصول على تحسينات مؤقتة!',
      position: TutorialPosition.center,
    ),
    TutorialStep(
      title: 'زعماء المراحل',
      description: 'كل 3 مستويات ستواجه زعيماً قوياً. استعد جيداً!',
      position: TutorialPosition.center,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < _tutorialSteps.length - 1) {
      setState(() {
        _currentStep++;
      });
      _animationController.reset();
      _animationController.forward();
    } else {
      _completeTutorial();
    }
  }

  Future<void> _completeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_completed', true);

    if (mounted) {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) return const SizedBox.shrink();

    final currentStep = _tutorialSteps[_currentStep];
    final screenSize = MediaQuery.of(context).size;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          // Semi-transparent background
          Container(
            color: Colors.black.withOpacity(0.7),
          ),

          // Tutorial content
          FadeTransition(
            opacity: _fadeAnimation,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: _buildTutorialContent(currentStep, screenSize),
              ),
            ),
          ),

          // Skip button
          Positioned(
            top: 40,
            right: 20,
            child: TextButton(
              onPressed: _completeTutorial,
              child: const Text(
                'تخطي',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: 'Cairo',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTutorialContent(TutorialStep step, Size screenSize) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: screenSize.width * 0.8,
        maxHeight: screenSize.height * 0.8,
      ),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.blue.withOpacity(0.5),
          width: 2,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            step.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Text(
            step.description,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontFamily: 'Cairo',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: _nextStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              padding: const EdgeInsets.symmetric(
                horizontal: 30,
                vertical: 15,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: Text(
              _currentStep < _tutorialSteps.length - 1
                  ? 'التالي'
                  : 'ابدأ اللعب',
              style: const TextStyle(
                fontSize: 18,
                fontFamily: 'Cairo',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${_currentStep + 1}/${_tutorialSteps.length}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontFamily: 'Cairo',
            ),
          ),
        ],
      ),
    );
  }
}

class TutorialStep {
  final String title;
  final String description;
  final TutorialPosition position;

  TutorialStep({
    required this.title,
    required this.description,
    required this.position,
  });
}

enum TutorialPosition {
  top,
  center,
  bottom,
}
