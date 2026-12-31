import Flutter
import UIKit
import UserNotifications
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    keepOutOfBackups()
    // Who is told that a reminder was touched, or comes while the app is open.
    UNUserNotificationCenter.current().delegate = self
    // The daily task (docs/spec/06-architecture.md §8). The system wants to hear of it before the app has started.
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "io.github.tmessaoudiofficial.expenseManager.daily",
      earliestBeginInSeconds: NSNumber(value: 24 * 60 * 60)
    )
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // The ledger is in this folder (docs/spec/06-architecture.md §5.2). Its key never leaves the phone, so a copy in a
  // backup would open nowhere. The mark is on the folder, which stays when the ledger is erased, and is set at each
  // start: the system may drop it.
  private func keepOutOfBackups() {
    do {
      var folder = try FileManager.default.url(
        for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try folder.setResourceValues(values)
    } catch {
      NSLog("The ledger may be in the backups of the phone, sealed: \(error.localizedDescription)")
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
