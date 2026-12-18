import CoreGraphics
import Darwin
import Foundation

struct DisplayActionRequest: Equatable {
    var display: EvaluatedDisplayKey
    var action: DisplayAction
}

struct DisplayPolicySnapshotFingerprint: Equatable {
    var value: String

    init(snapshot: ObservedDisplaySnapshot) {
        value = snapshot.displays.map { display in
            let identity = display.stableIdentity.map {
                "\($0.family.vendorID):\($0.family.modelID):\($0.serialNumber)"
            } ?? "none"
            return [
                String(display.runtimeID ?? 0),
                identity,
                "\(display.family.vendorID):\(display.family.modelID)",
                display.state.rawValue,
                display.isBuiltIn ? "builtin" : "external",
                display.isMain ? "main" : "secondary"
            ].joined(separator: ":")
        }.sorted().joined(separator: "|")
    }
}

struct DisplayActionResult: Equatable {
    var request: DisplayActionRequest
    var succeeded: Bool
    var wasIdempotent: Bool
    var errorDescription: String?
}

struct DisplayTransactionOutcome: Equatable {
    var before: ObservedDisplaySnapshot
    var after: ObservedDisplaySnapshot
    var results: [DisplayActionResult]
    var transactionWasCommitted: Bool
    var requiresReevaluation: Bool = false

    init(
        before: ObservedDisplaySnapshot,
        after: ObservedDisplaySnapshot,
        results: [DisplayActionResult],
        transactionWasCommitted: Bool,
        requiresReevaluation: Bool = false
    ) {
        self.before = before
        self.after = after
        self.results = results
        self.transactionWasCommitted = transactionWasCommitted
        self.requiresReevaluation = requiresReevaluation
    }
}

protocol DisplayRuntimeAdapting: AnyObject {
    func observe(configuration: AppConfiguration, runtimeState: RuntimeState) throws -> ObservedDisplaySnapshot
    func apply(
        requests: [DisplayActionRequest],
        expectedFingerprint: DisplayPolicySnapshotFingerprint,
        configuration: AppConfiguration,
        runtimeState: RuntimeState,
        didCommit: () throws -> Void
    ) throws -> DisplayTransactionOutcome
}

enum DisplayActionAdapterError: Error, LocalizedError {
    case privateAPIUnavailable
    case beginConfiguration(Int32)
    case configureDisplay(runtimeID: UInt32, code: Int32)
    case completeConfiguration(Int32)
    case committedOutcomeUnknown(String)

    var errorDescription: String? {
        switch self {
        case .privateAPIUnavailable:
            return "CGSConfigureDisplayEnabled is unavailable on this macOS release."
        case .beginConfiguration(let code):
            return "CGBeginDisplayConfiguration failed with CoreGraphics error \(code)."
        case .configureDisplay(let runtimeID, let code):
            return "CGSConfigureDisplayEnabled failed for runtime display \(runtimeID) with error \(code)."
        case .completeConfiguration(let code):
            return "CGCompleteDisplayConfiguration failed with CoreGraphics error \(code)."
        case .committedOutcomeUnknown(let message):
            return "The display transaction committed but its final state is uncertain: \(message)"
        }
    }
}

// CADisplayMode describes the physical signal, not the scaled CoreGraphics desktop.
struct DisplayColorMode: Hashable {
    let width: Int
    let height: Int
    let refreshMilliHz: Int
    let bitDepth: Int
    let encoding: String
    let dynamicRange: String
    var isVirtual = false
    var isVRR = false

    var preference: ColorPreference {
        ColorPreference(bitDepth: bitDepth, encoding: encoding, dynamicRange: dynamicRange)
    }

    func hasSameTiming(as other: Self) -> Bool {
        width == other.width && height == other.height && refreshMilliHz == other.refreshMilliHz
            && isVirtual == other.isVirtual && isVRR == other.isVRR
    }
}

struct DisplayColorModes {
    let current: DisplayColorMode
    let options: [DisplayColorMode]

