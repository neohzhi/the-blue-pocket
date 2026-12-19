import Flutter
import UIKit

/// Hands Dart a timetable file that another app opened with Blue Pocket ("Open in"), as bytes.
/// Dart checks the file and asks the person before anything changes. Mirrors the Android
/// SharedTimetableChannel.
final class SharedTimetablePlugin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate {

  private static let channelName = "com.thebluepocket.app/shared_timetable"

  /// One byte over Dart's `kShareMaxBytes` (256 KB), so Dart can tell "too big" from "fits".
  private static let maxBytes = 256 * 1024 + 1

  private let channel: FlutterMethodChannel

  /// Dart asks for the file the app was opened with once it is ready to receive more.
  private var dartReady = false
  private var pending: Data?

  private init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName, binaryMessenger: registrar.messenger())
    let instance = SharedTimetablePlugin(channel: channel)
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.addSceneDelegate(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "takeInitial" else {
      result(FlutterMethodNotImplemented)
      return
    }
    dartReady = true
    result(pending.map { FlutterStandardTypedData(bytes: $0) })
    pending = nil
  }

  // MARK: Scene lifecycle

  /// The app was started by opening a file.
  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    guard let contexts = connectionOptions?.urlContexts else { return false }
    return open(contexts)
  }

  /// The app was already running.
  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    open(URLContexts)
  }

  // MARK: Reading

  /// Takes the first file URL and ignores any other kind, such as the widget's
  /// thebluepocket:// links.
  private func open(_ contexts: Set<UIOpenURLContext>) -> Bool {
    guard let url = contexts.map(\.url).first(where: \.isFileURL) else { return false }
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let data = Self.read(url)
      DispatchQueue.main.async { self?.deliver(data) }
    }
    return true
  }

  private func deliver(_ data: Data) {
    if dartReady {
      channel.invokeMethod("opened", arguments: FlutterStandardTypedData(bytes: data))
    } else {
      pending = data
    }
  }

  /// A file that cannot be read arrives empty, and Dart reports it.
  private static func read(_ url: URL) -> Data {
    let scoped = url.startAccessingSecurityScopedResource()
    defer {
      if scoped { url.stopAccessingSecurityScopedResource() }
      discardCopy(url)
    }
    guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return Data() }
    return Data(data.prefix(maxBytes))
  }

  /// iOS copies an opened file into the app's Inbox. Remove that copy, never the person's own
  /// file.
  private static func discardCopy(_ url: URL) {
    let home = URL(fileURLWithPath: NSHomeDirectory()).resolvingSymlinksInPath().path
    let resolved = url.resolvingSymlinksInPath()
    let inInbox = resolved.pathComponents.contains { $0 == "Inbox" || $0.hasSuffix("-Inbox") }
    if inInbox && resolved.path.hasPrefix(home) {
      try? FileManager.default.removeItem(at: resolved)
    }
  }
}
