import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../managers/firebase_update_manager.dart';

class DebugRemoteConfigScreen extends StatelessWidget {
  const DebugRemoteConfigScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final updateManager = Get.find<FirebaseUpdateManager>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Remote Config Debug'),
        backgroundColor: Colors.blue[900],
      ),
      body: Obx(() => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // معلومات التحديث
              _buildSection('معلومات التحديث', [
                _buildConfigItem(
                    'الإصدار الحالي', updateManager.currentVersion.value),
                _buildConfigItem(
                    'أحدث إصدار', updateManager.latestVersion.value),
                _buildConfigItem('تحديث إجباري',
                    updateManager.isForceUpdate.value.toString()),
                _buildConfigItem('تحديث متوفر',
                    updateManager.isUpdateAvailable.value.toString()),
              ]),

              const SizedBox(height: 20),

              // إعدادات اللعبة
              _buildSection('إعدادات اللعبة', [
                _buildConfigItem('معدل ظهور الأعداء',
                    updateManager.getEnemySpawnRate().toString()),
                _buildConfigItem('معدل سقوط الجواهر',
                    updateManager.getGemDropRate().toString()),
                _buildConfigItem('مضاعف النقاط',
                    updateManager.getScoreMultiplier().toString()),
                _buildConfigItem('مضاعف ضرر الصواريخ',
                    updateManager.getMissileDamageMultiplier().toString()),
                _buildConfigItem('مكافأة الجواهر اليومية',
                    updateManager.getDailyRewardGems().toString()),
              ]),

              const SizedBox(height: 20),

              // حالة الصيانة
              _buildSection('حالة النظام', [
                _buildConfigItem('وضع الصيانة',
                    updateManager.maintenanceMode.value.toString()),
                _buildConfigItem(
                    'رسالة الصيانة', updateManager.maintenanceMessage.value),
              ]),

              const SizedBox(height: 30),

              // أزرار التحكم
              _buildControlButtons(updateManager),
            ],
          )),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildConfigItem(String key, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              key,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons(FirebaseUpdateManager updateManager) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: updateManager.reloadAllConfigs,
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة تحميل الإعدادات'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: updateManager.checkForUpdatesManually,
            icon: const Icon(Icons.system_update),
            label: const Text('فحص التحديثات'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // زر اختبار وضع الصيانة (للاختبار فقط)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _testMaintenanceMode(updateManager),
            icon: const Icon(Icons.build),
            label: const Text('اختبار وضع الصيانة'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // زر اختبار التحديث الإجباري
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _testForceUpdate(updateManager),
            icon: const Icon(Icons.warning),
            label: const Text('اختبار التحديث الإجباري'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  void _testMaintenanceMode(FirebaseUpdateManager updateManager) {
    Get.dialog(
      AlertDialog(
        title: const Text('اختبار وضع الصيانة'),
        content: const Text('هذا سيحاكي تفعيل وضع الصيانة من Firebase Console'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              // محاكاة وضع الصيانة
              updateManager.maintenanceMode.value = true;
              updateManager.maintenanceMessage.value =
                  'اختبار وضع الصيانة - سيتم إنهاء الصيانة قريباً';
            },
            child: const Text('اختبار'),
          ),
        ],
      ),
    );
  }

  void _testForceUpdate(FirebaseUpdateManager updateManager) {
    Get.dialog(
      AlertDialog(
        title: const Text('اختبار التحديث الإجباري'),
        content: const Text('هذا سيحاكي وجود تحديث إجباري'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              // محاكاة التحديث الإجباري
              updateManager.isUpdateAvailable.value = true;
              updateManager.isForceUpdate.value = true;
              updateManager.latestVersion.value = '2.0.0';
              updateManager.updateMessage.value = 'تحديث إجباري مطلوب للمتابعة';
            },
            child: const Text('اختبار'),
          ),
        ],
      ),
    );
  }
}