    init(current: DisplayColorMode, available: [DisplayColorMode]) {
        self.current = current
        var seen = Set<DisplayColorMode>()
        var choices = available.filter { $0.hasSameTiming(as: current) && seen.insert($0).inserted }
        if !seen.contains(current) { choices.insert(current, at: 0) }
        options = choices
    }

    func preferredMode(for preference: ColorPreference) -> DisplayColorMode? {
        if let exact = options.first(where: { preference.matches($0.preference) }) { return exact }
        guard preference.allowsFallback else { return nil }
        for encoding in ["RGBFullRange", "YCbCr444LimitedRange"] {
            if let fallback = options.first(where: {
                $0.dynamicRange == "SDR" && $0.bitDepth == 8 && $0.encoding == encoding
            }) { return fallback }
        }
        return nil
    }
}

enum DisplayColorModeError: LocalizedError {
    case unavailable, stale, busy, unconfirmed, locked, ambiguous
    case listUnavailable, displayMissing, currentMissing, invalidSignal, timingChanged

    var canRefresh: Bool {
        switch self {
        case .listUnavailable, .displayMissing, .currentMissing, .invalidSignal, .timingChanged: return true
        default: return false
        }
    }

    var errorDescription: String? {
        switch self {
        case .unavailable: return "当前系统不支持读取色彩信号。"
        case .listUnavailable: return "暂时无法获取色彩显示器列表。"
        case .displayMissing: return "尚未匹配到这台显示器的色彩信号。"
        case .currentMissing: return "正在等待显示器报告当前色彩模式。"
        case .invalidSignal: return "当前色彩信号参数不完整。"
        case .timingChanged: return "正在等待色彩信号与刷新率同步。"
        case .locked: return "请先取消色彩模式锁定，再选择其他模式。"
        case .ambiguous: return "无法唯一识别这台显示器，不能自动恢复色彩模式。"
        case .stale: return "显示器或可用色彩模式已变化，请刷新后重新选择。"
        case .busy: return "正在确认上一次色彩模式切换，请稍后再试。"
        case .unconfirmed: return "未能确认所选色彩模式已生效，请检查当前模式和显示器连接。"
        }
    }
}

// A session lives only for one query or submission. Never keep native mode objects in UI commands.
struct DisplayColorModeSession {
    let modes: DisplayColorModes
    let select: (DisplayColorMode) throws -> Void
}

protocol DisplayColorModeProviding {
    func colorModeSession(for key: EvaluatedDisplayKey) throws -> DisplayColorModeSession
}

extension CoreGraphicsDisplayAdapter: DisplayColorModeProviding {
    // Invalidate the list after topology changes without updating healthy links.
    static func refreshColorDisplays() {
        let update = NSSelectorFromString("updateDisplays")
        guard let type = NSClassFromString("CADisplay") as? NSObject.Type, type.responds(to: update) else { return }
        _ = type.perform(update)
    }

    func colorModeSession(for key: EvaluatedDisplayKey) throws -> DisplayColorModeSession {
        try Self.colorModeSession(for: key, refreshRate: CGDisplayCopyDisplayMode(key.runtimeID)?.refreshRate) { retry in
            if retry { Self.refreshColorDisplays() }
            let list = NSSelectorFromString("displays")
            guard let type = NSClassFromString("CADisplay") as? NSObject.Type, type.responds(to: list) else {
                throw DisplayColorModeError.unavailable
            }
            guard let displays = type.perform(list)?.takeUnretainedValue() as? [NSObject] else {
                throw DisplayColorModeError.listUnavailable
            }
            return displays
        }
    }

