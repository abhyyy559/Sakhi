import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // These containers hold the private database, avatar and preferences.
    // Mark the directories so replacing a file does not drop its exclusion.
    var policy = URLResourceValues()
    policy.isExcludedFromBackup = true
    let directories: [FileManager.SearchPathDirectory] = [.documentDirectory, .libraryDirectory]
    for directory in directories {
      do {
        var url = try FileManager.default.url(
          for: directory, in: .userDomainMask, appropriateFor: nil, create: true)
        try url.setResourceValues(policy)
      } catch {
        NSLog("Sakhi could not apply the local backup exclusion.")
      }
    }
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
