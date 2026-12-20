import AVFoundation
import CFNetwork
import CryptoKit
import Darwin
import Flutter
import Photos
import UIKit
import UniformTypeIdentifiers

/// Application-owned integrations. File providers are read through coordinated,
/// security-scoped URLs; Dart receives private snapshots or opaque comic IDs.
final class IosPlatformBridge: NSObject, UIDocumentPickerDelegate, UIDocumentInteractionControllerDelegate {
  private static let backupNameLock = NSLock()
  private static var lastBackupStamp: UInt64 = 0
  private static let updateCleanupLock = NSLock()
  private static var updateCleanupStarted = false
  private let channel: FlutterMethodChannel
  private let cacheChannel: FlutterMethodChannel
  private let backupDocumentsChannel: FlutterMethodChannel
  private let updateChannel: FlutterMethodChannel
  // A presented exporter pins its input file until the complete UIKit handoff ends.
  private var updateActivityController: UIActivityViewController?
  private(set) var updateDocumentInteractionController: UIDocumentInteractionController?
  private var updateDocumentInteractionSending = false
  private var updateHandoffPath: String?
  // Stage ownership and file leases are accessed only on worker.
  private var updateStages: [String: [String: Any]] = [:]
  private let backupDocuments = IosBackupDocuments()
  private let comicDocuments = IosComicDocuments()
  private let files = FileManager.default
  private let worker = DispatchQueue(label: "triomi.ios.files", qos: .userInitiated)
  private let web = IosWebSession()
  private let artifactOwner = UUID().uuidString
  private var picker: UIDocumentPickerViewController?
  private var pending: FlutterResult?
  private var pickerKind = ""
  private var copying = false
  private let cancellationLock = NSLock()
  private var cancelled = false
  private var readerAwake = false
  private var videoOwner: String?
  private var downloadOwners = Set<String>()
  private var originalBrightness: CGFloat?