    static func colorModeSession(
        for key: EvaluatedDisplayKey, refreshRate: Double?, loadDisplays: (Bool) throws -> [NSObject]
    ) throws -> DisplayColorModeSession {
        do {
            return try readColorSession(for: key, in: loadDisplays(false), refreshRate: refreshRate, retry: false)
        } catch let error as DisplayColorModeError where error.canRefresh {
            let displays = try loadDisplays(true)
            // updateDisplays can reuse objects whose attributes and modes still describe
            // the previous connection. Refresh by ID before attempting identity matching.
            let update = NSSelectorFromString("update")
            for display in displays where (display.displayValue("displayId") as? NSNumber)?.uint32Value == key.runtimeID
                && display.responds(to: update) {
                _ = display.perform(update)
            }
            return try readColorSession(for: key, in: displays, refreshRate: refreshRate, retry: true)
        }
    }

    // A runtime ID can move from one monitor to another during a multi-screen reconnect.
    // Never use a conflicting ID, or guess by product name / model alone.
    static func colorDisplay(for key: EvaluatedDisplayKey, in displays: [NSObject]) throws -> NSObject {
        // CADisplay can retain old connectors with the same hardware identity. Only
        // ties at the strongest matching level are ambiguous, regardless of list order.
        enum Match: Int { case runtimeID, identity, both }
        var best: (display: NSObject, match: Match)?
        var ambiguous = false
        for display in displays {
            let sameID = (display.displayValue("displayId") as? NSNumber)?.uint32Value == key.runtimeID
            var sameIdentity = false
            if let attributes = display.displayValue("externalDisplayAttributes") as? NSObject {
                let vendor = (attributes.displayValue("manufacturerID") as? NSNumber)?.uint32Value ?? 0
                let model = (attributes.displayValue("productID") as? NSNumber)?.uint32Value ?? 0
                let serial = (attributes.displayValue("serialNumber") as? NSNumber)?.uint32Value ?? 0
                guard vendor == 0 || vendor == key.family.vendorID,
                      model == 0 || model == key.family.modelID else { continue }
                if let identity = key.stableIdentity, identity.isReliable, serial != 0 {
                    guard serial == identity.serialNumber else { continue }
                    sameIdentity = vendor != 0 && model != 0
                }
            }
            guard sameID || sameIdentity else { continue }
            let match: Match = sameIdentity ? (sameID ? .both : .identity) : .runtimeID
            if let best, best.match.rawValue >= match.rawValue {
                if best.match == match && best.display !== display { ambiguous = true }
                continue
            }
            best = (display, match)
            ambiguous = false
        }
        guard let best else { throw DisplayColorModeError.displayMissing }
        guard !ambiguous else { throw DisplayColorModeError.ambiguous }
        return best.display
    }

    private static func readColorSession(
        for key: EvaluatedDisplayKey, in displays: [NSObject], refreshRate: Double?, retry: Bool
    ) throws -> DisplayColorModeSession {
        let setter = NSSelectorFromString("setCurrentMode:")
        let display = try colorDisplay(for: key, in: displays)
        // Two equally timed screens can swap IDs without tripping the timing check.
        // Give the current connector a chance to refresh before using identity alone.
        if !retry, (display.displayValue("displayId") as? NSNumber)?.uint32Value != key.runtimeID {
            throw DisplayColorModeError.displayMissing
        }
        guard let active = display.displayValue("currentMode") as? NSObject else {
            throw DisplayColorModeError.currentMissing
        }
        guard let current = signalMode(active) else { throw DisplayColorModeError.invalidSignal }
        if !current.isVRR, let rate = refreshRate, rate > 0,
           abs(rate * 1000 - Double(current.refreshMilliHz)) > 10 {
            throw DisplayColorModeError.timingChanged
        }

        var objects: [DisplayColorMode: NSObject] = [:]
        var available: [DisplayColorMode] = []
        if display.responds(to: setter), let modes = display.displayValue("availableModes") as? [NSObject] {
            for object in modes {
                guard let mode = Self.signalMode(object, matching: current), objects[mode] == nil else { continue }
                objects[mode] = object
                available.append(mode)
            }
        }
        return DisplayColorModeSession(modes: DisplayColorModes(current: current, available: available)) { mode in
            guard let object = objects[mode], CGDisplayIsActive(key.runtimeID) != 0,
                  CGDisplayVendorNumber(key.runtimeID) == key.family.vendorID,
                  CGDisplayModelNumber(key.runtimeID) == key.family.modelID,
                  key.stableIdentity.map({ $0.serialNumber == CGDisplaySerialNumber(key.runtimeID) }) ?? true,
                  let latest = display.displayValue("currentMode") as? NSObject,
                  signalMode(latest) == current else { throw DisplayColorModeError.stale }
            _ = display.perform(setter, with: object)
        }
    }

