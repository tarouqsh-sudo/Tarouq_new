import ImageIO
import UIKit
import UserNotifications
import os

/// Puts the sender's picture on a push before iOS shows it (39a §5).
///
/// iOS runs this extension for every push with `mutable-content: 1`, also
/// while the app is in the background or closed, when no app code can
/// change the banner. The picture comes from FCM's `fcm_options.image`,
/// else from the push's `senderImage`. It is attached as a round picture,
/// like the app's own banners: a thumbnail on the banner, bigger when the
/// banner is opened. Without a picture, or if it can't be loaded in time,
/// the push shows as it came.
final class NotificationService: UNNotificationServiceExtension {
  private static let log = Logger(
    subsystem: "com.metagate.tarouq.NotificationService", category: "picture")

  private let lock = NSLock()
  private var contentHandler: ((UNNotificationContent) -> Void)?
  private var original: UNNotificationContent?
  private var task: URLSessionDataTask?

  override func didReceive(
    _ request: UNNotificationRequest,
    withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
  ) {
    self.contentHandler = contentHandler
    original = request.content
    guard let url = Self.pictureURL(in: request.content.userInfo),
      let content = request.content.mutableCopy() as? UNMutableNotificationContent
    else {
      finish()
      return
    }
    task = URLSession.shared.dataTask(with: url) { data, response, error in
      let status = (response as? HTTPURLResponse)?.statusCode ?? 0
      if let data = data, (200..<300).contains(status),
        let attachment = Self.attachment(from: data)
      {
        content.attachments = [attachment]
        Self.log.info("picture attached: \(url.lastPathComponent, privacy: .public)")
        self.finish(with: content)
      } else {
        Self.log.error(
          "no picture: status \(status), \(error?.localizedDescription ?? "-", privacy: .public)")
        self.finish()
      }
    }
    task?.resume()
  }

  /// iOS is about to stop the extension: show the push as it came.
  override func serviceExtensionTimeWillExpire() {
    task?.cancel()
    finish()
  }

  /// Hands iOS the push once, whichever comes first: the picture or the
  /// time limit.
  private func finish(with content: UNNotificationContent? = nil) {
    lock.lock()
    let handler = contentHandler
    contentHandler = nil
    lock.unlock()
    if let handler = handler, let shown = content ?? original {
      handler(shown)
    }
  }

  /// FCM's `fcm_options.image`, else the push's `senderImage`.
  static func pictureURL(in userInfo: [AnyHashable: Any]) -> URL? {
    let fcmOptions = userInfo["fcm_options"] as? [String: Any]
    let candidates = [fcmOptions?["image"] as? String, userInfo["senderImage"] as? String]
    for case let text? in candidates {
      let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
      if let url = URL(string: trimmed), let scheme = url.scheme?.lowercased(),
        scheme == "https" || scheme == "http"
      {
        return url
      }
    }
    return nil
  }

  /// The picture as a round PNG in a temporary file: an attachment must
  /// be a file iOS can show. ImageIO reads JPEG, PNG, HEIC and WebP, and
  /// scales down while reading, which keeps the extension's memory low.
  static func attachment(from data: Data) -> UNNotificationAttachment? {
    let options =
      [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: 600,
      ] as CFDictionary
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options),
      let png = round(UIImage(cgImage: image)).pngData()
    else { return nil }
    let folder = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      let file = folder.appendingPathComponent("sender.png")
      try png.write(to: file)
      return try UNNotificationAttachment(identifier: "sender", url: file, options: nil)
    } catch {
      log.error("attachment failed: \(error.localizedDescription, privacy: .public)")
      return nil
    }
  }

  /// The centered square of [image], cut to a circle.
  static func round(_ image: UIImage, side: CGFloat = 300) -> UIImage {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = false
    let size = CGSize(width: side, height: side)
    return UIGraphicsImageRenderer(size: size, format: format).image { _ in
      UIBezierPath(ovalIn: CGRect(origin: .zero, size: size)).addClip()
      let scale = side / min(image.size.width, image.size.height)
      let drawn = CGSize(width: image.size.width * scale, height: image.size.height * scale)
      image.draw(
        in: CGRect(
          x: (side - drawn.width) / 2, y: (side - drawn.height) / 2,
          width: drawn.width, height: drawn.height))
    }
  }
}
