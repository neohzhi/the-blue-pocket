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
  private var readSequence: UInt64 = 0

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
  /// thebluepocket:// links. Discards Inbox copies of any extra file URLs.
  private func open(_ contexts: Set<UIOpenURLContext>) -> Bool {
    let fileURLs = contexts.map(\.url).filter(\.isFileURL)
    guard let url = fileURLs.first else { return false }
    let extras = Array(fileURLs.dropFirst())
    readSequence &+= 1
    let seq = readSequence
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      for extra in extras {
        Self.discardCopy(extra)
      }
      let data = Self.read(url)
      DispatchQueue.main.async {
        guard let self, self.readSequence == seq else { return }
        self.deliver(data)
      }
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

  /// Streams at most `maxBytes` via `InputStream` (avoids full-file RAM loads and mmap SIGBUS).
  /// A file that cannot be read arrives empty, and Dart reports it.
  private static func read(_ url: URL) -> Data {
    let scoped = url.startAccessingSecurityScopedResource()
    defer {
      if scoped { url.stopAccessingSecurityScopedResource() }
      discardCopy(url)
    }
    guard let stream = InputStream(url: url) else { return Data() }
    stream.open()
    defer { stream.close() }

    var result = Data()
    result.reserveCapacity(min(8 * 1024, maxBytes))
    var buffer = [UInt8](repeating: 0, count: 8 * 1024)
    while result.count < maxBytes {
      let remaining = maxBytes - result.count
      let toRead = min(buffer.count, remaining)
      let count = stream.read(&buffer, maxLength: toRead)
      if count < 0 { return Data() }
      if count == 0 { break }
      result.append(buffer, count: count)
    }
    return result
  }

  /// iOS copies an opened file into the app's Inbox. Remove that copy, never the person's own
  /// file.
  private static func discardCopy(_ url: URL) {
    let rawHome = URL(fileURLWithPath: NSHomeDirectory()).resolvingSymlinksInPath().path
    let home = rawHome.hasSuffix("/") ? rawHome : rawHome + "/"
    let resolved = url.resolvingSymlinksInPath().path

    let documentsInbox = home + "Documents/Inbox/"
    if resolved.hasPrefix(documentsInbox) {
      try? FileManager.default.removeItem(atPath: resolved)
      return
    }

    let rawTmp = URL(fileURLWithPath: NSTemporaryDirectory()).resolvingSymlinksInPath().path
    let tmp = rawTmp.hasSuffix("/") ? rawTmp : rawTmp + "/"
    if resolved.hasPrefix(tmp) {
      let relative = String(resolved.dropFirst(tmp.count))
      if let slash = relative.firstIndex(of: "/"),
         relative[..<slash].hasSuffix("-Inbox") {
        try? FileManager.default.removeItem(atPath: resolved)
      }
    }
  }
}