  init(messenger: FlutterBinaryMessenger, channelName: String = "triomi/platform") {
    channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    cacheChannel = FlutterMethodChannel(name: channelName == "triomi/platform" ? "triomi/cache-management" : channelName + "/cache-management", binaryMessenger: messenger)
    backupDocumentsChannel = FlutterMethodChannel(name: channelName == "triomi/platform" ? "triomi/backupDocuments" : channelName + "/backupDocuments", binaryMessenger: messenger)
    updateChannel = FlutterMethodChannel(name: channelName == "triomi/platform" ? "triomi/app-update" : channelName + "/app-update", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    cacheChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      if call.method == "clearBrowserHttpCache" { self.web.clearHttpCache { result(true) } }
      else { result(FlutterMethodNotImplemented) }
    }
    backupDocumentsChannel.setMethodCallHandler { [weak self] call, result in
      self?.handleBackupDocuments(call, result: result)
    }
    updateChannel.setMethodCallHandler { [weak self] call, result in
      self?.handleAppUpdate(call, result: result)
    }
    worker.async {
      Self.updateCleanupLock.lock()
      let shouldClean = !Self.updateCleanupStarted
      Self.updateCleanupStarted = true
      Self.updateCleanupLock.unlock()
      guard shouldClean else { return }
      // Only updater-owned process-abandoned stages are eligible for cleanup.
      if let root = try? self.updateRoot(), let entries = try? self.files.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) {
        for entry in entries where entry.lastPathComponent.hasPrefix("stage-") {
          try? self.files.removeItem(at: entry)
        }
      }
    }
  }

  deinit {
    // File work can hold the last bridge reference. Flutter requires handler
    // changes on the platform thread even when the bridge is released elsewhere.
    let unregister = { [channel, cacheChannel, backupDocumentsChannel, updateChannel] in
      channel.setMethodCallHandler(nil)
      cacheChannel.setMethodCallHandler(nil)
      backupDocumentsChannel.setMethodCallHandler(nil)
      updateChannel.setMethodCallHandler(nil)
    }
    if Thread.isMainThread { unregister() }
    else { DispatchQueue.main.async(execute: unregister) }
    IosBackupArtifactRegistry.releaseOwner(artifactOwner)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "resolveSystemProxy":
      guard let value = args["url"] as? String, let url = IosWebSession.webURL(value) else {
        result(FlutterError(code: "invalid_url", message: "A public HTTP(S) URL without credentials is required", details: nil)); return
      }
      IosSystemProxyRequest.resolve(url: url, result: result)
    case "pickBackupFile", "pickFontFile", "pickImage", "pickDirectory", "pickLocalComic", "pickDanmakuXml", "pickLocalNovels":
      presentPicker(call.method, directory: args["directory"] as? Bool == true, result: result)
    case "pickLocalVideoDirectory":
      presentPicker(call.method, directory: true, result: result)
    case "localComicStat", "localComicChildren", "localComicOpen", "localComicClose", "localComicRelease":
      worker.async {
        do {
          let value = try self.comicDocuments.handle(call.method, args)
          DispatchQueue.main.async { result(value) }
        } catch {
          // Provider errors can contain an external path or account name.
          let message = (error as NSError).domain == "Triomi" ? error.localizedDescription : "无法读取本地漫画，请重新选择文件或目录"
          DispatchQueue.main.async { result(FlutterError(code: "local_comic_unavailable", message: message, details: nil)) }
        }
      }
    case "localVideoChildren", "localVideoRelease":
      worker.async {
        do {
          let value = try IosLocalVideoDocuments.shared.handle(call.method, args)
          DispatchQueue.main.async { result(value) }
        } catch {
          // Provider errors can contain an external path or account name.
          let message = (error as NSError).domain == "Triomi" ? error.localizedDescription : "无法读取本地视频，请重新选择目录"
          DispatchQueue.main.async { result(FlutterError(code: "local_video_unavailable", message: message, details: nil)) }
        }
      }
    case "deleteLocalNovelPickerCopies":
      let paths = args["paths"] as? [String] ?? []
      worker.async {
        self.deleteLocalNovelCopies(paths)
        DispatchQueue.main.async { result(true) }
      }
    case "cancelLocalComicPick", "cancelLocalNovelPick":
      let kind = call.method == "cancelLocalComicPick" ? "pickLocalComic" : "pickLocalNovels"
      if pickerKind == kind {
        cancellationLock.lock(); cancelled = true; cancellationLock.unlock()
        if !copying { picker?.dismiss(animated: true); finishPicker(nil) }
      }
      result(nil)
    case "writeToTree":
      worker.async {
        do { let value = try IosExportDirectory.write(args); DispatchQueue.main.async { result(value.absoluteString) } }
        catch { DispatchQueue.main.async { result(Self.failure("write_failed", error)) } }
      }
    case "availableDiskBytes":
      guard let path = args["path"] as? String else { result(FlutterError(code: "invalid_args", message: "path is required", details: nil)); return }
      worker.async {
        do {
          let attributes = try self.files.attributesOfFileSystem(forPath: URL(fileURLWithPath: path).resolvingSymlinksInPath().path)
          DispatchQueue.main.async { result((attributes[.systemFreeSize] as? NSNumber)?.int64Value) }
        } catch { DispatchQueue.main.async { result(Self.failure("disk_unavailable", error)) } }
      }
    case "keepScreenOn":
      readerAwake = call.arguments as? Bool == true; updateIdleTimer(); result(true)
    case "downloadWake":
      guard let owner = args["owner"] as? String, !owner.isEmpty, let active = args["active"] as? Bool else { result(FlutterError(code: "invalid_args", message: "owner and active are required", details: nil)); return }
      if active { downloadOwners.insert(owner) } else { downloadOwners.remove(owner) }
      updateIdleTimer(); result(true)
    case "configureStorage":
      do { result(try IosBackupArtifactGuard.configureStorage()) }
      catch { result(Self.failure("storage_configuration_failed", error)) }
    case "videoPolicy": configureVideo(args, result: result)
    case "getVideoBrightness": result(Double(UIScreen.main.brightness))
    case "enterVideoPip": result(false)
    case "saveImageToGallery": saveImage(args, result: result)
    case "launchExternalUrl":
      guard let value = args["url"] as? String, let url = IosWebSession.webURL(value), UIApplication.shared.applicationState == .active else { result(FlutterError(code: "invalid_url", message: "Return to the app and use a public HTTP(S) URL", details: nil)); return }
      UIApplication.shared.open(url, options: [:]) { result($0) }
    case "ruleOpenSession", "ruleCookieHeader", "ruleStoreCookies", "videoCookieHeader", "resolveVideo", "resolveDownloadVideo", "cancelVideoResolve", "cancelDownloadVideoResolve":
      web.handle(call, presenter: Self.presenter(), result: result)
    case "scheduleBackgroundCheck", "backgroundCheckScheduled", "scheduleLocalBackups", "scheduleMangaUpdates", "canNotifyMangaUpdates", "mangaUpdateConstraints", "beginMangaUpdate", "beginDownloadQueue", "requestNotificationPermission": result(false)
    case "endMangaUpdate", "endDownloadQueue", "cancelMangaUpdate": result(nil)
    default: result(FlutterMethodNotImplemented)
    }
  }
  private func updateRoot() throws -> URL {
    let root = try cacheRoot().appendingPathComponent("app-update-ios", isDirectory: true)
    try files.createDirectory(at: root, withIntermediateDirectories: true)
    let values = try root.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
    guard values.isDirectory == true, values.isSymbolicLink != true,
          root.standardizedFileURL.path == root.resolvingSymlinksInPath().path else {
      throw Self.error("Invalid updater-owned directory")
    }
    return root
  }

  private func updateFile(_ path: String) throws -> URL {
    guard updateStages[path] != nil else { throw Self.error("Unknown update stage") }
    let url = URL(fileURLWithPath: path).standardizedFileURL
    let root = try updateRoot()
    guard url.lastPathComponent == "Triomi-iOS-Unsigned.ipa",
          url.deletingLastPathComponent().deletingLastPathComponent() == root,
          url.path == url.resolvingSymlinksInPath().path else {
      throw Self.error("Invalid update stage path")
    }
    return url
  }

  private func updateHash(_ url: URL) throws -> String {
    let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
    guard values.isRegularFile == true, values.isSymbolicLink != true,
          let size = values.fileSize, size > 0, size <= 512 * 1024 * 1024 else {
      throw Self.error("Invalid update file size or type")
    }
    let input = try FileHandle(forReadingFrom: url)
    defer { try? input.close() }
    var hash = SHA256()
    while true {
      if url.pathExtension == "ipa", files.fileExists(atPath: url.deletingLastPathComponent().appendingPathComponent("cancel").path) {
        throw Self.error("Update cancelled")
      }
      let data = try input.read(upToCount: 256 * 1024) ?? Data()
      if data.isEmpty { break }
      hash.update(data: data)
    }
    return hash.finalize().map { String(format: "%02x", $0) }.joined()
  }

  private func iosUpdateIdentity(_ plist: [String: Any], hash: String) throws -> [String: Any] {
    guard let package = plist["CFBundleIdentifier"] as? String,
          package == Bundle.main.bundleIdentifier,
          let version = plist["CFBundleShortVersionString"] as? String,
          version.range(of: #"^\d+\.\d+\.\d+$"#, options: .regularExpression) != nil,
          version.split(separator: ".").allSatisfy({ part in
            guard let number = Int(part) else { return false }
            return number >= 0 && number <= 65535
          }),
          let buildText = plist["CFBundleVersion"] as? String,
          let build = Int(buildText), String(build) == buildText, build > 0, build <= 65535 else {
      throw Self.error("IPA bundle identifier, version or build is invalid")
    }
    let rawRevision = plist["TriomiIosRevision"]
    let revision: Int
    if rawRevision == nil { revision = 0 }
    else if let number = rawRevision as? NSNumber,
            CFGetTypeID(number) != CFBooleanGetTypeID(),
            number.doubleValue == Double(number.intValue) { revision = number.intValue }
    else { throw Self.error("IPA revision must be an integer") }
    guard revision >= 0, revision <= 65535 else { throw Self.error("IPA revision is out of range") }
    return ["platform": "ios", "packageName": package, "version": version,
            "versionCode": build, "iosRevision": revision, "sha256": hash]
  }

  func handleAppUpdate(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    worker.async {
      do {
        let value: Any?
        switch call.method {
        case "current":
          guard let executable = Bundle.main.executableURL, let plist = Bundle.main.infoDictionary else {
            throw Self.error("Installed bundle identity is unavailable")
          }
          value = try self.iosUpdateIdentity(plist, hash: self.updateHash(executable))
        case "beginIosStage":
          let root = try self.updateRoot().appendingPathComponent("stage-" + UUID().uuidString, isDirectory: true)
          try self.files.createDirectory(at: root, withIntermediateDirectories: false)
          let path = root.appendingPathComponent("Triomi-iOS-Unsigned.ipa").path
          self.updateStages[path] = [:]
          value = path
        case "inspectIos":
          guard let path = args["path"] as? String, let hash = args["sha256"] as? String,
                let data = args["plist"] as? FlutterStandardTypedData, data.data.count <= 1024 * 1024,
                let manifest = args["manifest"] as? [String: Any] else { throw Self.error("IPA inspection arguments are invalid") }
          let url = try self.updateFile(path)
          guard try self.updateHash(url) == hash,
                let plist = try PropertyListSerialization.propertyList(from: data.data, options: [], format: nil) as? [String: Any],
                plist["CFBundleExecutable"] as? String == "Runner",
                plist["CFBundlePackageType"] as? String == "APPL" else {
            throw Self.error("IPA integrity or application plist is invalid")
          }
          let identity = try self.iosUpdateIdentity(plist, hash: hash)
          for key in ["platform", "packageName", "version", "versionCode", "iosRevision", "sha256"] {
            guard let expected = manifest[key] as? NSObject, let actual = identity[key] as? NSObject,
                  expected == actual else { throw Self.error("IPA identity differs from the verified release manifest") }
          }
          self.updateStages[path] = identity
          value = identity
        case "discardIos":
          guard let path = args["path"] as? String else { throw Self.error("A stage path is required") }
          let url = try self.updateFile(path)
          if self.updateHandoffPath == path { value = false }
          else {
            try self.files.removeItem(at: url.deletingLastPathComponent())
            self.updateStages.removeValue(forKey: path)
            value = true
          }
        case "handoffIos":
          guard args["consent"] as? Bool == true,
                let path = args["path"] as? String, let hash = args["sha256"] as? String,
                self.updateHandoffPath == nil,
                let identity = self.updateStages[path], identity["sha256"] as? String == hash,
                let installedPlist = Bundle.main.infoDictionary else { throw Self.error("Confirm a verified IPA before opening it") }
          let url = try self.updateFile(path)
          guard try self.updateHash(url) == hash else { throw Self.error("IPA changed after verification") }
          let installed = try self.iosUpdateIdentity(installedPlist, hash: hash)
          let offeredVersion = (identity["version"] as! String).split(separator: ".").map { Int($0)! }
          let currentVersion = (installed["version"] as! String).split(separator: ".").map { Int($0)! }
          let offeredBuild = identity["versionCode"] as! Int, currentBuild = installed["versionCode"] as! Int
          let sameVersion = offeredVersion == currentVersion
          guard offeredBuild >= currentBuild,
                !offeredVersion.lexicographicallyPrecedes(currentVersion),
                offeredBuild > currentBuild || (sameVersion &&
                  (identity["iosRevision"] as! Int) > (installed["iosRevision"] as! Int)) else {
            throw Self.error("Installed iOS version, build or revision is already current or newer")
          }
          let mode = args["mode"] as? String ?? "openIn"
          guard mode == "openIn" || mode == "share" else { throw Self.error("Unsupported IPA handoff mode") }
          self.updateHandoffPath = path
          DispatchQueue.main.async {
            guard let presenter = Self.presenter(), UIApplication.shared.applicationState == .active else {
              self.worker.async { self.updateHandoffPath = nil }
              result(FlutterError(code: "activity_inactive", message: "Return to Triomi before opening the verified IPA", details: nil)); return
            }
            if mode == "share" {
              let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
              self.updateActivityController = sheet
              sheet.popoverPresentationController?.sourceView = presenter.view
              sheet.popoverPresentationController?.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1)
              sheet.completionWithItemsHandler = { [weak self, weak sheet] _, _, _, _ in
                let finish = { [weak self, weak sheet] in
                  guard let self, let sheet, self.updateActivityController === sheet else { return }
                  self.updateActivityController = nil
                  self.worker.async {
                    if self.updateHandoffPath == path { self.updateHandoffPath = nil }
                  }
                }
                if Thread.isMainThread { finish() }
                else { DispatchQueue.main.async(execute: finish) }
              }
              presenter.present(sheet, animated: true) { result(true) }
            } else {
              let controller = UIDocumentInteractionController(url: url)
              controller.uti = "com.apple.itunes.ipa"
              controller.delegate = self
              self.updateDocumentInteractionController = controller
              self.updateDocumentInteractionSending = false
              guard controller.presentOpenInMenu(from: presenter.view.bounds, in: presenter.view, animated: true) else {
                self.updateDocumentInteractionController = nil
                self.worker.async { self.updateHandoffPath = nil }
                result(FlutterError(code: "open_in_unavailable", message: "没有可用于打开 IPA 的其他 App", details: nil)); return
              }
              result(true)
            }
          }
          return
        default:
          DispatchQueue.main.async { result(FlutterMethodNotImplemented) }; return
        }
        DispatchQueue.main.async { result(value) }
      } catch { DispatchQueue.main.async { result(Self.failure("ios_update_failed", error)) } }
    }
  }

  func documentInteractionController(_ controller: UIDocumentInteractionController,
                                     willBeginSendingToApplication application: String?) {
    guard controller === updateDocumentInteractionController else { return }
    updateDocumentInteractionSending = true
  }

  func documentInteractionControllerDidDismissOpenInMenu(_ controller: UIDocumentInteractionController) {
    // Defer cancellation cleanup until UIKit has delivered the app-selection
    // callbacks from this menu event. Dismissing the menu is not export completion.
    DispatchQueue.main.async {
      guard controller === self.updateDocumentInteractionController,
            !self.updateDocumentInteractionSending else { return }
      self.finishUpdateDocumentInteraction(controller)
    }
  }

  func documentInteractionController(_ controller: UIDocumentInteractionController,
                                     didEndSendingToApplication application: String?) {
    finishUpdateDocumentInteraction(controller)
  }

  private func finishUpdateDocumentInteraction(_ controller: UIDocumentInteractionController) {
    guard controller === updateDocumentInteractionController else { return }
    let path = controller.url?.path
    updateDocumentInteractionController = nil
    updateDocumentInteractionSending = false
    worker.async {
      if self.updateHandoffPath == path { self.updateHandoffPath = nil }
    }
  }

  func handleBackupDocuments(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    if call.method == "pickDirectory" || call.method == "pickBackup" {
      presentPicker(call.method == "pickDirectory" ? "backupDirectory" : "backupDocument", directory: false, result: result)
      return
    }
    let args = call.arguments as? [String: Any] ?? [:]
    worker.async {
      do {
        let value: Any?
        switch call.method {
        case "list":
          guard let token = args["treeUri"] as? String else { throw Self.error("A directory grant is required") }
          value = try self.backupDocuments.list(token)
        case "stage":
          guard let token = args["uri"] as? String else { throw Self.error("An original document token is required") }
          value = try self.stageBackupDocument(token)
        case "delete":
          guard let token = args["uri"] as? String, let hash = args["sha256"] as? String else { throw Self.error("An original document token and SHA-256 are required") }
          value = try self.backupDocuments.delete(token, expectedHash: hash)
        case "releaseStage":
          guard let path = args["path"] as? String else { throw Self.error("A staged path is required") }
          try self.backupDocuments.releaseStage(path); value = nil
        default:
          DispatchQueue.main.async { result(FlutterMethodNotImplemented) }; return
        }
        DispatchQueue.main.async { result(value) }
      } catch { DispatchQueue.main.async { result(Self.failure("backup_document_failed", error)) } }
    }
  }

  private func stageBackupDocument(_ token: String) throws -> String {
    try backupDocuments.stage(token, cache: cacheRoot()) { source, target in
      var total: Int64 = 0
      try self.copyFile(source, to: target, limit: IosBackupDocuments.maxBackupBytes, total: &total,
                        totalLimit: Int64.max, reserve: 64 * 1024 * 1024)
    }
  }



  static func presenter() -> UIViewController? {
    let scene = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
    var controller = scene?.windows.first { $0.isKeyWindow }?.rootViewController
    while let presented = controller?.presentedViewController { controller = presented }
    return controller
  }

  private func presentPicker(_ kind: String, directory: Bool, result: @escaping FlutterResult) {
    guard pending == nil, !copying else {
      result(FlutterError(code: "busy", message: "A document selection is already active", details: nil)); return
    }
    guard let presenter = Self.presenter(), UIApplication.shared.applicationState == .active else {
      result(FlutterError(code: "activity_inactive", message: "Return to the app before selecting documents", details: nil)); return
    }
    let types: [UTType]
    switch kind {
    case "pickDirectory", "backupDirectory", "pickLocalVideoDirectory": types = [.folder]
    case "pickLocalComic": types = directory ? [.folder] : [.data, .image, .zip]
    case "pickLocalNovels": types = [.plainText, .epub]
    case "pickImage": types = [.image]
    case "pickDanmakuXml": types = [.xml]
    default: types = [.data]
    }
    let view = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: false)
    view.delegate = self
    view.allowsMultipleSelection = (kind == "pickLocalComic" || kind == "pickLocalNovels") && !directory
    pending = result; pickerKind = kind; picker = view
    cancellationLock.lock(); cancelled = false; cancellationLock.unlock()
    presenter.present(view, animated: true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    if picker === controller, !copying { finishPicker(nil) }
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard picker === controller, !copying else { return }
    guard !urls.isEmpty else { finishPicker(nil); return }
    let kind = pickerKind
    copying = true
    worker.async {
      var cleanup: URL?
      var artifactLease: String?
      defer {
        if let lease = artifactLease { IosBackupArtifactRegistry.release(token: lease, owner: self.artifactOwner) }
      }
      do {
        if kind == "pickBackupFile" {
          guard let token = IosBackupArtifactRegistry.acquire(owner: self.artifactOwner, cleanup: false) else {
            throw Self.error("Backup storage is busy")
          }
          artifactLease = token
        }
        let value: Any
        if kind == "pickDirectory" {
          value = try IosExportDirectory.remember(urls[0])
        } else if kind == "backupDirectory" {
          guard !IosBackupDocuments.isPrivate(urls[0]) else { throw Self.error("Select a folder outside application-private storage") }
          let token = try IosExportDirectory.remember(urls[0])
          value = ["uri": token, "label": urls[0].lastPathComponent]
        } else if kind == "backupDocument" {
          let token = try self.backupDocuments.remember(urls[0])
          do { value = ["uri": token, "path": try self.stageBackupDocument(token)] }
          catch { self.backupDocuments.forget(token); throw error }
        } else if kind == "pickLocalVideoDirectory" {
          value = try IosLocalVideoDocuments.shared.remember(urls[0])
        } else if kind == "pickLocalComic" {
          value = ["paths": try self.comicDocuments.remember(urls)]
        } else if kind == "pickLocalNovels" {
          value = try self.snapshotNovels(urls)
        } else if kind == "pickImage" {
          var image: [String: Any] = [:]
          try Self.readCoordinated(urls[0]) { url in
            let metadata = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
            guard metadata.isRegularFile == true, (metadata.fileSize ?? 0) <= 64 * 1024 * 1024 else {
              throw Self.error("Select an image no larger than 64 MiB")
            }
            let bytes = try Data(contentsOf: url)
            guard !bytes.isEmpty, UIImage(data: bytes) != nil else { throw Self.error("The selected document is not a supported image") }
            let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
            image = ["bytes": FlutterStandardTypedData(bytes: bytes), "name": url.lastPathComponent, "mime": mime]
          }
          value = image
        } else if kind == "pickDanmakuXml" {
          var bytes = Data()
          try Self.readCoordinated(urls[0]) { url in bytes = try Self.readDanmakuXml(url) }
          value = FlutterStandardTypedData(bytes: bytes)
        } else {
          let ext = urls[0].pathExtension.lowercased()
          guard kind == "pickBackupFile" ? ext == "zip" : ["ttf", "otf"].contains(ext) else {
            throw Self.error(kind == "pickBackupFile" ? "Select a ZIP backup" : "Select a TTF or OTF font")
          }
          let cache = try self.cacheRoot()
          let target: URL
          if kind == "pickBackupFile" {
            var candidate: URL
            repeat {
              candidate = cache.appendingPathComponent("backup-import-\(Self.nextBackupStamp()).zip")
            } while self.files.fileExists(atPath: candidate.path)
            target = candidate
            cleanup = target
          } else {
            // Keep the original name for overwrite and saved-family identity.
            let staging = cache.appendingPathComponent("picked-font-\(UUID().uuidString)", isDirectory: true)
            try self.files.createDirectory(at: staging, withIntermediateDirectories: false)
            cleanup = staging
            target = staging.appendingPathComponent(urls[0].lastPathComponent)
          }
          var total: Int64 = 0
          try Self.readCoordinated(urls[0]) { url in
            try self.copyFile(url, to: target, limit: kind == "pickFontFile" ? 64 * 1024 * 1024 : IosBackupDocuments.maxBackupBytes,
                              total: &total, totalLimit: Int64.max, reserve: 64 * 1024 * 1024)
          }
          value = target.resolvingSymlinksInPath().path
          // The review dialog outlives this native request. Match Android's
          // process-lifetime pin; cold-start cleanup may remove abandoned ZIPs.
          if kind == "pickBackupFile" { artifactLease = nil }
        }
        DispatchQueue.main.async { self.copying = false; self.finishPicker(value) }
      } catch {
        if let cleanup = cleanup { try? self.files.removeItem(at: cleanup) }
        let wasCancelled = self.isCancelled
        // Native bookmark errors can embed provider paths; video tokens are
        // opaque, so report only a fixed message to Dart.
        let reported = kind == "pickLocalVideoDirectory" && (error as NSError).domain != "Triomi"
          ? Self.error("无法读取所选视频目录") : error
        DispatchQueue.main.async {
          self.copying = false
          self.finishPicker(wasCancelled ? nil : Self.failure("read_failed", reported))
        }
      }
    }
  }

  private func finishPicker(_ value: Any?) {
    let callback = pending
    pending = nil; picker = nil; pickerKind = ""
    callback?(value)
  }

  private var isCancelled: Bool {
    cancellationLock.lock(); defer { cancellationLock.unlock() }; return cancelled
  }

  private func checkCancellation() throws {
    if isCancelled { throw Self.error("Selection cancelled") }
  }

  private func cacheRoot() throws -> URL {
    let root = try files.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
    return root.resolvingSymlinksInPath()
  }

  fileprivate static func nextBackupStamp() -> UInt64 {
    backupNameLock.lock(); defer { backupNameLock.unlock() }
    let now = UInt64(Date().timeIntervalSince1970 * 1_000_000)
    lastBackupStamp = max(now, lastBackupStamp + 1)
    return lastBackupStamp
  }

  private func stagingDirectory(_ folder: String) throws -> URL {
    let parent = try cacheRoot().appendingPathComponent(folder, isDirectory: true)
    try files.createDirectory(at: parent, withIntermediateDirectories: true)
    let metadata = try parent.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
    guard metadata.isDirectory == true, metadata.isSymbolicLink != true,
          parent.standardizedFileURL.path == parent.resolvingSymlinksInPath().path else {
      throw Self.error("The private input directory is invalid")
    }
    let root = parent.appendingPathComponent("selection-\(UUID().uuidString)", isDirectory: true)
    try files.createDirectory(at: root, withIntermediateDirectories: false)
    return root.resolvingSymlinksInPath()
  }

  /// Snapshot each chosen TXT/EPUB into its own bounded private folder.
  /// Per-file failures become entries so a mixed selection still imports the rest.
  private func snapshotNovels(_ urls: [URL]) throws -> [[String: String]] {
    guard urls.count <= 64 else { throw Self.error("一次最多选择 64 个文件") }
    var entries = [[String: String]]()
    var created = [URL]()
    var total: Int64 = 0
    do {
      for input in urls {
        try checkCancellation()
        var name = "所选文件 \(entries.count + 1)"
        var stage: URL?
        let before = total
        do {
          try Self.readCoordinated(input) { selected in
            let metadata = try selected.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            guard metadata.isSymbolicLink != true, metadata.isRegularFile == true else {
              throw Self.error("无法读取所选文件")
            }
            let candidate = selected.lastPathComponent
            guard Self.safeName(candidate) else { throw Self.error("文件名无效") }
            let format = selected.pathExtension.lowercased()
            guard format == "txt" || format == "epub" else {
              throw Self.error("仅支持 TXT 或 EPUB")
            }
            name = candidate
            let folder = try self.stagingDirectory("local-novel-input")
            stage = folder
            try self.copyFile(selected, to: folder.appendingPathComponent(candidate),
                              limit: format == "txt" ? 32 * 1024 * 1024 : 256 * 1024 * 1024,
                              total: &total, totalLimit: 512 * 1024 * 1024, reserve: 16 * 1024 * 1024)
          }
          guard let folder = stage else { throw Self.error("无法读取所选文件") }
          created.append(folder)
          entries.append(["path": folder.appendingPathComponent(name).path, "name": name])
        } catch {
          total = before
          if let stage = stage { try? self.files.removeItem(at: stage) }
          if self.isCancelled { throw error }
          let message = (error as NSError).domain == "Triomi" ? error.localizedDescription : "无法读取所选文件"
          entries.append(["name": name, "error": message])
        }
      }
      try checkCancellation()
      return entries
    } catch {
      for folder in created { try? self.files.removeItem(at: folder) }
      throw error
    }
  }

  /// Delete only snapshots this picker created: `selection-<UUID>/<safe name>`
  /// regular files directly under `local-novel-input`. Never follows links,
  /// never removes a non-empty folder.
  private func deleteLocalNovelCopies(_ paths: [String]) {
    guard let cache = try? cacheRoot() else { return }
    let container = cache.appendingPathComponent("local-novel-input", isDirectory: true)
    guard let rootValues = try? container.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
          rootValues.isDirectory == true, rootValues.isSymbolicLink != true else { return }
    let root = container.resolvingSymlinksInPath()
    for path in paths where !path.isEmpty {
      let given = URL(fileURLWithPath: path).standardizedFileURL
      let givenParent = given.deletingLastPathComponent()
      guard Self.selectionName(givenParent.lastPathComponent),
            Self.safeName(given.lastPathComponent) else { continue }
      guard let givenValues = try? givenParent.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
            givenValues.isDirectory == true, givenValues.isSymbolicLink != true else { continue }
      // Resolve only the trusted cache container (`/var` is a symlink on iOS).
      let parent = givenParent.resolvingSymlinksInPath()
      guard parent.deletingLastPathComponent().path == root.path else { continue }
      let file = parent.appendingPathComponent(given.lastPathComponent)
      guard let fileValues = try? file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
            fileValues.isRegularFile == true, fileValues.isSymbolicLink != true else { continue }
      try? files.removeItem(at: file)
      if let remaining = try? files.contentsOfDirectory(atPath: parent.path), remaining.isEmpty {
        try? files.removeItem(at: parent)
      }
    }
  }

  private static func selectionName(_ name: String) -> Bool {
    let prefix = "selection-"
    guard name.hasPrefix(prefix) else { return false }
    return UUID(uuidString: String(name.dropFirst(prefix.count))) != nil
  }

  func copyFile(_ source: URL, to target: URL, limit: Int64, total: inout Int64,
                        totalLimit: Int64, reserve: Int64) throws {
    // URL resource values may be cached across provider mutations. Validate
    // the opened descriptor's current size before creating any snapshot.
    let fd = open(source.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC)
    guard fd >= 0 else { throw Self.error("Only regular documents are accepted") }
    let input = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    defer { try? input.close() }
    var metadata = stat()
    guard fstat(fd, &metadata) == 0, (metadata.st_mode & S_IFMT) == S_IFREG,
          metadata.st_size > 0, metadata.st_size <= limit,
          total <= totalLimit - metadata.st_size else {
      throw Self.error("The selected files exceed the import size limit")
    }
    guard files.createFile(atPath: target.path, contents: nil) else { throw Self.error("Cannot create private snapshot") }
    let output = try FileHandle(forWritingTo: target)
    defer { try? output.close() }
    var copied: Int64 = 0
    while true {
      try checkCancellation()
      guard let chunk = try input.read(upToCount: 64 * 1024), !chunk.isEmpty else { break }
      copied += Int64(chunk.count); total += Int64(chunk.count)
      guard copied <= limit, total <= totalLimit else { throw Self.error("The selected files exceed the import size limit") }
      let available = try files.attributesOfFileSystem(forPath: target.deletingLastPathComponent().path)[.systemFreeSize] as? NSNumber
      guard (available?.int64Value ?? 0) > reserve + Int64(chunk.count) else { throw Self.error("Insufficient private storage") }
      try output.write(contentsOf: chunk)
    }
    guard copied > 0 else { throw Self.error("The selected document is empty") }
    try output.synchronize()
  }

  static func readDanmakuXml(_ source: URL) throws -> Data {
    let limit = 2 * 1024 * 1024
    guard source.pathExtension.lowercased() == "xml" else { throw Self.error("请选择 XML 弹幕文件") }
    let fd = open(source.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
    guard fd >= 0 else { throw Self.error("无法打开 XML 弹幕文件") }
    let input = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    defer { try? input.close() }
    var metadata = stat()
    guard fstat(fd, &metadata) == 0, (metadata.st_mode & S_IFMT) == S_IFREG,
          metadata.st_size > 0, metadata.st_size <= limit else {
      throw Self.error("请选择不超过 2 MiB 的 XML 弹幕文件")
    }
    var bytes = Data(capacity: Int(metadata.st_size))
    while let chunk = try input.read(upToCount: min(64 * 1024, limit + 1 - bytes.count)),
          !chunk.isEmpty {
      guard chunk.count <= limit - bytes.count else { throw Self.error("XML 弹幕文件超过 2 MiB") }
      bytes.append(chunk)
    }
    guard !bytes.isEmpty else { throw Self.error("XML 弹幕文件为空") }
    return bytes
  }

  static func readCoordinated(_ url: URL, body: (URL) throws -> Void) throws {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    var coordinationError: NSError?; var readError: Error?
    NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { readable in
      do { try body(readable) } catch { readError = error }
    }
    if let error = coordinationError { throw error }
    if let error = readError { throw error }
  }

  static func safeName(_ name: String) -> Bool {
    !name.isEmpty && name != "." && name != ".." && name.utf8.count <= 240 &&
      name.rangeOfCharacter(from: CharacterSet(charactersIn: "/\\:\0").union(.controlCharacters)) == nil
  }

  private func updateIdleTimer() {
    UIApplication.shared.isIdleTimerDisabled = readerAwake || videoOwner != nil || !downloadOwners.isEmpty
  }

  private func configureVideo(_ args: [String: Any], result: @escaping FlutterResult) {
    let active = args["active"] as? Bool == true
    let owner = args["owner"] as? String
    if !active && owner != videoOwner { result(true); return }
    if active {
      videoOwner = owner ?? "video"
      if originalBrightness == nil { originalBrightness = UIScreen.main.brightness }
      if let brightness = args["brightness"] as? Double, brightness >= 0 {
        UIScreen.main.brightness = CGFloat(min(1, max(0.05, brightness)))
      }
    } else {
      videoOwner = nil
      if let brightness = originalBrightness { UIScreen.main.brightness = brightness; originalBrightness = nil }
    }
    // AVPlayer owns audio-session leases. This policy only owns wake/brightness.
    updateIdleTimer(); result(true)
  }

  private func saveImage(_ args: [String: Any], result: @escaping FlutterResult) {
    guard let bytes = args["bytes"] as? FlutterStandardTypedData, UIImage(data: bytes.data) != nil else {
      result(FlutterError(code: "invalid_args", message: "Valid image bytes are required", details: nil)); return
    }
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized || status == .limited else {
        DispatchQueue.main.async { result(FlutterError(code: "photo_permission", message: "Allow Triomi to add photos in Settings", details: nil)) }; return
      }
      var identifier: String?
      PHPhotoLibrary.shared().performChanges({
        let request = PHAssetCreationRequest.forAsset()
        let options = PHAssetResourceCreationOptions()
        options.originalFilename = (args["fileName"] as? String).flatMap { Self.safeName($0) ? $0 : nil } ?? "triomi.png"
        request.addResource(with: .photo, data: bytes.data, options: options)
        identifier = request.placeholderForCreatedAsset?.localIdentifier
      }) { success, error in
        DispatchQueue.main.async {
          if success, let identifier = identifier { result("ph://" + identifier) }
          else { result(FlutterError(code: "save_failed", message: error?.localizedDescription ?? "Photo could not be saved", details: nil)) }
        }
      }
    }
  }

  static func error(_ message: String) -> NSError {
    NSError(domain: "Triomi", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
  }

  static func failure(_ code: String, _ error: Error) -> FlutterError {
    FlutterError(code: code, message: error.localizedDescription, details: nil)
  }
}

