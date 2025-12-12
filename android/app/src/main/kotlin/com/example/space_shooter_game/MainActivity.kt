package com.example.space_shooter_game

import io.flutter.embedding.android.FlutterActivity
import com.applovin.sdk.AppLovinSdk

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        
        // تهيئة AppLovin SDK
        AppLovinSdk.getInstance(this).mediationProvider = "max"
        AppLovinSdk.initializeSdk(this) { configuration ->
            // SDK تم تهيئته، يمكنك الآن تحميل الإعلانات
        }
    }
}
