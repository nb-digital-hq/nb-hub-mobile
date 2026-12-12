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
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NBPerfilStorage")
    else { return }
    FlutterMethodChannel(name: "com.nbhub/perfil", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { call, result in
        guard call.method == "directorio" else {
          result(FlutterMethodNotImplemented)
          return
        }
        do {
          let manager = FileManager.default
          var folder = try manager.url(
            for: .applicationSupportDirectory, in: .userDomainMask,
            appropriateFor: nil, create: true
          ).appendingPathComponent("PerfilLocal", isDirectory: true)
          try manager.createDirectory(at: folder, withIntermediateDirectories: true)
          var values = URLResourceValues()
          values.isExcludedFromBackup = true
          try folder.setResourceValues(values)
          result(folder.path)
        } catch {
          result(FlutterError(code: "PERFIL_STORAGE", message: nil, details: nil))
        }
      }
  }
}