/// Worker-confined bookmark registry. Child references derive from the granted
/// folder and validated relative names; they do not create additional grants.
final class IosComicDocuments {
  private static let prefix = "ios-comic:"
  private static let keyPrefix = "triomi.comic-bookmark."
  private let defaults: UserDefaults
  private var descriptors = Set<Int32>()

  init(defaults: UserDefaults = .standard) { self.defaults = defaults }
  deinit { for fd in descriptors { Darwin.close(fd) } }

  func remember(_ urls: [URL]) throws -> [String] {
    guard urls.count <= 64 else { throw IosPlatformBridge.error("一次最多选择 64 个文件") }
    var bookmarks = [String: Data]()
    let tokens = try urls.map { url -> String in
      let scoped = url.startAccessingSecurityScopedResource()
      defer { if scoped { url.stopAccessingSecurityScopedResource() } }
      let (_, directory) = try Self.metadata(url)
      if !directory {
        guard ["cbz", "zip", "png", "jpg", "jpeg", "webp", "gif", "avif"].contains(url.pathExtension.lowercased()) else {
          throw IosPlatformBridge.error("请选择 CBZ、ZIP 或图片")
        }
      }
      // The path never crosses into Dart; selecting the same document preserves history.
      let id = SHA256.hash(data: Data(url.standardizedFileURL.path.utf8))
        .map { String(format: "%02x", $0) }.joined()
      bookmarks[id] = try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
      return Self.prefix + id
    }
    for (id, bookmark) in bookmarks { defaults.set(bookmark, forKey: Self.keyPrefix + id) }
    return tokens
  }