    private static func signalMode(_ object: NSObject, matching current: DisplayColorMode? = nil) -> DisplayColorMode? {
        guard let width = object.displayValue("width") as? Int, width > 0,
              let height = object.displayValue("height") as? Int, height > 0,
              let rate = object.displayValue("refreshRate") as? Double, rate.isFinite, rate >= 0,
              let milliHz = Int(exactly: (rate * 1000).rounded()) else { return nil }
        if let current, width != current.width || height != current.height || milliHz != current.refreshMilliHz {
            return nil
        }
        guard let depth = object.displayValue("bitDepth") as? Int, depth > 0,
              let encoding = object.displayValue("colorMode") as? String, !encoding.isEmpty,
              let range = object.displayValue("hdrMode") as? String, !range.isEmpty else { return nil }
        return DisplayColorMode(width: width, height: height, refreshMilliHz: milliHz, bitDepth: depth,
                                encoding: encoding, dynamicRange: range,
                                isVirtual: object.displayValue("isVirtual") as? Bool ?? false,
                                isVRR: object.displayValue("isVRR") as? Bool ?? false)
    }
}

private extension NSObject {
    func displayValue(_ key: String) -> Any? {
        responds(to: NSSelectorFromString(key)) ? value(forKey: key) : nil
    }
}

struct DisplayGeometry: Equatable {
    let current: DisplayModeOption
    let modes: [DisplayModeOption]
    let rotationDegrees: Double
    let supportsRotation: Bool

    init(
        current: DisplayModeOption,
        modes: [DisplayModeOption],
        rotationDegrees: Double,
        supportsRotation: Bool
    ) {
        self.current = current
        var seen = Set<DisplayModeOption>()
        var unique = modes.filter { seen.insert($0).inserted }
        if !seen.contains(current) { unique.insert(current, at: 0) }
        self.modes = unique
        self.rotationDegrees = rotationDegrees
        self.supportsRotation = supportsRotation
    }

    var resolutionOptions: [DisplayModePreference] {
        var seen = Set<DisplayModePreference>()
        var result: [DisplayModePreference] = []
        for option in modes {
            let preference = option.preference
            if seen.insert(preference).inserted { result.append(preference) }
        }
        return result
    }

    func refreshRateOptions(for preference: DisplayModePreference) -> [Double] {
        var seen = Set<Int>()
        var result: [Double] = []
        for option in modes where preference.matches(option) {
            if seen.insert(option.refreshMilliHz).inserted { result.append(option.refreshRate) }
        }
        return result.sorted(by: >)
    }

    func mode(
        for preference: DisplayModePreference,
        refreshRate: Double? = nil,
        preferredRefreshRate: Double? = nil
    ) -> DisplayModeOption? {
        let candidates = modes.filter { preference.matches($0) }
        if let refreshRate, let exact = candidates.first(where: { $0.refreshMatches(refreshRate) }) {
            return exact
        }
        if let preferredRefreshRate,
           let preferred = candidates.first(where: { $0.refreshMatches(preferredRefreshRate) }) {
            return preferred
        }
        return candidates.first
    }
}

