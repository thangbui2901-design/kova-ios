import AVFoundation
import CoreImage
import CoreMotion
import Flutter
import LocalAuthentication
import Speech
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import Vision
#if canImport(WidgetKit)
import WidgetKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let url = launchOptions?[.url] as? URL {
      KovaNativeBridge.shared.handleIncomingUrl(url)
    }
    if let shortcut = launchOptions?[.shortcutItem] as? UIApplicationShortcutItem {
      KovaNativeBridge.shared.handleQuickAction(shortcut.type)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "KovaNativeBridge") {
      KovaNativeBridge.shared.attach(messenger: registrar.messenger())
    }
  }
}

/// Self-contained 100% offline iOS native bridge for Kova:
/// - Apple Vision on-device OCR + receipt image capture/storage
/// - SFSpeechRecognizer Vietnamese dictation
/// - Native UIActivityViewController file sharing (.kova / .csv)
/// - Native UIDocumentPickerViewController backup import
/// - UNUserNotificationCenter local reminders
/// - URL Schemes (`kova://`) & Home Screen Quick Actions
/// - Shared WidgetKit UserDefaults bridge
final class KovaNativeBridge: NSObject,
  UIImagePickerControllerDelegate,
  UINavigationControllerDelegate,
  UIDocumentPickerDelegate
{
  static let shared = KovaNativeBridge()

  private var channel: FlutterMethodChannel?
  private var pendingIntent: [String: String]?

  // Receipt & Avatar picker state
  private var receiptResultCallback: FlutterResult?
  private var avatarResultCallback: FlutterResult?

  // Document picker state
  private var documentResultCallback: FlutterResult?

  // Speech recognition state
  private let audioEngine = AVAudioEngine()
  private var speechRecognizer: SFSpeechRecognizer?
  private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
  private var recognitionTask: SFSpeechRecognitionTask?

  // Gyroscope tilt state (Apple Card 3D metallic sheen)
  private let motionManager = CMMotionManager()
  private var tiltActiveCount = 0

  // QR scanner callback
  private var qrResultCallback: FlutterResult?

  private override init() {
    super.init()
  }

  func attach(messenger: FlutterBinaryMessenger) {
    let ch = FlutterMethodChannel(name: "com.kova.app/native", binaryMessenger: messenger)
    ch.setMethodCallHandler { [weak self] call, result in
      self?.handleMethodCall(call, result: result)
    }
    self.channel = ch
  }

  func handleIncomingUrl(_ url: URL) {
    let str = url.absoluteString
    guard !str.isEmpty else { return }
    if let ch = channel {
      DispatchQueue.main.async {
        ch.invokeMethod("onDeepLink", arguments: str)
      }
    } else {
      pendingIntent = ["kind": "url", "url": str]
    }
  }

  func handleQuickAction(_ actionType: String) {
    guard !actionType.isEmpty else { return }
    if let ch = channel {
      DispatchQueue.main.async {
        ch.invokeMethod("onQuickAction", arguments: actionType)
      }
    } else {
      pendingIntent = ["kind": "quick_action", "actionType": actionType]
    }
  }

  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "getInitialIntent":
      result(pendingIntent)
      pendingIntent = nil

    case "scanReceipt":
      let source = args["source"] as? String ?? "camera"
      presentReceiptPicker(useCamera: source == "camera", result: result)

    case "pickAvatarPhoto":
      let source = args["source"] as? String ?? "gallery"
      presentAvatarPicker(useCamera: source == "camera", result: result)

    case "readReceiptImage":
      let rel = args["path"] as? String ?? ""
      readReceiptImage(relativePath: rel, result: result)

    case "deleteReceiptImage":
      let rel = args["path"] as? String ?? ""
      deleteReceiptImage(relativePath: rel)
      result(nil)

    case "startVoiceInput":
      let localeId = args["locale"] as? String ?? "vi-VN"
      startVoiceInput(localeId: localeId, result: result)

    case "stopVoiceInput":
      stopVoiceInput()
      result(nil)

    case "shareFile":
      let filename = args["filename"] as? String ?? "kova_export.txt"
      let content = args["content"] as? String ?? ""
      let subject = args["subject"] as? String ?? filename
      shareFile(filename: filename, content: content, subject: subject, result: result)

    case "pickBackupFile":
      presentDocumentPicker(result: result)

    case "scheduleNotifications":
      let dailyEnabled = args["dailyEnabled"] as? Bool ?? false
      let dailyHour = args["dailyHour"] as? Int ?? 21
      let dailyMinute = args["dailyMinute"] as? Int ?? 0
      let bills = args["bills"] as? [[String: Any]] ?? []
      scheduleNotifications(
        dailyEnabled: dailyEnabled,
        dailyHour: dailyHour,
        dailyMinute: dailyMinute,
        bills: bills,
        result: result
      )

    case "syncWidgetSummary":
      syncWidgetSummary(args: args)
      result(nil)

    case "getDeviceCapabilities":
      result(readDeviceCapabilities())

    case "generateQrCode":
      let content = args["content"] as? String ?? ""
      result(generateQrCodePng(content: content))

    case "scanQrCode":
      presentQrScanner(result: result)

    case "startTiltUpdates":
      startTiltUpdates()
      result(nil)

    case "stopTiltUpdates":
      stopTiltUpdates()
      result(nil)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
    let window = scenes
      .flatMap { $0.windows }
      .first(where: { $0.isKeyWindow }) ?? scenes.first?.windows.first
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }

  // MARK: - Receipt Capture + Apple Vision Offline OCR

  private func receiptsDirectory() -> URL {
    let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    let dir = docs.appendingPathComponent("receipts", isDirectory: true)
    if !FileManager.default.fileExists(atPath: dir.path) {
      try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }
    return dir
  }

  private func presentReceiptPicker(useCamera: Bool, result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, let presenter = self.topViewController() else {
        result(nil)
        return
      }
      self.receiptResultCallback = result
      let picker = UIImagePickerController()
      picker.delegate = self
      if useCamera && UIImagePickerController.isSourceTypeAvailable(.camera) {
        picker.sourceType = .camera
      } else {
        picker.sourceType = .photoLibrary
      }
      presenter.present(picker, animated: true)
    }
  }

  private func presentAvatarPicker(useCamera: Bool, result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, let presenter = self.topViewController() else {
        result(nil)
        return
      }
      self.receiptResultCallback = nil
      self.avatarResultCallback = result
      let picker = UIImagePickerController()
      picker.delegate = self
      picker.allowsEditing = true
      if useCamera && UIImagePickerController.isSourceTypeAvailable(.camera) {
        picker.sourceType = .camera
      } else {
        picker.sourceType = .photoLibrary
      }
      presenter.present(picker, animated: true)
    }
  }

  private func cropAndScaleSquare(_ image: UIImage, targetSize: CGFloat) -> UIImage {
    let minSide = min(image.size.width, image.size.height)
    guard minSide > 0 else { return image }
    let scaleRatio = targetSize / minSide
    let originX = (image.size.width - minSide) / 2.0
    let originY = (image.size.height - minSide) / 2.0
    let drawRect = CGRect(
      x: -originX * scaleRatio,
      y: -originY * scaleRatio,
      width: image.size.width * scaleRatio,
      height: image.size.height * scaleRatio
    )
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1.0
    let renderer = UIGraphicsImageRenderer(
      size: CGSize(width: targetSize, height: targetSize),
      format: format
    )
    return renderer.image { _ in
      image.draw(in: drawRect)
    }
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    picker.dismiss(animated: true)
    receiptResultCallback?(nil)
    receiptResultCallback = nil
    avatarResultCallback?(nil)
    avatarResultCallback = nil
  }

  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
  ) {
    picker.dismiss(animated: true)
    if let avatarCb = avatarResultCallback {
      avatarResultCallback = nil
      guard let picked = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage) else {
        avatarCb(nil)
        return
      }
      DispatchQueue.global(qos: .userInitiated).async { [weak self] in
        guard let self = self else { return }
        let square = self.cropAndScaleSquare(picked, targetSize: 320)
        let b64 = square.jpegData(compressionQuality: 0.80)?.base64EncodedString()
        DispatchQueue.main.async {
          avatarCb(b64)
        }
      }
      return
    }
    guard let rawImage = info[.originalImage] as? UIImage else {
      receiptResultCallback?(nil)
      receiptResultCallback = nil
      return
    }
    let callback = receiptResultCallback
    receiptResultCallback = nil

    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      guard let self = self else { return }
      let scaled = self.downscaleImage(rawImage, maxDimension: 1600)
      let filename = "rcpt_\(Int(Date().timeIntervalSince1970 * 1000)).jpg"
      let relPath = "receipts/\(filename)"
      let fileURL = self.receiptsDirectory().appendingPathComponent(filename)
      if let jpeg = scaled.jpegData(compressionQuality: 0.78) {
        try? jpeg.write(to: fileURL, options: .atomic)
      }

      self.recognizeText(in: scaled) { ocrText in
        DispatchQueue.main.async {
          callback?([
            "text": ocrText,
            "imagePath": relPath
          ])
        }
      }
    }
  }

  private func downscaleImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
    let size = image.size
    let maxSide = max(size.width, size.height)
    guard maxSide > maxDimension else { return image }
    let scale = maxDimension / maxSide
    let target = CGSize(width: size.width * scale, height: size.height * scale)
    let renderer = UIGraphicsImageRenderer(size: target)
    return renderer.image { _ in
      image.draw(in: CGRect(origin: .zero, size: target))
    }
  }

  private func recognizeText(in image: UIImage, completion: @escaping (String) -> Void) {
    guard let cgImage = image.cgImage else {
      completion("")
      return
    }
    let request = VNRecognizeTextRequest { req, _ in
      let observations = req.results as? [VNRecognizedTextObservation] ?? []
      let lines = observations.compactMap { $0.topCandidates(1).first?.string }
      completion(lines.joined(separator: "\n"))
    }
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = ["vi-VN", "en-US"]
    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    do {
      try handler.perform([request])
    } catch {
      completion("")
    }
  }

  private func safeReceiptURL(relativePath: String) -> URL? {
    let cleanName = URL(fileURLWithPath: relativePath).lastPathComponent
    guard !cleanName.isEmpty, cleanName.hasSuffix(".jpg") else { return nil }
    return receiptsDirectory().appendingPathComponent(cleanName)
  }

  private func readReceiptImage(relativePath: String, result: @escaping FlutterResult) {
    guard let url = safeReceiptURL(relativePath: relativePath),
          let data = try? Data(contentsOf: url)
    else {
      result(nil)
      return
    }
    result(FlutterStandardTypedData(bytes: data))
  }

  private func deleteReceiptImage(relativePath: String) {
    guard let url = safeReceiptURL(relativePath: relativePath) else { return }
    try? FileManager.default.removeItem(at: url)
  }

  // MARK: - Vietnamese Speech-to-Text

  private func startVoiceInput(localeId: String, result: @escaping FlutterResult) {
    stopVoiceInput()
    SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
      guard let self = self else { return }
      guard authStatus == .authorized else {
        DispatchQueue.main.async {
          result("Vui lòng cấp quyền Nhận diện giọng nói cho Kova trong Cài đặt iPhone.")
        }
        return
      }
      AVAudioSession.sharedInstance().requestRecordPermission { granted in
        guard granted else {
          DispatchQueue.main.async {
            result("Vui lòng cấp quyền Micro cho Kova trong Cài đặt iPhone.")
          }
          return
        }
        DispatchQueue.main.async {
          self.beginRecognitionSession(localeId: localeId, result: result)
        }
      }
    }
  }

  private func beginRecognitionSession(localeId: String, result: @escaping FlutterResult) {
    guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeId)),
          recognizer.isAvailable
    else {
      result("Bộ nhận diện giọng nói tiếng Việt tạm thời chưa sẵn sàng.")
      return
    }
    self.speechRecognizer = recognizer

    do {
      let audioSession = AVAudioSession.sharedInstance()
      try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
      try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

      let request = SFSpeechAudioBufferRecognitionRequest()
      request.shouldReportPartialResults = true
      self.recognitionRequest = request

      let inputNode = audioEngine.inputNode
      inputNode.removeTap(onBus: 0)
      let format = inputNode.outputFormat(forBus: 0)
      inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
        request.append(buffer)
      }

      audioEngine.prepare()
      try audioEngine.start()

      recognitionTask = recognizer.recognitionTask(with: request) { [weak self] speechResult, error in
        guard let self = self else { return }
        if let speechResult = speechResult {
          let text = speechResult.bestTranscription.formattedString
          let isFinal = speechResult.isFinal
          DispatchQueue.main.async {
            self.channel?.invokeMethod("onVoiceResult", arguments: [
              "text": text,
              "isFinal": isFinal
            ])
          }
          if isFinal {
            self.stopVoiceInput()
          }
        } else if let error = error {
          DispatchQueue.main.async {
            self.channel?.invokeMethod("onVoiceError", arguments: error.localizedDescription)
          }
          self.stopVoiceInput()
        }
      }

      result(nil)
    } catch {
      stopVoiceInput()
      result("Không thể khởi động micro: \(error.localizedDescription)")
    }
  }

  private func stopVoiceInput() {
    if audioEngine.isRunning {
      audioEngine.stop()
    }
    audioEngine.inputNode.removeTap(onBus: 0)
    recognitionRequest?.endAudio()
    recognitionRequest = nil
    recognitionTask?.cancel()
    recognitionTask = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  // MARK: - Native Share Sheet & Document Picker

  private func shareFile(
    filename: String,
    content: String,
    subject: String,
    result: @escaping FlutterResult
  ) {
    let safeName = URL(fileURLWithPath: filename).lastPathComponent
    let tempUrl = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)
    do {
      try content.write(to: tempUrl, atomically: true, encoding: .utf8)
    } catch {
      result(false)
      return
    }

    DispatchQueue.main.async { [weak self] in
      guard let self = self, let presenter = self.topViewController() else {
        result(false)
        return
      }
      let vc = UIActivityViewController(activityItems: [tempUrl], applicationActivities: nil)
      vc.setValue(subject, forKey: "subject")
      if let popover = vc.popoverPresentationController {
        popover.sourceView = presenter.view
        popover.sourceRect = CGRect(
          x: presenter.view.bounds.midX,
          y: presenter.view.bounds.midY,
          width: 0,
          height: 0
        )
        popover.permittedArrowDirections = []
      }
      presenter.present(vc, animated: true) {
        result(true)
      }
    }
  }

  private func presentDocumentPicker(result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, let presenter = self.topViewController() else {
        result(nil)
        return
      }
      self.documentResultCallback = result
      let picker = UIDocumentPickerViewController(
        forOpeningContentTypes: [.data, .plainText, .item],
        asCopy: true
      )
      picker.delegate = self
      picker.allowsMultipleSelection = false
      presenter.present(picker, animated: true)
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    documentResultCallback?(nil)
    documentResultCallback = nil
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    let callback = documentResultCallback
    documentResultCallback = nil
    guard let url = urls.first else {
      callback?(nil)
      return
    }
    let content = try? String(contentsOf: url, encoding: .utf8)
    callback?(content)
  }

  // MARK: - Local Notifications

  private func scheduleNotifications(
    dailyEnabled: Bool,
    dailyHour: Int,
    dailyMinute: Int,
    bills: [[String: Any]],
    result: @escaping FlutterResult
  ) {
    let center = UNUserNotificationCenter.current()
    center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
      guard granted else {
        DispatchQueue.main.async { result(false) }
        return
      }
      center.getPendingNotificationRequests { existing in
        let toRemove = existing
          .map { $0.identifier }
          .filter { $0.hasPrefix("kova_daily_") || $0.hasPrefix("kova_bill_") }
        center.removePendingNotificationRequests(withIdentifiers: toRemove)

        if dailyEnabled {
          let content = UNMutableNotificationContent()
          content.title = "Kova · Ghi nhanh hôm nay"
          content.body = "Dành 10 giây ghi lại các khoản chi trong ngày để giữ ngân sách chuẩn nhịp nhé."
          content.sound = .default

          var dc = DateComponents()
          dc.hour = max(0, min(23, dailyHour))
          dc.minute = max(0, min(59, dailyMinute))
          let trigger = UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)
          let req = UNNotificationRequest(
            identifier: "kova_daily_reminder",
            content: content,
            trigger: trigger
          )
          center.add(req, withCompletionHandler: nil)
        }

        for bill in bills {
          guard let id = bill["id"] as? String,
                let title = bill["title"] as? String,
                let body = bill["body"] as? String,
                let day = bill["day"] as? Int
          else { continue }
          let content = UNMutableNotificationContent()
          content.title = title
          content.body = body
          content.sound = .default

          var dc = DateComponents()
          dc.day = max(1, min(28, day))
          dc.hour = bill["hour"] as? Int ?? 9
          dc.minute = 0
          let trigger = UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)
          let req = UNNotificationRequest(
            identifier: "kova_bill_\(id)",
            content: content,
            trigger: trigger
          )
          center.add(req, withCompletionHandler: nil)
        }

        DispatchQueue.main.async { result(true) }
      }
    }
  }

  // MARK: - WidgetKit Shared Summary Sync

  private func syncWidgetSummary(args: [String: Any]) {
    let keys = ["dailySafeSpend", "monthExpense", "monthBudget", "availableCash", "creditDebt", "updatedAt"]
    let targets: [UserDefaults] = [
      UserDefaults.standard,
      UserDefaults(suiteName: "group.com.kova.kova")
    ].compactMap { $0 }

    for defaults in targets {
      for key in keys {
        if let val = args[key] {
          defaults.set(val, forKey: "kova_widget_\(key)")
        }
      }
    }

    #if canImport(WidgetKit)
    if #available(iOS 14.0, *) {
      WidgetCenter.shared.reloadAllTimelines()
    }
    #endif
  }

  // MARK: - Device Capabilities (Face ID vs Touch ID for iOS 15.8.8 + Device Name)

  private func readDeviceCapabilities() -> [String: Any] {
    let context = LAContext()
    var authError: NSError?
    _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError)

    let biometryStr: String
    switch context.biometryType {
    case .faceID:
      biometryStr = "faceId"
    case .touchID:
      biometryStr = "touchId"
    default:
      // Fallback: Home-button iPhones without safeArea bottom inset on iOS 15 are Touch ID
      let bottomInset = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
        .first?.safeAreaInsets.bottom ?? 0
      let hasHomeIndicator = bottomInset > 0
      biometryStr = hasHomeIndicator ? "faceId" : "touchId"
    }

    return [
      "biometryType": biometryStr,
      "deviceName": UIDevice.current.name
    ]
  }

  // MARK: - Native CoreImage QR Code Generation (Crisp High-DPI PNG)

  private func generateQrCodePng(content: String) -> FlutterStandardTypedData? {
    guard let data = content.data(using: .utf8),
          let filter = CIFilter(name: "CIQRCodeGenerator")
    else { return nil }
    filter.setValue(data, forKey: "inputMessage")
    filter.setValue("M", forKey: "inputCorrectionLevel")
    guard let output = filter.outputImage else { return nil }
    let scaled = output.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
    let context = CIContext()
    guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
    let uiImage = UIImage(cgImage: cgImage)
    guard let png = uiImage.pngData() else { return nil }
    return FlutterStandardTypedData(bytes: png)
  }

  // MARK: - Native AVCaptureSession QR Code Scanner

  private func presentQrScanner(result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, let presenter = self.topViewController() else {
        result(nil)
        return
      }
      guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
        result(nil)
        return
      }
      AVCaptureDevice.requestAccess(for: .video) { granted in
        DispatchQueue.main.async {
          guard granted else {
            result(nil)
            return
          }
          self.qrResultCallback = result
          let scanner = KovaQrScannerViewController { [weak self] code in
            let cb = self?.qrResultCallback
            self?.qrResultCallback = nil
            cb?(code)
          }
          scanner.modalPresentationStyle = .fullScreen
          presenter.present(scanner, animated: true)
        }
      }
    }
  }

  // MARK: - CoreMotion Gyroscope 3D Card Tilt

  private func startTiltUpdates() {
    tiltActiveCount += 1
    guard tiltActiveCount == 1, motionManager.isDeviceMotionAvailable else { return }
    motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
    motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
      guard let self = self, let attitude = motion?.attitude else { return }
      // Comfortable handheld angle centered around ~40 deg pitch
      let dx = max(-1.0, min(1.0, attitude.roll / 0.65))
      let dy = max(-1.0, min(1.0, (attitude.pitch - 0.7) / 0.65))
      self.channel?.invokeMethod("onTiltUpdate", arguments: [
        "dx": dx,
        "dy": dy
      ])
    }
  }

  private func stopTiltUpdates() {
    tiltActiveCount = max(0, tiltActiveCount - 1)
    if tiltActiveCount == 0 && motionManager.isDeviceMotionActive {
      motionManager.stopDeviceMotionUpdates()
    }
  }
}

