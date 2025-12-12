import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TutorialManager extends GetxController {
  static TutorialManager get instance => Get.find<TutorialManager>();

  final RxBool _tutorialCompleted = false.obs;
  final RxBool _showingTip = false.obs;

  bool get tutorialCompleted => _tutorialCompleted.value;
  bool get showingTip => _showingTip.value;

  @override
  void onInit() {
    super.onInit();
    _loadTutorialState();
  }

  Future<void> _loadTutorialState() async {
    final prefs = await SharedPreferences.getInstance();
    _tutorialCompleted.value = prefs.getBool('tutorial_completed') ?? false;
  }

  Future<void> completeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_completed', true);
    _tutorialCompleted.value = true;
  }

  void setShowingTip(bool value) {
    _showingTip.value = value;
  }

  // تتبع التقدم في النظام التعليمي
  final Map<String, bool> _completedSteps = {};

  bool isStepCompleted(String stepId) {
    return _completedSteps[stepId] ?? false;
  }

  void markStepCompleted(String stepId) {
    _completedSteps[stepId] = true;
  }

  // إعادة تعيين التقدم في النظام التعليمي
  void resetTutorialProgress() {
    _completedSteps.clear();
  }

  // التحقق من اكتمال جميع الخطوات
  bool get allStepsCompleted {
    final requiredSteps = [
      'movement',
      'shooting',
      'powerups',
      'gems',
      'boss',
    ];
    return requiredSteps.every((step) => isStepCompleted(step));
  }

  // الحصول على الخطوة التالية
  String? getNextStep() {
    final steps = [
      'movement',
      'shooting',
      'powerups',
      'gems',
      'boss',
    ];

    for (final step in steps) {
      if (!isStepCompleted(step)) {
        return step;
      }
    }
    return null;
  }

  // الحصول على نص التعليمات للخطوة الحالية
  String getInstructionForStep(String stepId) {
    switch (stepId) {
      case 'movement':
        return 'اسحب على الشاشة لتحريك مركبتك';
      case 'shooting':
        return 'مركبتك تطلق النار تلقائياً عند التحرك';
      case 'powerups':
        return 'التقط القوى المساعدة للحصول على تحسينات';
      case 'gems':
        return 'اجمع المجوهرات لشراء ترقيات في المتجر';
      case 'boss':
        return 'استعد لمواجهة الزعيم في المستوى 3!';
      default:
        return '';
    }
  }
} 