enum DisplayGeometryError: LocalizedError {
    case unavailable
    case stale
    case busy
    case unconfirmed
    case modeLocked
    case refreshRateLocked
    case rotationLocked
    case ambiguous
    case rotationUnavailable
    case configurationFailed(Int32)
    case rotationFailed(Int32)

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "macOS 未提供可用的显示模式控制。"
        case .stale:
            return "显示器、可用模式或旋转方向已变化，请刷新后重新选择。"
        case .busy:
            return "正在确认上一次显示设置变更，请稍后再试。"
        case .unconfirmed:
            return "未能确认显示模式、刷新率或旋转已生效，请检查当前显示器状态。"
        case .modeLocked:
            return "请先取消显示模式锁定，再选择其他分辨率。"
        case .refreshRateLocked:
            return "请先取消刷新率锁定，再选择其他刷新率。"
        case .rotationLocked:
            return "请先取消旋转锁定，再选择其他旋转方向。"
        case .ambiguous:
            return "无法唯一识别这台显示器，不能自动恢复显示模式、刷新率或旋转。"
        case .rotationUnavailable:
            return "此 macOS 版本未提供可用的旋转控制。"
        case .configurationFailed(let code):
            return "显示模式变更失败（CoreGraphics 错误 \(code)）。"
        case .rotationFailed(let code):
            return "旋转变更失败（SkyLight 错误 \(code)）。"
        }
    }
}

struct DisplayGeometrySession {
    let geometry: DisplayGeometry
    let selectMode: (DisplayModeOption) throws -> Void
    let selectRotation: (Double) throws -> Void
}

protocol DisplayModeProviding {
    func displayModeSession(for runtimeID: UInt32) throws -> DisplayGeometrySession
}

private typealias SLSSetDisplayRotationFunction = @convention(c) (CGDirectDisplayID, Int32) -> Int32

private let slsSetDisplayRotation: SLSSetDisplayRotationFunction? = {
    guard let framework = dlopen(
        "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight",
        RTLD_LAZY
    ), let symbol = dlsym(framework, "SLSSetDisplayRotation") else { return nil }
    return unsafeBitCast(symbol, to: SLSSetDisplayRotationFunction.self)
}()

extension CoreGraphicsDisplayAdapter: DisplayModeProviding {
    func displayModeSession(for runtimeID: UInt32) throws -> DisplayGeometrySession {
        let displayID = CGDirectDisplayID(runtimeID)
        guard let currentObject = CGDisplayCopyDisplayMode(displayID),
              let current = Self.modeOption(currentObject) else {
            throw DisplayGeometryError.unavailable
        }
        // On external displays macOS normally returns only the 1x modes. Asking
        // WindowServer for duplicate low-resolution variants exposes the HiDPI
        // modes (including the current 2x mode), so the picker can offer more
        // than the single mode active at enumeration time.
        let modeOptions: CFDictionary = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
        let rawModes = (CGDisplayCopyAllDisplayModes(displayID, modeOptions) as? [CGDisplayMode]) ?? []
        var objects: [DisplayModeOption: CGDisplayMode] = [:]
        var options: [DisplayModeOption] = []
        for object in rawModes where object.isUsableForDesktopGUI() {
            guard let option = Self.modeOption(object), objects[option] == nil else { continue }
            objects[option] = object
            options.append(option)
        }
        if objects[current] == nil {
            objects[current] = currentObject
            options.insert(current, at: 0)
        }
        let geometry = DisplayGeometry(
            current: current,
            modes: options,
            rotationDegrees: CGDisplayRotation(displayID),
            supportsRotation: slsSetDisplayRotation != nil
        )
        return DisplayGeometrySession(
            geometry: geometry,
            selectMode: { option in
                guard let object = objects[option] else { throw DisplayGeometryError.stale }
                var configuration: CGDisplayConfigRef?
                let started = CGBeginDisplayConfiguration(&configuration)
                guard started == .success, let configuration else {
                    throw DisplayGeometryError.configurationFailed(started.rawValue)
                }
                let configured = CGConfigureDisplayWithDisplayMode(configuration, displayID, object, nil)
                guard configured == .success else {
                    CGCancelDisplayConfiguration(configuration)
                    throw DisplayGeometryError.configurationFailed(configured.rawValue)
                }
                let completed = CGCompleteDisplayConfiguration(configuration, .permanently)
                guard completed == .success else {
                    throw DisplayGeometryError.configurationFailed(completed.rawValue)
                }
            },
            selectRotation: { degrees in
                guard let rotate = slsSetDisplayRotation else { throw DisplayGeometryError.rotationUnavailable }
                let status = rotate(displayID, Int32(degrees.rounded()))
                guard status == 0 else { throw DisplayGeometryError.rotationFailed(status) }
            }
        )
    }

