import Flutter
import Foundation

/// Connects the Dart channels to `ReplixaBridge`. Flutter calls it on the main thread.
public class ReplixaFlutterPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private let bridge: ReplixaBridge
  private var sink: FlutterEventSink?

  private init(bridge: ReplixaBridge) {
    self.bridge = bridge
    super.init()
  }

  public static func register(with registrar: any FlutterPluginRegistrar) {
    MainActor.assumeIsolated {
      let bridge = ReplixaBridge()
      let instance = ReplixaFlutterPlugin(bridge: bridge)
      bridge.onEvent = { [weak instance] event in instance?.sink?(event) }
      let methods = FlutterMethodChannel(
        name: "replixa_flutter", binaryMessenger: registrar.messenger())
      registrar.addMethodCallDelegate(instance, channel: methods)
      FlutterEventChannel(
        name: "replixa_flutter/events", binaryMessenger: registrar.messenger()
      ).setStreamHandler(instance)
    }
  }

  public func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    sink = events
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    MainActor.assumeIsolated {
      dispatch(call, result: result)
    }
  }

  @MainActor
  private func dispatch(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let resolve: ResolveBlock = { result($0) }
    let reject: RejectBlock = { code, message, details in
      result(FlutterError(code: code, message: message, details: details))
    }
    switch call.method {
    case "configure":
      bridge.configure(
        args["websiteId"] as? String ?? "",
        options: args["options"] as? [String: Any] ?? [:],
        resolve: resolve, reject: reject)
    case "openChat":
      bridge.openChat(
        args["presentation"] as? String ?? "fullScreen",
        rtl: args["rtl"] as? Bool ?? false,
        resolve: resolve, reject: reject)
    case "closeChat":
      bridge.closeChat(resolve)
    case "identify":
      bridge.identify(args, resolve: resolve, reject: reject)
    case "setCustomData":
      bridge.setCustomData(args, resolve: resolve, reject: reject)
    case "reset":
      bridge.reset(resolve, reject: reject)
    case "getUnreadCount":
      bridge.getUnreadCount(resolve)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
