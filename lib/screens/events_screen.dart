import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:space_shooter_game/managers/firebase_update_manager.dart';

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final updateManager = Get.find<FirebaseUpdateManager>();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'الأحداث الخاصة',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.purple.shade900, Colors.black],
          ),
        ),
        child: Obx(() => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // حدث الكريسماس
                if (updateManager.isChristmasEventActive)
                  _buildEventCard(
                    title: '🎄 حدث الكريسماس',
                    description: 'احصل على مكافآت مضاعفة وعروض خاصة!',
                    color: Colors.red,
                    isActive: true,
                    onTap: () {
                      // الانتقال لصفحة حدث الكريسماس
                    },
                  ),

                const SizedBox(height: 16),

                // حدث نهاية الأسبوع المضاعف
                if (updateManager.isDoubleXpWeekendActive)
                  _buildEventCard(
                    title: '⚡ نهاية أسبوع مضاعفة',
                    description: 'احصل على ضعف النقاط والجوائز!',
                    color: Colors.orange,
                    isActive: true,
                    onTap: () {
                      // الانتقال لصفحة الحدث
                    },
                  ),

                const SizedBox(height: 16),

                // حدث الزعيم الجديد
                if (updateManager.isNewBossAvailable)
                  _buildEventCard(
                    title: '👑 زعيم جديد متاح',
                    description:
                        'واجه تحدي الزعيم الجديد واحصل على مكافآت نادرة!',
                    color: Colors.purple,
                    isActive: true,
                    onTap: () {
                      // الانتقال لمعركة الزعيم
                    },
                  ),

                const SizedBox(height: 16),

                // رسالة عدم وجود أحداث
                if (!updateManager.isChristmasEventActive &&
                    !updateManager.isDoubleXpWeekendActive &&
                    !updateManager.isNewBossAvailable)
                  _buildNoEventsCard(),

                const SizedBox(height: 24),

                // قسم الأحداث القادمة
                _buildUpcomingEventsSection(),
              ],
            )),
      ),
    );
  }

  Widget _buildEventCard({
    required String title,
    required String description,
    required Color color,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Card(
      color: color.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: color, width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'نشط',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'اضغط للمشاركة',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: color,
                    size: 16,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoEventsCard() {
    return Card(
      color: Colors.grey.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey.shade600, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.event_busy,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'لا توجد أحداث نشطة حالياً',
              style: TextStyle(
                color: Colors.grey.shade300,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'تابع التطبيق للحصول على إشعارات الأحداث الجديدة',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingEventsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الأحداث القادمة',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: Colors.blue.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(color: Colors.blue.shade600, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Icon(
                  Icons.schedule,
                  color: Colors.blue,
                  size: 32,
                ),
                const SizedBox(height: 8),
                const Text(
                  'ترقب الأحداث الجديدة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'سيتم الإعلان عن الأحداث القادمة قريباً',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