    private static func modeOption(_ object: CGDisplayMode) -> DisplayModeOption? {
        let logicalWidth = object.width
        let logicalHeight = object.height
        let pixelWidth = object.pixelWidth
        let pixelHeight = object.pixelHeight
        guard logicalWidth > 0, logicalHeight > 0, pixelWidth > 0, pixelHeight > 0 else { return nil }
        let rate = object.refreshRate
        let milliHz = rate.isFinite && rate >= 0 ? Int((rate * 1000).rounded()) : 0
        return DisplayModeOption(
            logicalWidth: logicalWidth,
            logicalHeight: logicalHeight,
            pixelWidth: pixelWidth,
            pixelHeight: pixelHeight,
            refreshMilliHz: max(0, milliHz)
        )
    }
}

private typealias CGSConfigureDisplayEnabledFunction = @convention(c) (
    CGDisplayConfigRef,
    CGDirectDisplayID,
    Bool
) -> Int32

final class CoreGraphicsDisplayAdapter: DisplayRuntimeAdapting {
    private let inventory: DisplayInventoryProviding
    private let configureDisplayEnabled: CGSConfigureDisplayEnabledFunction
    private let observationAttempts: Int
    private let observationDelay: TimeInterval
    private let sleep: (TimeInterval) -> Void
    private let lock = NSLock()

    init(
        inventory: DisplayInventoryProviding = CoreGraphicsDisplayInventory(),
        observationAttempts: Int = 8,
        observationDelay: TimeInterval = 0.25,
        sleep: @escaping (TimeInterval) -> Void = { Thread.sleep(forTimeInterval: $0) }
    ) throws {
        self.inventory = inventory
        self.observationAttempts = max(1, observationAttempts)
        self.observationDelay = max(0, observationDelay)
        self.sleep = sleep

        guard let framework = dlopen(
            "/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics",
            RTLD_LAZY
        ), let symbol = dlsym(framework, "CGSConfigureDisplayEnabled") else {
            throw DisplayActionAdapterError.privateAPIUnavailable
        }
        configureDisplayEnabled = unsafeBitCast(symbol, to: CGSConfigureDisplayEnabledFunction.self)
    }

    func observe(
        configuration: AppConfiguration,
        runtimeState: RuntimeState
    ) throws -> ObservedDisplaySnapshot {
        try inventory.snapshot(configuration: configuration, runtimeState: runtimeState)
    }

