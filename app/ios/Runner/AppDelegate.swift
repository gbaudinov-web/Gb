import Flutter
import UIKit
import WatchConnectivity

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WatchBridge.shared.activate()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WatchBridge") {
      WatchBridge.shared.attach(messenger: registrar.messenger())
    }
  }
}

/// Мост между Flutter (канал "slovar500/watch") и часами (WatchConnectivity).
///
/// Состояние — JSON со всеми отметками «выучено» (см. lib/progress.dart).
/// Оно уходит на часы через applicationContext: доставляется, даже если
/// часы сейчас не рядом, и всегда приходит самое свежее.
@MainActor
final class WatchBridge: NSObject, WCSessionDelegate {
  static let shared = WatchBridge()
  nonisolated private static let stateKey = "state"

  private var channel: FlutterMethodChannel?
  /// Пришло с часов, пока Flutter ещё не запустился.
  private var pendingFromWatch: String?

  func activate() {
    guard WCSession.isSupported() else { return }
    WCSession.default.delegate = self
    WCSession.default.activate()
  }

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "slovar500/watch", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "push":
        self?.send(call.arguments as? String)
        result(nil)
      case "pull":
        result(self?.takePending())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
  }

  private func takePending() -> String? {
    var state = pendingFromWatch
    pendingFromWatch = nil
    if state == nil, WCSession.isSupported() {
      state = WCSession.default.receivedApplicationContext[Self.stateKey] as? String
    }
    return state
  }

  private func send(_ json: String?) {
    guard let json, WCSession.isSupported() else { return }
    let session = WCSession.default
    guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled
    else { return }
    try? session.updateApplicationContext([Self.stateKey: json])
  }

  // MARK: WCSessionDelegate

  nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
    guard let json = context[Self.stateKey] as? String else { return }
    Task { @MainActor in
      if let channel = self.channel {
        channel.invokeMethod("fromWatch", arguments: json)
      } else {
        self.pendingFromWatch = json
      }
    }
  }

  nonisolated func session(
    _ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?
  ) {}

  nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

  nonisolated func sessionDidDeactivate(_ session: WCSession) {
    // Пользователь сменил часы — подключаемся к новым.
    session.activate()
  }
}
