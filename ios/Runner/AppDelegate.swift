import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  /// The notification-center delegate the plugins leave in place once the
  /// app has launched (awesome_notifications takes it when the launch
  /// notification is posted). This class sits in front of it: see
  /// willPresent.
  private var pluginNotificationDelegate: UNUserNotificationCenterDelegate?

  /// `.alert`, deprecated since iOS 14 in favour of `.banner` + `.list`.
  private static let legacyAlert = UNNotificationPresentationOptions(rawValue: 1 << 2)

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    UNUserNotificationCenter.current().delegate = self
    // awesome_notifications makes itself the delegate when
    // didFinishLaunchingNotification is posted, right after this method
    // returns. Step in front of whoever holds it then.
    DispatchQueue.main.async { [weak self] in
      self?.standInFrontOfNotificationDelegate()
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func standInFrontOfNotificationDelegate() {
    let center = UNUserNotificationCenter.current()
    if let current = center.delegate, current !== self {
      pluginNotificationDelegate = current
    }
    center.delegate = self
  }

  /// A notification arriving while the app is open. The plugins still get
  /// it (firebase_messaging's onMessage, the badge), but:
  ///  - an FCM push isn't shown by iOS: the Dart side shows its own banner
  ///    for it (none for the chat on screen), as firebase_messaging is told
  ///    (no alert, badge or sound in the foreground). awesome_notifications
  ///    answered `.alert` for it too, so it showed twice;
  ///  - the app's own notifications keep what awesome decides, but its
  ///    `.alert` becomes `.banner` + `.list`: a real iPhone on iOS 27 no
  ///    longer shows `.alert`, so they never appeared.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    let isFcmPush =
      notification.request.trigger is UNPushNotificationTrigger
      && notification.request.content.userInfo["gcm.message_id"] != nil
    let present: (UNNotificationPresentationOptions) -> Void = { options in
      completionHandler(isFcmPush ? [] : Self.modernised(options))
    }
    if let inner = pluginNotificationDelegate,
      inner.responds(
        to: #selector(
          UNUserNotificationCenterDelegate.userNotificationCenter(_:willPresent:withCompletionHandler:)
        ))
    {
      inner.userNotificationCenter?(center, willPresent: notification, withCompletionHandler: present)
    } else {
      super.userNotificationCenter(center, willPresent: notification, withCompletionHandler: present)
    }
  }

  /// A tap: handed on unchanged.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if let inner = pluginNotificationDelegate,
      inner.responds(
        to: #selector(
          UNUserNotificationCenterDelegate.userNotificationCenter(_:didReceive:withCompletionHandler:)
        ))
    {
      inner.userNotificationCenter?(
        center, didReceive: response, withCompletionHandler: completionHandler)
    } else {
      super.userNotificationCenter(
        center, didReceive: response, withCompletionHandler: completionHandler)
    }
  }

  private static func modernised(_ options: UNNotificationPresentationOptions)
    -> UNNotificationPresentationOptions
  {
    guard options.contains(legacyAlert) else { return options }
    var result = options
    result.remove(legacyAlert)
    result.formUnion([.banner, .list])
    return result
  }
}