    func apply(
        requests: [DisplayActionRequest],
        expectedFingerprint: DisplayPolicySnapshotFingerprint,
        configuration: AppConfiguration,
        runtimeState: RuntimeState,
        didCommit: () throws -> Void
    ) throws -> DisplayTransactionOutcome {
        lock.lock()
        defer { lock.unlock() }

        let before = try observe(configuration: configuration, runtimeState: runtimeState)
        guard DisplayPolicySnapshotFingerprint(snapshot: before) == expectedFingerprint else {
            return DisplayTransactionOutcome(
                before: before,
                after: before,
                results: requests.map {
                    DisplayActionResult(
                        request: $0,
                        succeeded: false,
                        wasIdempotent: false,
                        errorDescription: "The policy snapshot changed before the transaction began."
                    )
                },
                transactionWasCommitted: false,
                requiresReevaluation: true
            )
        }
        guard !requests.isEmpty else {
            return DisplayTransactionOutcome(
                before: before,
                after: before,
                results: [],
                transactionWasCommitted: false
            )
        }

        var results: [DisplayActionResult] = []
        var actionable: [DisplayActionRequest] = []
        var seenRuntimeIDs = Set<UInt32>()

        for request in requests {
            guard request.action != .noAction else {
                results.append(failure(request, "A display transaction cannot contain no-action requests."))
                continue
            }
            guard request.display.runtimeID != 0 else {
                results.append(failure(request, "Runtime display ID 0 is never actionable."))
                continue
            }
            guard request.display.family.isValid else {
                results.append(failure(request, "A display with unknown vendor/model identity is not actionable."))
                continue
            }
            guard seenRuntimeIDs.insert(request.display.runtimeID).inserted else {
                results.append(failure(request, "A display may be configured only once per transaction."))
                continue
            }
            guard let current = before.displays.first(where: {
                $0.runtimeID == request.display.runtimeID
                    && $0.stableIdentity == request.display.stableIdentity
                    && $0.family == request.display.family
            }) else {
                results.append(failure(request, "The boot-scoped runtime display identity is stale."))
                continue
            }

            switch request.action {
            case .noAction:
                break
            case .enable:
                let explicitRecovery = runtimeState.pendingDisableDisplays.contains {
                    $0.phase == .committedUncertain
                        && $0.runtimeID == request.display.runtimeID
                        && $0.stableIdentity == request.display.stableIdentity
                        && $0.family == request.display.family
                } || runtimeState.pendingRecoveryDisplays.contains {
                    record($0, matches: request.display)
                }
                if explicitRecovery {
                    actionable.append(request)
                } else if current.state.isOnline {
                    results.append(success(request, idempotent: true))
                } else if current.state == .disabledByThisAppConnectionUnknown,
                          (runtimeState.appDisabledDisplays + runtimeState.pendingDisableDisplays.map(\.disabledRecord) + runtimeState.pendingRecoveryDisplays).contains(where: {
                              record($0, matches: request.display)
                          }) {
                    actionable.append(request)
                } else {
                    results.append(failure(request, "Only a current-boot app-disabled record may be enabled while not online."))
                }
            case .disable:
                if current.state == .disabledByThisAppConnectionUnknown {
                    results.append(success(request, idempotent: true))
                } else if current.state.isOnline {
                    actionable.append(request)
                } else {
                    results.append(failure(request, "A display must be online before it can be disabled."))
                }
            }
        }

        let activeRuntimeIDs = Set(before.displays.compactMap {
            $0.state.isActive ? $0.runtimeID : nil
        })
        let requestedActiveDisables = Set(actionable.compactMap {
            $0.action == .disable && activeRuntimeIDs.contains($0.display.runtimeID)
                ? $0.display.runtimeID
                : nil
        })
        if !activeRuntimeIDs.isEmpty && activeRuntimeIDs.subtracting(requestedActiveDisables).isEmpty {
            let unsafe = actionable.filter { $0.action == .disable }
            actionable.removeAll { $0.action == .disable }
            results.append(contentsOf: unsafe.map {
                failure($0, "The transaction would remove every active usable display.")
            })
        }

        guard !actionable.isEmpty else {
            return DisplayTransactionOutcome(
                before: before,
                after: before,
                results: orderedResults(results, requests: requests),
                transactionWasCommitted: false
            )
        }

        var configurationRef: CGDisplayConfigRef?
        let beginError = CGBeginDisplayConfiguration(&configurationRef)
        guard beginError == .success, let configurationRef else {
            throw DisplayActionAdapterError.beginConfiguration(beginError.rawValue)
        }

        for request in actionable {
            let enabled = request.action == .enable
            let code = configureDisplayEnabled(
                configurationRef,
                CGDirectDisplayID(request.display.runtimeID),
                enabled
            )
            guard code == 0 else {
                CGCancelDisplayConfiguration(configurationRef)
                let message = DisplayActionAdapterError.configureDisplay(
                    runtimeID: request.display.runtimeID,
                    code: code
                ).localizedDescription
                results.append(contentsOf: actionable.map { failure($0, message) })
                return DisplayTransactionOutcome(
                    before: before,
                    after: before,
                    results: orderedResults(results, requests: requests),
                    transactionWasCommitted: false
                )
            }
        }

        let completeError = CGCompleteDisplayConfiguration(configurationRef, .forSession)
        guard completeError == .success else {
            try? didCommit()
            throw DisplayActionAdapterError.committedOutcomeUnknown(
                "CGCompleteDisplayConfiguration returned \(completeError.rawValue)."
            )
        }
        do {
            try didCommit()
        } catch {
            throw DisplayActionAdapterError.committedOutcomeUnknown(error.localizedDescription)
        }

        let stableRecoveryEnableIDs: Set<UInt32> = Set(actionable.compactMap { request in
            guard request.action == .enable,
                  (runtimeState.appDisabledDisplays
                    + runtimeState.pendingDisableDisplays.map(\.disabledRecord)
                    + runtimeState.pendingRecoveryDisplays).contains(where: {
                      record($0, matches: request.display)
                  }) else { return nil }
            return request.display.runtimeID
        })
        var unstableRecoveryEnableIDs = Set<UInt32>()
        var after = before
        var pending = actionable
        do {
            for attempt in 0..<observationAttempts {
                after = try observe(configuration: configuration, runtimeState: runtimeState)
                for runtimeID in stableRecoveryEnableIDs where
                    after.displays.first(where: { $0.runtimeID == runtimeID })?.state.isOnline != true {
                    unstableRecoveryEnableIDs.insert(runtimeID)
                }
                pending = actionable.filter { request in
                    if stableRecoveryEnableIDs.contains(request.display.runtimeID) {
                        return unstableRecoveryEnableIDs.contains(request.display.runtimeID)
                            || attempt + 1 < observationAttempts
                            || !postcondition(request, in: after)
                    }
                    return !postcondition(request, in: after)
                }
                if pending.isEmpty { break }
                if attempt + 1 < observationAttempts { sleep(observationDelay) }
            }
        } catch {
            throw DisplayActionAdapterError.committedOutcomeUnknown(error.localizedDescription)
        }

        for request in actionable {
            if pending.contains(request) {
                results.append(failure(request, "The display did not reach the requested postcondition."))
            } else {
                results.append(success(request, idempotent: false))
            }
        }
        return DisplayTransactionOutcome(
            before: before,
            after: after,
            results: orderedResults(results, requests: requests),
            transactionWasCommitted: true
        )
    }

