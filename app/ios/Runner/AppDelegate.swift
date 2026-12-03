import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // «الإبلاغ عن خطأ»: WhatsApp takes no picture for a number from another
    // app on iOS, so the screen with the reader's words goes by the share
    // sheet, a picture and its caption, not a file; then his voice clip by a
    // second sheet, a message of its own (the user, 2026-12-01).
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "QiraatReport")
    else { return }
    let channel = FlutterMethodChannel(
      name: "qiraat/report", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      // The mushaf's PDF: by the system's share sheet, where WhatsApp,
      // Telegram, Facebook, mail and «حفظ في الملفات» stand; the apps can't
      // be listed on iOS, so the app's own sheet is skipped (the user,
      // 2026-12-03).
      if call.method == "share" || call.method == "saveDownload" {
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String,
          let root = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first
        else {
          result(call.method == "share" ? false : nil)
          return
        }
        AppDelegate.share([URL(fileURLWithPath: path)], from: root, then: nil)
        result(call.method == "share" ? true : "الملفات")
        return
      }
      guard call.method == "whatsapp",
        let args = call.arguments as? [String: Any]
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      var first: [Any] = []
      if let text = args["text"] as? String { first.append(text) }
      if let path = args["image"] as? String, let image = UIImage(contentsOfFile: path) {
        first.append(image)
      }
      let audio = (args["audio"] as? String).map { URL(fileURLWithPath: $0) }
      guard
        let root = UIApplication.shared.connectedScenes
          .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
          .first
      else {
        result(false)
        return
      }
      AppDelegate.share(first, from: root) { done in
        // The voice clip after the picture was sent.
        if done, let audio = audio {
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            AppDelegate.share([audio], from: root, then: nil)
          }
        }
      }
      result(true)
    }
  }

  /// [items] by the share sheet over the screen's top, [then] told whether
  /// they were sent.
  static func share(
    _ items: [Any], from root: UIViewController, then: ((Bool) -> Void)?
  ) {
    var top = root
    while let shown = top.presentedViewController { top = shown }
    let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
    sheet.completionWithItemsHandler = { _, completed, _, _ in then?(completed) }
    // On the iPad the sheet stands over the screen's middle.
    if let popover = sheet.popoverPresentationController {
      popover.sourceView = top.view
      popover.sourceRect = CGRect(
        x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
      popover.permittedArrowDirections = []
    }
    top.present(sheet, animated: true)
  }
}
