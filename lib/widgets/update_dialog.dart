import 'package:flutter/material.dart';

class UpdateDialog extends StatelessWidget {
  final VoidCallback onUpdate;
  final VoidCallback onLater;
  final bool isForced;

  const UpdateDialog({
    super.key,
    required this.onUpdate,
    required this.onLater,
    this.isForced = false,
  });

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => !isForced,
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue[900]!, Colors.purple[900]!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.blue[400]!, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // أيقونة التحديث
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: const Icon(
                  Icons.system_update,
                  size: 40,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 16),

              // العنوان
              Text(
                isForced ? 'تحديث مطلوب' : 'تحديث متوفر',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // الوصف
              Text(
                isForced
                    ? 'يجب تحديث اللعبة للمتابعة'
                    : 'تحديث جديد متوفر يحتوي على تحسينات ومميزات جديدة',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 20),

              // الأزرار
              if (!isForced) ...[
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onLater,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[600],
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('لاحقاً'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onUpdate,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('تحديث الآن'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onUpdate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('تحديث الآن'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