  private static func metadata(_ url: URL) throws -> (stat, Bool) {
    var info = stat()
    guard url.isFileURL, lstat(url.path, &info) == 0 else {
      throw IosPlatformBridge.error("无法读取所选文件或目录")
    }
    let kind = info.st_mode & S_IFMT
    guard kind == S_IFREG || kind == S_IFDIR else {
      throw IosPlatformBridge.error("请选择普通文件或目录，不支持符号链接")
    }
    return (info, kind == S_IFDIR)
  }

  private func withDocument(_ token: String, _ body: (URL) throws -> Void) throws {
    let parts = token.dropFirst(Self.prefix.count).split(separator: "/", omittingEmptySubsequences: false)
    guard token.hasPrefix(Self.prefix), token.utf8.count <= 8192,
          let id = parts.first, id.utf8.count == 64,
          id.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
          let data = defaults.data(forKey: Self.keyPrefix + String(id)) else {
      throw IosPlatformBridge.error("本地漫画授权已失效，请重新选择")
    }
    var stale = false
    let root = try URL(resolvingBookmarkData: data, options: .withoutUI, relativeTo: nil, bookmarkDataIsStale: &stale)
    let scoped = root.startAccessingSecurityScopedResource()
    defer { if scoped { root.stopAccessingSecurityScopedResource() } }
    var target = root
    for encoded in parts.dropFirst() {
      guard let bytes = Data(base64Encoded: String(encoded).replacingOccurrences(of: "_", with: "/")),
            let name = String(data: bytes, encoding: .utf8), IosPlatformBridge.safeName(name),
            try Self.metadata(target).1 else {
        throw IosPlatformBridge.error("本地漫画路径无效")
      }
      target.appendPathComponent(name)
    }
    let canonicalRoot = root.resolvingSymlinksInPath().path
    try IosPlatformBridge.readCoordinated(target) { readable in
      _ = try Self.metadata(readable)
      let canonical = readable.resolvingSymlinksInPath().path
      guard parts.count == 1 || canonical.hasPrefix(canonicalRoot + "/") else {
        throw IosPlatformBridge.error("文件不在授权的漫画目录中")
      }
      try body(readable)
    }
    if stale, let refreshed = try? root.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil) {
      defaults.set(refreshed, forKey: Self.keyPrefix + String(id))
    }
  }

  private static func row(_ url: URL, _ uri: String) throws -> [String: Any] {
    let (info, directory) = try metadata(url)
    return ["uri": uri, "name": url.lastPathComponent, "directory": directory,
            "modified": Int64(info.st_mtimespec.tv_sec) * 1000 + Int64(info.st_mtimespec.tv_nsec) / 1_000_000]
  }

  func handle(_ method: String, _ args: [String: Any]) throws -> Any? {
    if method == "localComicClose" {
      if let value = args["fd"] as? Int, let fd = Int32(exactly: value), descriptors.remove(fd) != nil {
        Darwin.close(fd)
      }
      return nil
    }
    guard let token = args["uri"] as? String else { throw IosPlatformBridge.error("缺少本地漫画授权") }
    if method == "localComicRelease" {
      let id = token.dropFirst(Self.prefix.count)
      if token.hasPrefix(Self.prefix), id.utf8.count == 64, !id.contains("/") {
        defaults.removeObject(forKey: Self.keyPrefix + String(id))
      }
      return nil
    }
    var output: Any?
    var opened: Int32?
    do {
      try withDocument(token) { url in
        switch method {
        case "localComicStat": output = try Self.row(url, token)
        case "localComicChildren":
          var listingError: Error?
          guard try Self.metadata(url).1,
                let children = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil,
                  options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants], errorHandler: { _, error in
                    listingError = error
                    return false
                  }) else {
            throw IosPlatformBridge.error("无法读取漫画目录")
          }
          var rows = [[String: Any]]()
          var scanned = 0
          for case let child as URL in children {
            scanned += 1
            guard scanned <= 20_000 else { throw IosPlatformBridge.error("漫画目录条目过多") }
            let name = child.lastPathComponent
            guard IosPlatformBridge.safeName(name) else { continue }
            let encoded = Data(name.utf8).base64EncodedString().replacingOccurrences(of: "/", with: "_")
            if let row = try? Self.row(child, token + "/" + encoded) { rows.append(row) }
          }
          if let error = listingError { throw error }
          output = rows
        case "localComicOpen":
          let fd = Darwin.open(url.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
          guard fd >= 0 else { throw IosPlatformBridge.error("无法打开本地漫画") }
          opened = fd
          var info = stat()
          guard fstat(fd, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG, info.st_size > 0 else {
            throw IosPlatformBridge.error("本地漫画不是可读取的普通文件")
          }
          output = ["fd": Int(fd), "size": Int(info.st_size), "dev": Int(info.st_dev), "ino": Int(clamping: info.st_ino)]
        default: break
        }
      }
    } catch {
      if let fd = opened { Darwin.close(fd) }
      throw error
    }
    if let fd = opened { descriptors.insert(fd) }
    return output
  }
}

