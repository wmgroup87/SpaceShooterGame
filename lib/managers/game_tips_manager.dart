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