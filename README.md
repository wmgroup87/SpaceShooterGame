

خطوات الإعداد في Firebase Console:
الخطوة 1: إنشاء المعاملات
اذهب إلى Firebase Console
اختر مشروعك
من القائمة الجانبية: Engage → Remote Config
اضغط Create configuration

الخطوة 2: إضافة المعاملات الأساسية
Parameter name: force_update
Default value: false
Data type: Boolean
Description: إجبار المستخدم على التحديث

Parameter name: latest_version  
Default value: 1.0.0
Data type: String
Description: أحدث إصدار متوفر

Parameter name: update_message
Default value: تحديث جديد متوفر يحتوي على تحسينات ومميزات جديدة
Data type: String  
Description: رسالة التحديث

Parameter name: download_url_android
Default value: <https://play.google.com/store/apps/details?id=com.yourcompany.spaceshooter>
Data type: String
Description: رابط Google Play Store

Parameter name: download_url_ios
Default value: <https://apps.apple.com/app/space-shooter/id123456789>
Data type: String
Description: رابط App Store

الخطوة 3: إعدادات اللعبة

Parameter name: game_config
Data type: JSON
Default value:
{
  "enemy_spawn_rate": 1.0,
  "gem_drop_rate": 0.05,
  "score_multiplier": 1.0,
  "missile_damage_multiplier": 1.0,
  "boss_health_multiplier": 1.0,
  "power_up_spawn_rate": 30.0,
  "daily_reward_gems": 10,
  "ad_reward_multiplier": 1.0
}

Parameter name: maintenance_mode
Default value: false
Data type: Boolean
Description: وضع الصيانة

Parameter name: maintenance_message
Default value: الخادم تحت الصيانة. يرجى المحاولة لاحقاً.
Data type: String
Description: رسالة الصيانة

الخطوة 4: إعدادات المتجر

Parameter name: shop_config
Data type: JSON
Default value:
{
  "gem_packages": [
    {"gems": 100, "price": 0.99},
    {"gems": 500, "price": 4.99},
    {"gems": 1200, "price": 9.99},
    {"gems": 2500, "price": 19.99}
  ],
  "missile_prices": {
    "guided_missile": 50,
    "normal_missile": 30,
    "missile_arc": 70
  }
}

daily_challenge_templates:
[
  {
    "id": "boss_battle",
    "title_templates": [
      "معركة {boss_name}",
      "تحدي {boss_name}",
      "مواجهة {boss_name} الأسطوري"
    ],
    "description": "هزيمة الزعيم في معركة ملحمية",
    "difficulty_multiplier": 1.0
  }
]

challenge_boss_templates:

[
  {
    "id": "fire_lord",
    "name": "سيد النار",
    "type": 1,
    "sprite": "boss_fire.png",
    "base_health": 5500,
    "health_variation": 1500,
    "theme": {
      "primary_color": "FFFF4500",
      "secondary_color": "FFFFD700",
      "star_count": 100,
      "comet_count": 2,
      "scroll_speed": 1.2,
      "enemies": [
        {
          "type": "bomber",
          "spawn_rate": 1.0,
          "probability": 0.7,
          "properties": {"health": 3, "damage": 20}
        }
      ]
    }
  }
]

challenge_config:
{
  "base_reward": 500,
  "reward_variation": 300,
  "completion_bonus": 100,
  "reset_time": "00:00:00"
}

🎯 إعداد الشروط (Conditions):

1. شرط المنصة:
Condition name: Android Users
Rule: Platform == Android

Condition name: iOS Users  
Rule: Platform == iOS

2. شرط الإصدار:
Condition name: Old Version Users
Rule: App version < 1.2.0

3. شرط المنطقة:
Condition name: Arabic Users
Rule: Country/Region in ['SA', 'AE', 'EG', 'JO', 'LB']

📊 مثال على الإعداد المتقدم:
للمعامل latest_version:
الشرط القيمة الوصف
Default 1.0.0 للجميع
Android Users 1.1.0 للأندرويد فقط
iOS Users 1.0.5 للآيفون فقط
للمعامل force_update:
الشرط القيمة الوصف
Default false اختياري
Old Version Users true إجباري للإصدارات القديمة