/// Security-scoped registry for local video folders. Tokens are opaque
/// `ios-video:` URLs that resolve only against the granted root; the real path
/// never reaches Dart. This registry is separate from the comic grant registry,
/// and a token is only ever handed to AVPlayer as a file URL.
final class IosLocalVideoDocuments {
  static let prefix = "ios-video:"
  private static let keyPrefix = "triomi.video-bookmark."
  private static let maximumTokenBytes = 8192
  private let defaults: UserDefaults

  /// The bridge and the AVPlayer view share one process-wide grant store.
  static let shared = IosLocalVideoDocuments()

  init(defaults: UserDefaults = .standard) { self.defaults = defaults }

  static func isToken(_ value: String) -> Bool {
    value.hasPrefix(prefix) && value.utf8.count > prefix.utf8.count && value.utf8.count <= maximumTokenBytes
  }

  /// Store the folder bookmark and return the opaque root token plus its display
  /// name. Reselecting the same folder keeps the same token history.
  func remember(_ url: URL) throws -> [String: Any] {
    guard url.isFileURL, url.lastPathComponent != "/" else { throw IosPlatformBridge.error("请选择视频目录") }
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    guard try Self.metadata(url).1 else { throw IosPlatformBridge.error("请选择视频目录") }
    let id = Self.identity(url)
    let bookmark = try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
    defaults.set(bookmark, forKey: Self.keyPrefix + id)
    let name = url.lastPathComponent
    return ["uri": Self.prefix + id, "name": name.isEmpty ? "本地视频" : name]
  }

