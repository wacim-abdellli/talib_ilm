import Flutter
import UIKit
import UserNotifications
import AVFoundation
import CoreLocation
import CoreMotion
import Security
#if canImport(WidgetKit)
import WidgetKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let widgetBridgeChannelName = "com.talibilm.app/widget_bridge"
  private let qiblaCompassChannelName = "com.talibilm.app/qibla_compass"
  private let snapshotFileName = "talib_widget_snapshot.json"
  private let keychainService = "com.talibilm.app.widgetSnapshot"
  private let keychainAccount = "snapshot_v1"
  private var compassHandler: TalibIlmCompassHandler?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    registerWidgetBridgeChannel()
    registerQiblaCompassChannel()
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    // Configure AVAudioSession for background prayer audio playback & mute-switch bypass
    do {
      try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers, .duckOthers])
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      print("TalibIlm: AudioSession setup: \(error.localizedDescription)")
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func registerWidgetBridgeChannel() {
    guard let registrar = self.registrar(forPlugin: "TalibIlmWidgetBridge") else { return }
    let channel = FlutterMethodChannel(
      name: widgetBridgeChannelName,
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterError(code: "DISPOSED", message: "AppDelegate released", details: nil))
        return
      }
      switch call.method {
      case "getWidgetBridgeInfo":
        result(self.buildBridgeInfo())
      case "syncSnapshot":
        let args = call.arguments as? [String: Any]
        let jsonStr = args?["json"] as? String
        let prefsMap = args?["prefs"] as? [String: Any]
        result(self.syncSnapshot(jsonString: jsonStr, prefsMap: prefsMap))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func registerQiblaCompassChannel() {
    guard let registrar = self.registrar(forPlugin: "TalibIlmQiblaCompass") else { return }
    let handler = TalibIlmCompassHandler()
    self.compassHandler = handler
    let eventChannel = FlutterEventChannel(
      name: qiblaCompassChannelName,
      binaryMessenger: registrar.messenger()
    )
    eventChannel.setStreamHandler(handler)
  }

  private func readEmbeddedProvisionPlist() -> [String: Any]? {
    let candidates: [String?] = [
      Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
      Bundle.main.bundleURL.appendingPathComponent("embedded.mobileprovision").path
    ]
    for pathOpt in candidates {
      guard let path = pathOpt,
            let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { continue }
      let decoded = String(decoding: data, as: UTF8.self)
      guard let plistStart = decoded.range(of: "<plist"),
            let plistEnd = decoded.range(of: "</plist>") else { continue }
      let xmlSubstring = String(decoded[plistStart.lowerBound..<plistEnd.upperBound])
      guard let xmlData = xmlSubstring.data(using: .utf8),
            let plistObj = try? PropertyListSerialization.propertyList(
              from: xmlData,
              options: [],
              format: nil
            ) as? [String: Any] else { continue }
      return plistObj
    }
    return nil
  }

  private func discoverProvisionedAppGroups() -> [String] {
    guard let plist = readEmbeddedProvisionPlist(),
          let entitlements = plist["Entitlements"] as? [String: Any],
          let appGroups = entitlements["com.apple.security.application-groups"] as? [String] else {
      return []
    }
    var groups: [String] = []
    for g in appGroups {
      let trimmed = g.trimmingCharacters(in: .whitespacesAndNewlines)
      if !trimmed.isEmpty && !groups.contains(trimmed) {
        groups.append(trimmed)
      }
    }
    return groups
  }

  private func discoverKeychainAccessGroups() -> [String] {
    var groups: [String] = []
    if let plist = readEmbeddedProvisionPlist() {
      let entitlements = plist["Entitlements"] as? [String: Any]
      if let kcGroups = entitlements?["keychain-access-groups"] as? [String] {
        for g in kcGroups {
          let trimmed = g.trimmingCharacters(in: .whitespacesAndNewlines)
          if trimmed.hasSuffix(".*") {
            let prefix = String(trimmed.dropLast(1))
            let explicit = "\(prefix)com.talibilm.app.shared"
            if !groups.contains(explicit) { groups.append(explicit) }
          } else if !trimmed.isEmpty && !groups.contains(trimmed) {
            groups.append(trimmed)
          }
        }
      }
      if let prefixes = plist["ApplicationIdentifierPrefix"] as? [String],
         let teamPrefix = prefixes.first, !teamPrefix.isEmpty {
        let explicit = "\(teamPrefix).com.talibilm.app.shared"
        if !groups.contains(explicit) { groups.append(explicit) }
      }
      if let appId = entitlements?["application-identifier"] as? String,
         let dotIdx = appId.firstIndex(of: ".") {
        let teamPrefix = String(appId[..<dotIdx])
        let explicit = "\(teamPrefix).com.talibilm.app.shared"
        if !groups.contains(explicit) { groups.append(explicit) }
      }
    }
    let fallbackTeam = "V3N9W8G24A.com.talibilm.app.shared"
    if !groups.contains(fallbackTeam) {
      groups.append(fallbackTeam)
    }
    return groups
  }

  private func candidateAppGroups() -> [String] {
    var candidates = discoverProvisionedAppGroups()
    let defaultGroup = "group.com.talibilm.app"
    if !candidates.contains(defaultGroup) {
      candidates.append(defaultGroup)
    }
    if let bundleId = Bundle.main.bundleIdentifier {
      let dynamicGroup = "group.\(bundleId)"
      if !candidates.contains(dynamicGroup) {
        candidates.append(dynamicGroup)
      }
    }
    return candidates
  }

  private func accessibleAppGroups() -> [(groupId: String, containerUrl: URL)] {
    var accessible: [(groupId: String, containerUrl: URL)] = []
    for group in candidateAppGroups() {
      if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) {
        accessible.append((groupId: group, containerUrl: url))
      }
    }
    return accessible
  }

  private func testKeychainWrite(data: Data, accessGroup: String) -> Bool {
    let baseQuery: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: keychainAccount,
      kSecAttrAccessGroup as String: accessGroup
    ]
    SecItemDelete(baseQuery as CFDictionary)
    var addQuery = baseQuery
    addQuery[kSecValueData as String] = data
    addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
    let status = SecItemAdd(addQuery as CFDictionary, nil)
    return status == errSecSuccess
  }

  private func probeKeychainAccess() -> String? {
    let probeData = Data("{}".utf8)
    for kcGroup in discoverKeychainAccessGroups() {
      let probeQuery: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "\(keychainService).probe",
        kSecAttrAccount as String: "probe",
        kSecAttrAccessGroup as String: kcGroup
      ]
      SecItemDelete(probeQuery as CFDictionary)
      var addQuery = probeQuery
      addQuery[kSecValueData as String] = probeData
      addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
      let status = SecItemAdd(addQuery as CFDictionary, nil)
      if status == errSecSuccess {
        SecItemDelete(probeQuery as CFDictionary)
        return kcGroup
      }
    }
    return nil
  }

  private func buildBridgeInfo() -> [String: Any] {
    let candidates = candidateAppGroups()
    let accessible = accessibleAppGroups()
    let activeGroup = accessible.first?.groupId
    let activeKcGroup = probeKeychainAccess()
    return [
      "activeAppGroup": activeGroup.map { $0 as Any } ?? NSNull(),
      "containerAccessible": activeGroup != nil,
      "keychainAccessible": activeKcGroup != nil,
      "activeKeychainGroup": activeKcGroup.map { $0 as Any } ?? NSNull(),
      "candidateGroups": candidates,
      "accessibleGroups": accessible.map { $0.groupId },
      "bundleId": Bundle.main.bundleIdentifier ?? ""
    ]
  }

  private func syncSnapshot(
    jsonString: String?,
    prefsMap: [String: Any]?
  ) -> [String: Any] {
    let accessible = accessibleAppGroups()
    var fileWritten = false
    var keychainWritten = false
    var activeKcGroup: String?

    for (groupId, containerUrl) in accessible {
      if let jsonStr = jsonString, let data = jsonStr.data(using: .utf8) {
        let fileUrl = containerUrl.appendingPathComponent(snapshotFileName)
        do {
          try data.write(to: fileUrl, options: [.atomic])
          fileWritten = true
        } catch {
          print("TalibIlm: Failed writing shared widget snapshot file (\(groupId)): \(error.localizedDescription)")
        }
      }

      if let defaults = UserDefaults(suiteName: groupId) {
        if let jsonStr = jsonString {
          defaults.set(jsonStr, forKey: "prayer_data_json")
        }
        if let prefsMap = prefsMap {
          for (key, value) in prefsMap {
            if value is NSNull {
              defaults.removeObject(forKey: key)
            } else {
              defaults.set(value, forKey: key)
            }
          }
        }
        defaults.synchronize()
      }
    }

    if let jsonStr = jsonString, let data = jsonStr.data(using: .utf8) {
      for kcGroup in discoverKeychainAccessGroups() {
        if testKeychainWrite(data: data, accessGroup: kcGroup) {
          keychainWritten = true
          if activeKcGroup == nil {
            activeKcGroup = kcGroup
          }
        }
      }
    }

    #if canImport(WidgetKit)
    if #available(iOS 14.0, *) {
      WidgetCenter.shared.reloadTimelines(ofKind: "TalibIlmWidgets")
      WidgetCenter.shared.reloadAllTimelines()
    }
    #endif

    let activeGroup = accessible.first?.groupId
    let anySyncOk = (activeGroup != nil && fileWritten) || keychainWritten
    return [
      "ok": anySyncOk,
      "activeAppGroup": activeGroup.map { $0 as Any } ?? NSNull(),
      "containerAccessible": activeGroup != nil,
      "keychainAccessible": keychainWritten,
      "activeKeychainGroup": activeKcGroup.map { $0 as Any } ?? NSNull(),
      "fileWritten": fileWritten
    ]
  }

  @available(iOS 10.0, *)
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .list, .sound, .badge])
    } else {
      completionHandler([.alert, .sound, .badge])
    }
  }

  override func applicationWillTerminate(_ application: UIApplication) {
    compassHandler?.dispose()
    super.applicationWillTerminate(application)
  }
}

