import Flutter
import UIKit
import GoogleMobileAds

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Register plugins
    GeneratedPluginRegistrant.register(with: self)
    
    // Initialize Google Mobile Ads SDK
    if #available(iOS 10.0, *) {
      // For iOS 10+ we need to set the delegate for UNUserNotificationCenter
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    
    // The Google Mobile Ads SDK is initialized by the Flutter plugin
    // No need to initialize it here as it's handled by the plugin
    
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