  /// Children are direct entries only. Dart owns recursive walking and the
  /// platform-specific extension filter; unresolved symlinks are omitted.
  func handle(_ method: String, _ args: [String: Any]) throws -> Any? {
    guard let token = args["uri"] as? String else { throw IosPlatformBridge.error("缺少本地视频授权") }
    let parsed = try Self.parse(token)
    if method == "localVideoRelease" {
      // Only the granted root may revoke the bookmark; child tokens are
      // read-only references and must not be able to drop the grant.
      guard parsed.names.isEmpty else { throw IosPlatformBridge.error("只能释放视频目录授权") }
      defaults.removeObject(forKey: Self.keyPrefix + parsed.id)
      return nil
    }
    guard method == "localVideoChildren" else { return nil }
    let resolved = try resolve(parsed)
    defer { resolved.close() }
    guard resolved.directory else { throw IosPlatformBridge.error("请选择视频目录") }
    return try list(resolved, token: token)
  }

  /// Resolve one video child and keep its folder scope open until AVPlayer has
  /// replaced the item (or the view is disposed). Only regular, non-symlink
  /// files inside the granted root are accepted.
  func beginPlayback(_ token: String) throws -> IosLocalVideoLease {
    let parsed = try Self.parse(token)
    let resolved = try resolve(parsed)
    do {
      guard !resolved.directory else { throw IosPlatformBridge.error("请选择本地视频文件") }
      var info = stat()
      guard lstat(resolved.target.path, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG,
            info.st_size > 0 else {
        throw IosPlatformBridge.error("视频文件为空或不可读取")
      }
      return IosLocalVideoLease(root: resolved.root, url: resolved.target,
                                scopeStarted: resolved.scopeStarted)
    } catch {
      resolved.close()
      throw error
    }
  }

  private struct Parsed {
    let id: String
    let names: [String]
  }

  private struct Resolved {
    let root: URL
    let target: URL
    let directory: Bool
    let scopeStarted: Bool

    func close() { if scopeStarted { root.stopAccessingSecurityScopedResource() } }
  }

  private static func parse(_ token: String) throws -> Parsed {
    guard isToken(token) else { throw IosPlatformBridge.error("本地视频授权无效") }
    let parts = token.dropFirst(prefix.count).split(separator: "/", omittingEmptySubsequences: false)
    guard let first = parts.first else { throw IosPlatformBridge.error("本地视频授权无效") }
    let id = String(first)
    guard id.utf8.count == 64,
          id.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }) else {
      throw IosPlatformBridge.error("本地视频授权无效")
    }
    var names = [String]()
    for part in parts.dropFirst() {
      let encoded = String(part)
      guard encoded.utf8.count <= 400,
            let bytes = Data(base64Encoded: encoded.replacingOccurrences(of: "_", with: "/")),
            !bytes.isEmpty, bytes.count <= 240,
            let name = String(data: bytes, encoding: .utf8),
            IosPlatformBridge.safeName(name) else {
        throw IosPlatformBridge.error("本地视频路径无效")
      }
      names.append(name)
    }
    return Parsed(id: id, names: names)
  }

  private func resolve(_ parsed: Parsed) throws -> Resolved {
    guard let data = defaults.data(forKey: Self.keyPrefix + parsed.id) else {
      throw IosPlatformBridge.error("本地视频授权已失效，请重新选择目录")
    }
    var stale = false
    let root = try URL(resolvingBookmarkData: data, options: .withoutUI, relativeTo: nil, bookmarkDataIsStale: &stale)
    let scoped = root.startAccessingSecurityScopedResource()
    do {
      guard try Self.metadata(root).1 else {
        throw IosPlatformBridge.error("本地视频授权已失效，请重新选择目录")
      }
      let canonicalRoot = root.resolvingSymlinksInPath().path
      var target = root
      for name in parsed.names {
        guard try Self.metadata(target).1 else { throw IosPlatformBridge.error("本地视频路径无效") }
        target.appendPathComponent(name)
      }
      let directory = try Self.metadata(target).1
      let canonical = target.resolvingSymlinksInPath().path
      guard parsed.names.isEmpty ? canonical == canonicalRoot : canonical.hasPrefix(canonicalRoot + "/") else {
        throw IosPlatformBridge.error("文件不在授权的视频目录中")
      }
      if stale, let refreshed = try? root.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil) {
        defaults.set(refreshed, forKey: Self.keyPrefix + parsed.id)
      }
      return Resolved(root: root, target: target, directory: directory, scopeStarted: scoped)
    } catch {
      if scoped { root.stopAccessingSecurityScopedResource() }
      throw error
    }
  }

  private func list(_ resolved: Resolved, token: String) throws -> [[String: Any]] {
    var rows = [[String: Any]]()
    var listingError: Error?
    try IosPlatformBridge.readCoordinated(resolved.target) { readable in
      guard try Self.metadata(readable).1,
            let children = FileManager.default.enumerator(at: readable, includingPropertiesForKeys: nil,
              options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants], errorHandler: { _, error in
                listingError = error
                return false
              }) else {
        throw IosPlatformBridge.error("无法读取视频目录")
      }
      var scanned = 0
      for case let child as URL in children {
        scanned += 1
        guard scanned <= 20_000 else { throw IosPlatformBridge.error("视频目录条目过多") }
        guard let value = try? Self.metadata(child) else { continue }
        let name = child.lastPathComponent
        guard IosPlatformBridge.safeName(name) else { continue }
        let encoded = Data(name.utf8).base64EncodedString().replacingOccurrences(of: "/", with: "_")
        // Append to the caller's token so nested folders keep every parent
        // segment; a root-only token would resolve a nested child elsewhere.
        rows.append(["uri": token + "/" + encoded, "name": name, "directory": value.1])
      }
      if let error = listingError { throw error }
    }
    return rows
  }

  private static func identity(_ url: URL) -> String {
    SHA256.hash(data: Data(url.standardizedFileURL.path.utf8))
      .map { String(format: "%02x", $0) }.joined()
  }

  private static func metadata(_ url: URL) throws -> (stat, Bool) {
    var info = stat()
    guard url.isFileURL, lstat(url.path, &info) == 0 else {
      throw IosPlatformBridge.error("无法读取所选文件或目录")
    }
    let kind = info.st_mode & S_IFMT
    guard kind == S_IFREG || kind == S_IFDIR else {
      throw IosPlatformBridge.error("请选择普通文件或目录，不支持符号链接")
    }
    return (info, kind == S_IFDIR)
  }
}