/// Native iOS full-screen QR scanner for 1-second E2EE Sync Pairing between iPhones.
private final class KovaQrScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
  private let onFinish: (String?) -> Void
  private let session = AVCaptureSession()
  private var previewLayer: AVCaptureVideoPreviewLayer?
  private var finished = false

  init(onFinish: @escaping (String?) -> Void) {
    self.onFinish = onFinish
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    setupCamera()
    setupOverlay()
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    previewLayer?.frame = view.bounds
  }

  override func viewWillDisappear(_ animated: Bool) {
    super.viewWillDisappear(animated)
    if session.isRunning {
      session.stopRunning()
    }
  }

  private func setupCamera() {
    guard let device = AVCaptureDevice.default(for: .video),
          let input = try? AVCaptureDeviceInput(device: device),
          session.canAddInput(input)
    else {
      finish(with: nil)
      return
    }
    session.addInput(input)

    let output = AVCaptureMetadataOutput()
    guard session.canAddOutput(output) else {
      finish(with: nil)
      return
    }
    session.addOutput(output)
    output.setMetadataObjectsDelegate(self, queue: .main)
    output.metadataObjectTypes = [.qr]

    let layer = AVCaptureVideoPreviewLayer(session: session)
    layer.videoGravity = .resizeAspectFill
    layer.frame = view.bounds
    view.layer.addSublayer(layer)
    previewLayer = layer

    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      self?.session.startRunning()
    }
  }

  private func setupOverlay() {
    let guide = UIView()
    guide.translatesAutoresizingMaskIntoConstraints = false
    guide.layer.cornerRadius = 24
    guide.layer.borderWidth = 2.5
    guide.layer.borderColor = UIColor(red: 0.20, green: 0.83, blue: 0.60, alpha: 0.95).cgColor
    guide.backgroundColor = .clear
    view.addSubview(guide)

    let titleLabel = UILabel()
    titleLabel.translatesAutoresizingMaskIntoConstraints = false
    titleLabel.text = "Quét mã QR ghép nối Kova"
    titleLabel.textColor = .white
    titleLabel.font = .systemFont(ofSize: 17, weight: .semibold)
    titleLabel.textAlignment = .center
    view.addSubview(titleLabel)

    let subtitleLabel = UILabel()
    subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
    subtitleLabel.text = "Hướng camera vào mã QR trên iPhone còn lại"
    subtitleLabel.textColor = UIColor.white.withAlphaComponent(0.75)
    subtitleLabel.font = .systemFont(ofSize: 13, weight: .regular)
    subtitleLabel.textAlignment = .center
    view.addSubview(subtitleLabel)

    let closeBtn = UIButton(type: .system)
    closeBtn.translatesAutoresizingMaskIntoConstraints = false
    closeBtn.setTitle("Đóng", for: .normal)
    closeBtn.setTitleColor(.white, for: .normal)
    closeBtn.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
    closeBtn.backgroundColor = UIColor.black.withAlphaComponent(0.55)
    closeBtn.layer.cornerRadius = 21
    closeBtn.addTarget(self, action: #selector(handleClose), for: .touchUpInside)
    view.addSubview(closeBtn)

    NSLayoutConstraint.activate([
      guide.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      guide.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -16),
      guide.widthAnchor.constraint(equalToConstant: 248),
      guide.heightAnchor.constraint(equalToConstant: 248),

      titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      titleLabel.bottomAnchor.constraint(equalTo: guide.topAnchor, constant: -36),

      subtitleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 6),

      closeBtn.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      closeBtn.widthAnchor.constraint(equalToConstant: 112),
      closeBtn.heightAnchor.constraint(equalToConstant: 42),
      closeBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -28)
    ])
  }

  @objc private func handleClose() {
    finish(with: nil)
  }

  func metadataOutput(
    _ output: AVCaptureMetadataOutput,
    didOutput metadataObjects: [AVMetadataObject],
    from connection: AVCaptureConnection
  ) {
    guard !finished,
          let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
          let value = obj.stringValue,
          !value.isEmpty
    else { return }
    let feedback = UINotificationFeedbackGenerator()
    feedback.notificationOccurred(.success)
    finish(with: value)
  }

  private func finish(with value: String?) {
    guard !finished else { return }
    finished = true
    if session.isRunning {
      session.stopRunning()
    }
    dismiss(animated: true) { [onFinish] in
      onFinish(value)
    }
  }
}