    private func postcondition(
        _ request: DisplayActionRequest,
        in snapshot: ObservedDisplaySnapshot
    ) -> Bool {
        let observed = snapshot.displays.first { $0.runtimeID == request.display.runtimeID }
        switch request.action {
        case .noAction:
            return true
        case .enable:
            return observed?.state.isOnline == true
        case .disable:
            return observed?.state.isOnline != true
        }
    }

    private func record(
        _ record: AppDisabledDisplayRecord,
        matches display: EvaluatedDisplayKey
    ) -> Bool {
        record.runtimeID == display.runtimeID
            && record.stableIdentity == display.stableIdentity
            && record.family == display.family
    }

    private func success(
        _ request: DisplayActionRequest,
        idempotent: Bool
    ) -> DisplayActionResult {
        DisplayActionResult(
            request: request,
            succeeded: true,
            wasIdempotent: idempotent,
            errorDescription: nil
        )
    }

    private func failure(
        _ request: DisplayActionRequest,
        _ message: String
    ) -> DisplayActionResult {
        DisplayActionResult(
            request: request,
            succeeded: false,
            wasIdempotent: false,
            errorDescription: message
        )
    }

    private func orderedResults(
        _ results: [DisplayActionResult],
        requests: [DisplayActionRequest]
    ) -> [DisplayActionResult] {
        requests.compactMap { request in results.first { $0.request == request } }
    }
}