/// Holds one granted folder scope for as long as its AVPlayer item lives.
final class IosLocalVideoLease {
  let url: URL
  private let root: URL
  private let scopeStarted: Bool
  private var stopped = false

  init(root: URL, url: URL, scopeStarted: Bool) {
    self.root = root
    self.url = url
    self.scopeStarted = scopeStarted
  }

  func stop() {
    guard !stopped else { return }
    stopped = true
    if scopeStarted { root.stopAccessingSecurityScopedResource() }
  }

  deinit { stop() }
}

/// Ask CFNetwork for the per-destination OS route, including exceptions and PAC.
/// PAC executes through the OS API; target headers and credentials never enter it.
final class IosSystemProxyRequest {
  private let url: URL
  private var pending: FlutterResult?
  private var source: CFRunLoopSource?
  private var remainingProxies: [[String: Any]] = []

  private init(url: URL, result: @escaping FlutterResult) { self.url = url; pending = result }

  static func resolve(url: URL, result: @escaping FlutterResult) {
    guard let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue() else { result(["direct": true]); return }
    let proxies = CFNetworkCopyProxiesForURL(url as CFURL, settings).takeRetainedValue()
    resolve(url: url, proxies: proxies as! [[String: Any]], result: result)
  }

  static func resolve(url: URL, proxies: [[String: Any]], result: @escaping FlutterResult) {
    let request = IosSystemProxyRequest(url: url, result: result)
    request.select(proxies, allowPAC: true)
  }

  private func select(_ proxies: [[String: Any]], allowPAC: Bool) {
    guard let proxy = proxies.first, let type = proxy[kCFProxyTypeKey as String] as? String else {
      finish(FlutterError(code: "system_proxy_failed", message: "The OS returned no proxy route", details: nil)); return
    }
    if type == kCFProxyTypeNone as String || type == kCFProxyTypeHTTP as String || type == kCFProxyTypeHTTPS as String {
      do {
        let routes: [[String: Any]] = try proxies.map { entry in
          guard let kind = entry[kCFProxyTypeKey as String] as? String else { throw IosPlatformBridge.error("Invalid OS proxy route") }
          if kind == kCFProxyTypeNone as String { return ["direct": true] }
          guard kind == kCFProxyTypeHTTP as String || kind == kCFProxyTypeHTTPS as String else {
            throw IosPlatformBridge.error("Unsupported OS proxy route")
          }
          return try Self.httpRoute(entry)
        }
        finish(routes.count == 1 ? routes[0] : ["direct": false, "routes": routes])
      } catch { finish(FlutterError(code: "system_proxy_failed", message: "The OS proxy address is invalid or unsupported", details: nil)) }
      return
    }
    guard allowPAC else {
      finish(FlutterError(code: "system_proxy_failed", message: "The OS selected an unsupported proxy route", details: nil)); return
    }
    remainingProxies = Array(proxies.dropFirst())
    var context = CFStreamClientContext(version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
    let callback: CFProxyAutoConfigurationResultCallback = { info, proxies, error in
      let request = Unmanaged<IosSystemProxyRequest>.fromOpaque(info).takeUnretainedValue()
      guard request.pending != nil else { return }
      guard error == nil, let routes = proxies as? [[String: Any]] else {
        request.finish(FlutterError(code: "system_proxy_failed", message: "The OS could not resolve its proxy configuration", details: nil)); return
      }
      request.select(routes + request.remainingProxies, allowPAC: false)
    }
    if type == kCFProxyTypeAutoConfigurationURL as String,
       let value = proxy[kCFProxyAutoConfigurationURLKey as String] as? URL,
       IosWebSession.webURL(value.absoluteString) != nil {
      source = CFNetworkExecuteProxyAutoConfigurationURL(value as CFURL, url as CFURL, callback, &context)
    } else if type == kCFProxyTypeAutoConfigurationJavaScript as String,
              let script = proxy[kCFProxyAutoConfigurationJavaScriptKey as String] as? String {
      source = CFNetworkExecuteProxyAutoConfigurationScript(script as CFString, url as CFURL, callback, &context)
    }
    guard let source = source else {
      finish(FlutterError(code: "system_proxy_failed", message: "The OS proxy configuration is unsupported", details: nil)); return
    }
    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    // Retain the request until the callback or native deadline revokes its source.
    DispatchQueue.main.asyncAfter(deadline: .now() + 15) {
      if self.pending != nil { self.finish(FlutterError(code: "system_proxy_failed", message: "OS proxy resolution timed out", details: nil)) }
    }
  }

  static func httpRoute(_ proxy: [String: Any]) throws -> [String: Any] {
    guard let host = proxy[kCFProxyHostNameKey as String] as? String, !host.isEmpty,
          let port = proxy[kCFProxyPortNumberKey as String] as? NSNumber, (1...65535).contains(port.intValue),
          proxy[kCFProxyUsernameKey as String] == nil, proxy[kCFProxyPasswordKey as String] == nil,
          !host.contains(where: { $0.isWhitespace || "/@?#;".contains($0) }) else {
      throw IosPlatformBridge.error("Invalid OS proxy route")
    }
    let endpoint = host.contains(":") && !host.hasPrefix("[") ? "[\(host)]:\(port.intValue)" : "\(host):\(port.intValue)"
    guard let parsed = URLComponents(string: "http://" + endpoint), parsed.host != nil, parsed.port == port.intValue else {
      throw IosPlatformBridge.error("Invalid OS proxy route")
    }
    return ["direct": false, "proxy": endpoint, "bypass": ""]
  }

  private func finish(_ value: Any) {
    guard let callback = pending else { return }
    pending = nil
    if let source = source { CFRunLoopSourceInvalidate(source) }
    source = nil
    callback(value)
  }
}

/// Bookmarks are private native preferences. Dart stores only an opaque key.
/// iOS document-provider grants can be revoked; an expired grant is an error,
/// allowing the existing Dart export flow to retain its private backup.
enum IosExportDirectory {
  private static let prefix = "ios-bookmark:"
  private static let storagePrefix = "triomi.export-directory."

  static func remember(_ url: URL) throws -> String {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    let metadata = try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
    guard metadata.isDirectory == true, metadata.isSymbolicLink != true,
          url.standardizedFileURL.path == url.resolvingSymlinksInPath().path else {
      throw IosPlatformBridge.error("Select an export folder")
    }
    let data = try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
    let key = UUID().uuidString
    UserDefaults.standard.set(data, forKey: storagePrefix + key)
    return prefix + key
  }
  static func withDirectory<T>(_ token: String, body: (URL) throws -> T) throws -> T {
    guard token.hasPrefix(prefix), UUID(uuidString: String(token.dropFirst(prefix.count))) != nil,
          let bookmark = UserDefaults.standard.data(forKey: storagePrefix + String(token.dropFirst(prefix.count))) else {
      throw IosPlatformBridge.error("Export folder grant is missing; select the folder again")
    }
    var stale = false
    let directory = try URL(resolvingBookmarkData: bookmark, options: .withoutUI, relativeTo: nil, bookmarkDataIsStale: &stale)
    let scoped = directory.startAccessingSecurityScopedResource()
    defer { if scoped { directory.stopAccessingSecurityScopedResource() } }
    let values = try directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
    guard values.isDirectory == true, values.isSymbolicLink != true,
          directory.standardizedFileURL.path == directory.resolvingSymlinksInPath().path else {
      throw IosPlatformBridge.error("Export folder is unavailable")
    }
    if stale {
      let refreshed = try directory.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
      UserDefaults.standard.set(refreshed, forKey: storagePrefix + String(token.dropFirst(prefix.count)))
    }
    return try body(directory)
  }