/// Lifecycle-safe native iOS Qibla compass bridge using CoreLocation + CoreMotion.
///
/// Only runs sensors while Flutter listens on the EventChannel (zero idle battery drain),
/// emits True North when Location permission is granted or Magnetic North when denied so
/// Dart converts it via WMM-2025, reports `-1` accuracy instead of hanging when uncalibrated,
/// and surfaces live pitch/roll/tilt & calibrated magnetic field strength (|B| in uT).
private final class TalibIlmCompassHandler: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let locationManager = CLLocationManager()
  private let motionManager = CMMotionManager()
  private var eventSink: FlutterEventSink?
  private var lastEmitTimestamp: CFTimeInterval = 0
  private var isListening = false

  override init() {
    super.init()
    locationManager.delegate = self
    locationManager.headingFilter = 0.2
  }

  deinit {
    dispose()
  }

  func dispose() {
    stopSensors()
    eventSink = nil
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    stopSensors()
    eventSink = events
    isListening = true
    lastEmitTimestamp = 0

    guard CLLocationManager.headingAvailable() else {
      DispatchQueue.main.async { [weak self] in
        self?.eventSink?(["available": false])
      }
      return nil
    }

    syncHeadingOrientation()
    locationManager.startUpdatingHeading()

    if motionManager.isDeviceMotionAvailable {
      motionManager.deviceMotionUpdateInterval = 1.0 / 30.0
      let frames = CMMotionManager.availableAttitudeReferenceFrames()
      if frames.contains(.xMagneticNorthZVertical) {
        motionManager.startDeviceMotionUpdates(using: .xMagneticNorthZVertical)
      } else {
        motionManager.startDeviceMotionUpdates()
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    stopSensors()
    return nil
  }

  private func stopSensors() {
    if isListening {
      isListening = false
      locationManager.stopUpdatingHeading()
      if motionManager.isDeviceMotionActive {
        motionManager.stopDeviceMotionUpdates()
      }
    }
  }

  private func syncHeadingOrientation() {
    let uiOrientation: UIInterfaceOrientation
    if #available(iOS 13.0, *),
       let windowScene = UIApplication.shared.connectedScenes
         .compactMap({ $0 as? UIWindowScene })
         .first(where: { $0.activationState == .foregroundActive }) ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
      uiOrientation = windowScene.interfaceOrientation
    } else {
      uiOrientation = UIApplication.shared.statusBarOrientation
    }

    switch uiOrientation {
    case .portraitUpsideDown:
      locationManager.headingOrientation = .portraitUpsideDown
    case .landscapeLeft:
      locationManager.headingOrientation = .landscapeRight
    case .landscapeRight:
      locationManager.headingOrientation = .landscapeLeft
    default:
      locationManager.headingOrientation = .portrait
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    guard isListening, let sink = eventSink else { return }

    let now = CACurrentMediaTime()
    if (now - lastEmitTimestamp) < 0.032 { return }
    lastEmitTimestamp = now

    syncHeadingOrientation()

    let useTrueNorth = newHeading.trueHeading >= 0 && newHeading.trueHeading.isFinite
    let rawHeading = useTrueNorth ? newHeading.trueHeading : newHeading.magneticHeading
    guard rawHeading >= 0 && rawHeading.isFinite else { return }

    let accuracyDeg: Double = newHeading.headingAccuracy >= 0 && newHeading.headingAccuracy.isFinite
      ? newHeading.headingAccuracy
      : -1.0

    var pitchDeg = 0.0
    var rollDeg = 0.0
    var tiltDeg = 0.0
    var fieldStrengthUt: Double? = nil

    if let motion = motionManager.deviceMotion {
      let radToDeg = 180.0 / Double.pi
      pitchDeg = motion.attitude.pitch * radToDeg
      rollDeg = motion.attitude.roll * radToDeg
      let absGz = min(1.0, max(-1.0, abs(motion.gravity.z)))
      tiltDeg = acos(absGz) * radToDeg
      if motion.magneticField.accuracy != .uncalibrated {
        let mf = motion.magneticField.field
        let mag = sqrt(mf.x * mf.x + mf.y * mf.y + mf.z * mf.z)
        if mag.isFinite && mag > 0 {
          fieldStrengthUt = mag
        }
      }
    }

    var payload: [String: Any] = [
      "available": true,
      "magneticHeading": rawHeading,
      "isTrueNorth": useTrueNorth,
      "accuracyDeg": accuracyDeg,
      "pitchDeg": pitchDeg,
      "rollDeg": rollDeg,
      "tiltDeg": tiltDeg,
      "source": "native_ios",
    ]
    if let fieldUt = fieldStrengthUt {
      payload["fieldStrengthUt"] = fieldUt
    }

    DispatchQueue.main.async { [weak self] in
      guard let self = self, self.isListening else { return }
      sink(payload)
    }
  }

  func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
    // We render an integrated non-blocking Figure-8 calibration modal & status pill inside QiblaPage.
    return false
  }
}
