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
    // app, so the screen is copied for pasting and the chat opened on the
    // number with the reader's words (the user, 2026-12-01).
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "QiraatReport")
    else { return }
    let channel = FlutterMethodChannel(
      name: "qiraat/report", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "whatsapp",
        let args = call.arguments as? [String: Any],
        let phone = args["phone"] as? String
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      let text = args["text"] as? String ?? ""
      if let path = args["image"] as? String, let image = UIImage(contentsOfFile: path) {
        UIPasteboard.general.image = image
      }
      var parts = URLComponents(string: "https://wa.me/\(phone)")
      parts?.queryItems = [URLQueryItem(
        name: "text", value: text + "\n(الصورة منسوخة: الصقها في المحادثة)")]
      guard let url = parts?.url else {
        result(false)
        return
      }
      UIApplication.shared.open(url) { ok in result(ok) }
    }
  }
}