  static func write(_ args: [String: Any]) throws -> URL {
    guard let token = args["treeUri"] as? String,
          let name = args["fileName"] as? String, IosPlatformBridge.safeName(name) else {
      throw IosPlatformBridge.error("Export folder grant is missing; select the folder again")
    }
    let bytes = (args["bytes"] as? FlutterStandardTypedData)?.data
    let source = args["sourcePath"] as? String
    guard (bytes != nil) != (source != nil) else { throw IosPlatformBridge.error("Exactly one export input is required") }
    return try withDirectory(token) { directory in
    var sourceURL: URL?
    if let source = source {
      let url = URL(fileURLWithPath: source).standardizedFileURL
      let home = URL(fileURLWithPath: NSHomeDirectory()).resolvingSymlinksInPath().path + "/"
      let metadata = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
      guard url.path.hasPrefix(home), url.path == url.resolvingSymlinksInPath().path,
            metadata.isRegularFile == true, metadata.isSymbolicLink != true else {
        throw IosPlatformBridge.error("Export source must be an application-private regular file")
      }
      sourceURL = url
    }
    var coordinationError: NSError?; var writeError: Error?; var output: URL?
    NSFileCoordinator().coordinate(writingItemAt: directory, options: .forMerging, error: &coordinationError) { folder in
      do {
        guard try folder.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true else { throw IosPlatformBridge.error("Export folder is unavailable") }
        let base = (name as NSString).deletingPathExtension
        let ext = (name as NSString).pathExtension
        var destination = folder.appendingPathComponent(name)
        var suffix = 1
        while FileManager.default.fileExists(atPath: destination.path) {
          destination = folder.appendingPathComponent("\(base) (\(suffix))" + (ext.isEmpty ? "" : ".\(ext)")); suffix += 1
        }
        if let bytes = bytes { try bytes.write(to: destination, options: .withoutOverwriting) }
        else if let sourceURL = sourceURL { try FileManager.default.copyItem(at: sourceURL, to: destination) }
        output = destination
      } catch { writeError = error }
    }
    if let error = coordinationError { throw error }
    if let error = writeError { throw error }
    guard let output = output else { throw IosPlatformBridge.error("The file provider did not return an exported document") }
    return output
    }
  }
}

/// Original document grants never become Dart filesystem paths. This registry is
/// worker-queue confined; stages retain the existing cross-engine cleanup lease.
final class IosBackupDocuments {
  static let maxBackupBytes: Int64 = 16 * 1024 * 1024 * 1024
  private enum Original {
    case child(directory: String, name: String)
    case bookmark(Data)
  }
  private let owner = UUID().uuidString
  private var originals = [String: Original]()
  private var stages = [String: String]()

  deinit { IosBackupArtifactRegistry.releaseOwner(owner) }

  static func isPrivate(_ url: URL) -> Bool {
    let home = URL(fileURLWithPath: NSHomeDirectory()).resolvingSymlinksInPath().path
    let path = url.resolvingSymlinksInPath().path
    return path == home || path.hasPrefix(home + "/")
  }

  private static func validateFile(_ url: URL) throws {
    var metadata = stat()
    guard url.isFileURL, lstat(url.path, &metadata) == 0,
          (metadata.st_mode & S_IFMT) == S_IFREG,
          url.standardizedFileURL.path == url.resolvingSymlinksInPath().path,
          url.pathExtension.lowercased() == "zip" else {
      throw IosPlatformBridge.error("Select a regular ZIP backup, not a symbolic link")
    }
    guard metadata.st_size > 0, metadata.st_size <= maxBackupBytes else {
      throw IosPlatformBridge.error("Select a nonempty ZIP backup no larger than 16 GiB")
    }
  }

  func remember(_ url: URL) throws -> String {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
    try Self.validateFile(url)
    let data = try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)
    let token = "ios-backup:" + UUID().uuidString
    originals[token] = .bookmark(data)
    return token
  }

  func forget(_ token: String) { originals.removeValue(forKey: token) }

  func list(_ directory: String) throws -> [[String: Any]] {
    try IosExportDirectory.withDirectory(directory) { root in
      var result = [[String: Any]]()
      try IosPlatformBridge.readCoordinated(root) { folder in
        let children = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
        for child in children where child.pathExtension.lowercased() == "zip" {
          guard IosPlatformBridge.safeName(child.lastPathComponent),
                (try? Self.validateFile(child)) != nil else { continue }
          let token = "ios-backup:" + UUID().uuidString
          originals[token] = .child(directory: directory, name: child.lastPathComponent)
          let size = try child.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
          result.append(["uri": token, "name": child.lastPathComponent, "size": size])
        }
      }
      return result.sorted { ($0["name"] as! String) > ($1["name"] as! String) }
    }
  }

  private func withOriginal<T>(_ token: String, body: (URL) throws -> T) throws -> T {
    guard token.hasPrefix("ios-backup:"), let original = originals[token] else {
      throw IosPlatformBridge.error("Original document grant is missing; select the backup again")
    }
    switch original {
    case let .child(directory, name):
      guard IosPlatformBridge.safeName(name) else { throw IosPlatformBridge.error("Invalid backup name") }
      return try IosExportDirectory.withDirectory(directory) { root in
        let child = root.appendingPathComponent(name)
        try Self.validateFile(child)
        return try body(child)
      }
    case let .bookmark(data):
      var stale = false
      let url = try URL(resolvingBookmarkData: data, options: .withoutUI, relativeTo: nil, bookmarkDataIsStale: &stale)
      let scoped = url.startAccessingSecurityScopedResource()
      defer { if scoped { url.stopAccessingSecurityScopedResource() } }
      try Self.validateFile(url)
      if stale { originals[token] = .bookmark(try url.bookmarkData(options: .minimalBookmark, includingResourceValuesForKeys: nil, relativeTo: nil)) }
      return try body(url)
    }
  }

  func stage(_ token: String, cache: URL, copy: (URL, URL) throws -> Void) throws -> String {
    guard Self.isPrivate(cache), cache.standardizedFileURL.path == cache.resolvingSymlinksInPath().path,
          try cache.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]).isDirectory == true else {
      throw IosPlatformBridge.error("Invalid private staging directory")
    }
    guard let lease = IosBackupArtifactRegistry.acquire(owner: owner, cleanup: false) else { throw IosPlatformBridge.error("Backup storage is busy") }
    var target: URL
    repeat {
      target = cache.appendingPathComponent("backup-import-\(IosPlatformBridge.nextBackupStamp()).zip")
    } while FileManager.default.fileExists(atPath: target.path)
    do {
      try withOriginal(token) { source in
        try IosPlatformBridge.readCoordinated(source) { readable in
          try Self.validateFile(readable)
          try copy(readable, target)
        }
      }
      stages[target.path] = lease
      return target.path
    } catch {
      try? FileManager.default.removeItem(at: target)
      IosBackupArtifactRegistry.release(token: lease, owner: owner)
      throw error
    }
  }

  func releaseStage(_ path: String) throws {
    // An unregistered path is never deleted (including an original ZIP path).
    guard let lease = stages[path] else { return }
    if FileManager.default.fileExists(atPath: path) {
      try Self.validateFile(URL(fileURLWithPath: path))
      try FileManager.default.removeItem(atPath: path)
    }
    stages.removeValue(forKey: path)
    IosBackupArtifactRegistry.release(token: lease, owner: owner)
  }

  func delete(_ token: String, expectedHash: String) throws -> Bool {
    guard expectedHash.count == 64, expectedHash.allSatisfy({ "0123456789abcdef".contains($0) }) else {
      throw IosPlatformBridge.error("A lowercase SHA-256 is required")
    }
    try withOriginal(token) { source in
      var coordinationError: NSError?; var operationError: Error?
      NSFileCoordinator().coordinate(writingItemAt: source, options: .forDeleting, error: &coordinationError) { url in
        do {
          try Self.validateFile(url)
          let fd = open(url.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC)
          guard fd >= 0 else { throw IosPlatformBridge.error("Original backup cannot be opened") }
          let input = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
          defer { try? input.close() }
          var before = stat()
          guard fstat(fd, &before) == 0, (before.st_mode & S_IFMT) == S_IFREG else { throw IosPlatformBridge.error("Original backup is not a regular file") }
          var digest = SHA256()
          while let bytes = try input.read(upToCount: 64 * 1024), !bytes.isEmpty { digest.update(data: bytes) }
          let hash = digest.finalize().map { String(format: "%02x", $0) }.joined()
          var after = stat()
          guard hash == expectedHash, lstat(url.path, &after) == 0,
                before.st_dev == after.st_dev, before.st_ino == after.st_ino,
                before.st_size == after.st_size,
                before.st_mtimespec.tv_sec == after.st_mtimespec.tv_sec,
                before.st_mtimespec.tv_nsec == after.st_mtimespec.tv_nsec,
                before.st_ctimespec.tv_sec == after.st_ctimespec.tv_sec,
                before.st_ctimespec.tv_nsec == after.st_ctimespec.tv_nsec,
                (after.st_mode & S_IFMT) == S_IFREG else {
            throw IosPlatformBridge.error("Original backup changed; it will not be deleted")
          }
          try FileManager.default.removeItem(at: url)
        } catch { operationError = error }
      }
      if let error = coordinationError { throw error }
      if let error = operationError { throw error }
    }
    originals.removeValue(forKey: token)
    return true
  }
}
