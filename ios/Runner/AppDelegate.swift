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
    if let usage = engineBridge.pluginRegistry.registrar(forPlugin: "ClientUsage") {
      FlutterMethodChannel(
        name: "beluga/client_usage", binaryMessenger: usage.messenger()
      ).setMethodCallHandler { call, result in
        guard call.method == "read" else {
          result(FlutterMethodNotImplemented)
          return
        }
        var data = [
          "os": "iOS",
          "osVersion": UIDevice.current.systemVersion,
          "manufacturer": "Apple"
        ]
        data["appVersion"] = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        switch UIDevice.current.userInterfaceIdiom {
        case .pad: data["deviceType"] = "Tablet"
        case .phone: data["deviceType"] = "Mobile"
        default: break
        }
        // Read only the hardware family code. Never request UIDevice.name or vendor IDs.
        var system = utsname()
        if uname(&system) == 0 {
          let model = withUnsafeBytes(of: &system.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
          }
          if model.hasPrefix("iPhone") || model.hasPrefix("iPad") || model.hasPrefix("iPod") {
            data["deviceModel"] = model
          }
        }
        result(data)
      }
    }
  }
}
