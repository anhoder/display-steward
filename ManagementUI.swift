import AppKit

let displayStewardAppName = "Display Steward"

enum InterfaceMetrics {
    static let space1: CGFloat = 4
    static let space2: CGFloat = 8
    static let space3: CGFloat = 12
    static let space4: CGFloat = 16
    static let space5: CGFloat = 24
    static let space6: CGFloat = 32
    static let menuMinimumWidth: CGFloat = 320
    static let settingsWindowSize = NSSize(width: 1160, height: 720)
    static let settingsContentWidth: CGFloat = 720
    static let profilesListWidth: CGFloat = 272
    static let rulesListWidth: CGFloat = 296
    static let displaysListWidth: CGFloat = 292
    static let controlWidth: CGFloat = 160
    static let compactControlWidth: CGFloat = 80
    static let editorMinimumWidth: CGFloat = 560
}

enum InterfaceColors {
    static let primaryText = NSColor.labelColor
    static let secondaryText = NSColor.secondaryLabelColor
    static let warning = NSColor.systemOrange
    static let destructive = NSColor.systemRed
    static let neutral = NSColor.systemGray
    static let selectionFill = NSColor.controlAccentColor.withAlphaComponent(0.14)
    static let selectionStroke = NSColor.controlAccentColor.withAlphaComponent(0.35)

    static func statusColor(_ tone: DisplayStatusTone) -> NSColor {
        switch tone {
        case .active: return .systemGreen
        case .online: return .systemBlue
        case .warning: return .systemOrange
        case .critical: return .systemRed
        case .historical: return .systemGray
        }
    }
}

final class StatusDotView: NSView {
    var tone: DisplayStatusTone { didSet { needsDisplay = true } }

    init(tone: DisplayStatusTone, diameter: CGFloat = 10, accessibilityLabel: String? = nil) {
        self.tone = tone
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        widthAnchor.constraint(equalToConstant: diameter).isActive = true
        heightAnchor.constraint(equalToConstant: diameter).isActive = true
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
        setAccessibilityLabel(accessibilityLabel ?? "状态")
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.backgroundColor = InterfaceColors.statusColor(tone).cgColor
        layer?.cornerRadius = bounds.height / 2
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

final class TagView: NSView {
    private let color: NSColor

    init(text: String, color: NSColor, fontSize: CGFloat = 10, weight: NSFont.Weight = .semibold) {
        self.color = color
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        layer?.masksToBounds = true
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: fontSize, weight: weight)
        label.textColor = color
        label.translatesAutoresizingMaskIntoConstraints = false
        label.setContentHuggingPriority(.required, for: .horizontal)
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 1.5),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -1.5)
        ])
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.backgroundColor = color.withAlphaComponent(0.16).cgColor
        layer?.cornerRadius = bounds.height / 2
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

private final class DisplayTableRowView: NSTableRowView {
    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func drawSelection(in dirtyRect: NSRect) {
        guard selectionHighlightStyle != .none else { return }
        let rect = bounds.insetBy(dx: 6, dy: 3)
        let path = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
        InterfaceColors.selectionFill.setFill()
        path.fill()
        if isEmphasized {
            InterfaceColors.selectionStroke.setStroke()
            path.lineWidth = 1
            path.stroke()
        }
    }
}

private func makeStatusTag(_ text: String, tone: DisplayStatusTone) -> TagView {
    TagView(text: text, color: InterfaceColors.statusColor(tone), fontSize: 11, weight: .medium)
}

private func makeDisplayIcon(for row: DisplayPresentationRow, size: CGFloat = 18) -> NSImageView {
    let symbol: String
    if row.isBuiltIn { symbol = "laptopcomputer" }
    else if row.isHistorical { symbol = "rectangle.dashed" }
    else { symbol = "display" }
    let configuration = NSImage.SymbolConfiguration(pointSize: size, weight: .regular)
    let image = NSImage(systemSymbolName: symbol, accessibilityDescription: row.kindName)?
        .withSymbolConfiguration(configuration) ?? NSImage()
    let imageView = NSImageView(image: image)
    imageView.translatesAutoresizingMaskIntoConstraints = false
    imageView.contentTintColor = row.isHistorical ? InterfaceColors.secondaryText : InterfaceColors.primaryText
    imageView.setContentHuggingPriority(.required, for: .horizontal)
    imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
    return imageView
}

private func makeSpacerView() -> NSView {
    let spacer = NSView()
    spacer.translatesAutoresizingMaskIntoConstraints = false
    spacer.setContentHuggingPriority(.init(1), for: .horizontal)
    spacer.setContentCompressionResistancePriority(.init(1), for: .horizontal)
    return spacer
}

private func makeSymbolImage(_ name: String, pointSize: CGFloat = 13, weight: NSFont.Weight = .medium) -> NSImage {
    let configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
    return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(configuration) ?? NSImage()
}

private func makeSymbolView(_ name: String, pointSize: CGFloat = 13, weight: NSFont.Weight = .medium, tint: NSColor = InterfaceColors.secondaryText) -> NSImageView {
    let imageView = NSImageView(image: makeSymbolImage(name, pointSize: pointSize, weight: weight))
    imageView.translatesAutoresizingMaskIntoConstraints = false
    imageView.contentTintColor = tint
    imageView.setContentHuggingPriority(.required, for: .horizontal)
    imageView.setContentCompressionResistancePriority(.required, for: .horizontal)
    return imageView
}

private func configureIconButton(
    _ button: NSButton,
    systemName: String,
    label: String,
    tint: NSColor? = nil
) {
    button.title = ""
    button.image = makeSymbolImage(systemName, pointSize: 14, weight: .medium)
    button.imagePosition = .imageOnly
    button.imageScaling = .scaleProportionallyDown
    button.isBordered = false
    button.toolTip = label
    button.setAccessibilityLabel(label)
    if let tint { button.contentTintColor = tint } else { button.contentTintColor = InterfaceColors.secondaryText }
    button.translatesAutoresizingMaskIntoConstraints = false
    button.widthAnchor.constraint(equalToConstant: 28).isActive = true
    button.heightAnchor.constraint(equalToConstant: 26).isActive = true
}

private func makeIconButton(
    systemName: String,
    label: String,
    target: AnyObject?,
    action: Selector?,
    tint: NSColor? = nil
) -> NSButton {
    let button = NSButton(image: makeSymbolImage(systemName, pointSize: 14, weight: .medium), target: target, action: action)
    configureIconButton(button, systemName: systemName, label: label, tint: tint)
    return button
}

private func makeTextIconButton(
    title: String,
    systemName: String? = nil,
    target: AnyObject?,
    action: Selector?,
    tint: NSColor? = nil,
    controlSize: NSControl.ControlSize = .regular
) -> NSButton {
    let button: NSButton
    if let systemName {
        button = NSButton(
            title: title,
            image: makeSymbolImage(systemName, pointSize: 12, weight: .medium),
            target: target,
            action: action
        )
        button.imagePosition = .imageLeading
    } else {
        button = NSButton(title: title, target: target, action: action)
    }
    button.bezelStyle = .rounded
    button.controlSize = controlSize
    if let tint { button.contentTintColor = tint }
    button.translatesAutoresizingMaskIntoConstraints = false
    return button
}

func makeDetailCard(title: String, systemImage: String? = nil, subtitle: String? = nil) -> (NSBox, NSStackView) {
    let card = NSBox()
    card.boxType = .custom
    card.borderWidth = 1
    card.cornerRadius = 10
    card.fillColor = .controlBackgroundColor
    card.borderColor = .separatorColor
    card.titlePosition = .noTitle
    card.contentViewMargins = NSSize(width: InterfaceMetrics.space4, height: InterfaceMetrics.space4)
    let content = NSStackView()
    content.orientation = .vertical
    content.alignment = .leading
    content.spacing = InterfaceMetrics.space2
    let header = NSStackView()
    header.orientation = .horizontal
    header.alignment = .centerY
    header.spacing = InterfaceMetrics.space2
    if let systemImage {
        header.addArrangedSubview(makeSymbolView(systemImage, pointSize: 13, weight: .semibold, tint: .controlAccentColor))
    }
    header.addArrangedSubview(makeLabel(title, style: .section))
    content.addArrangedSubview(header)
    if let subtitle {
        let label = makeLabel(subtitle, style: .secondary)
        label.maximumNumberOfLines = 3
        content.addArrangedSubview(label)
    }
    card.contentView = content
    return (card, content)
}

class ColoredSwitch: NSControl {
    var onTintColor: NSColor = .controlAccentColor
    var state: NSControl.StateValue = .off {
        didSet {
            needsDisplay = true
            updateAccessibilityValue()
        }
    }
    private var isPressed = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        setAccessibilityRole(.checkBox)
        updateAccessibilityValue()
    }

    private func updateAccessibilityValue() {
        setAccessibilityValue(NSNumber(value: state == .on ? 1 : 0))
    }

    override var intrinsicContentSize: NSSize {
        controlSize == .small ? NSSize(width: 34, height: 20) : NSSize(width: 44, height: 24)
    }

    override var isEnabled: Bool {
        didSet {
            needsDisplay = true
            updateAccessibilityValue()
        }
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func resetCursorRects() {
        super.resetCursorRects()
        guard isEnabled else { return }
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        isPressed = true
        needsDisplay = true
        state = state == .on ? .off : .on
        isPressed = false
        needsDisplay = true
        if let action { sendAction(action, to: target) }
    }

    override func performClick(_ sender: Any?) {
        guard isEnabled else { return }
        state = state == .on ? .off : .on
        if let action { sendAction(action, to: target) }
    }

    override func draw(_ dirtyRect: NSRect) {
        let isOn = state == .on
        let pillRect = bounds.insetBy(dx: 0.5, dy: 1.5)
        let cornerRadius = pillRect.height / 2
        let trackPath = NSBezierPath(roundedRect: pillRect, xRadius: cornerRadius, yRadius: cornerRadius)

        let trackColor: NSColor
        if isOn {
            let base = isPressed ? onTintColor.blended(withFraction: 0.15, of: .black) ?? onTintColor : onTintColor
            trackColor = base.withAlphaComponent(isEnabled ? 1 : 0.4)
        } else {
            trackColor = NSColor.labelColor.withAlphaComponent(isEnabled ? (isPressed ? 0.36 : 0.26) : 0.12)
        }
        trackColor.setFill()
        trackPath.fill()

        let knobInset: CGFloat = 2
        let knobDiameter = pillRect.height - knobInset * 2
        let knobX = isOn
            ? pillRect.maxX - knobInset - knobDiameter
            : pillRect.minX + knobInset
        let knobRect = NSRect(x: knobX, y: pillRect.minY + knobInset, width: knobDiameter, height: knobDiameter)
        let knobPath = NSBezierPath(ovalIn: knobRect)
        NSColor.white.withAlphaComponent(isEnabled ? 1 : 0.7).setFill()
        knobPath.fill()
    }
}

final class DisplayMenuSwitch: ColoredSwitch {
    var rowID: String?
    var expectedTarget: DisplayTarget?
    var expectedAction: DisplayAction?
}

private final class MenuHeaderView: NSView {
    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: .pointingHand)
    }
}

func makeDisplayMenuHeader(
    row: DisplayPresentationRow,
    switchTarget: AnyObject?,
    switchAction: Selector?
) -> NSView {
    let container = MenuHeaderView(frame: NSRect(x: 0, y: 0, width: InterfaceMetrics.menuMinimumWidth, height: 46))
    container.autoresizingMask = [.width]
    let stack = NSStackView()
    stack.orientation = .horizontal
    stack.alignment = .centerY
    stack.spacing = InterfaceMetrics.space2
    stack.edgeInsets = NSEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
    stack.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(stack)
    NSLayoutConstraint.activate([
        stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
        stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
        stack.topAnchor.constraint(equalTo: container.topAnchor),
        stack.bottomAnchor.constraint(equalTo: container.bottomAnchor)
    ])

    let dot = StatusDotView(tone: row.statusTone, diameter: 10, accessibilityLabel: "\(row.title)：\(row.stateSummary)")
    let icon = makeDisplayIcon(for: row, size: 16)
    icon.setContentHuggingPriority(.defaultHigh, for: .horizontal)
    icon.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)
    icon.widthAnchor.constraint(equalToConstant: InterfaceMetrics.space5).isActive = true
    stack.addArrangedSubview(dot)
    stack.addArrangedSubview(icon)

    let titleLabel = makeLabel(row.title, style: .body)
    titleLabel.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
    titleLabel.maximumNumberOfLines = 1
    titleLabel.lineBreakMode = .byTruncatingTail
    titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    let titleRow = NSStackView(views: [titleLabel])
    titleRow.orientation = .horizontal
    titleRow.alignment = .centerY
    titleRow.spacing = InterfaceMetrics.space1
    if row.isMain {
        titleRow.addArrangedSubview(TagView(text: "主", color: .controlAccentColor, fontSize: 9))
    }
    if row.recoveryEvidence != nil {
        titleRow.addArrangedSubview(TagView(text: "可恢复", color: InterfaceColors.warning, fontSize: 9))
    }

    let statusText = [row.stateSummary, row.secondaryName].compactMap { $0 }.joined(separator: " · ")
    let statusLabel = makeLabel(statusText, style: .secondary)
    statusLabel.maximumNumberOfLines = 1
    statusLabel.lineBreakMode = .byTruncatingTail
    statusLabel.textColor = InterfaceColors.statusColor(row.statusTone)
    statusLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    let textStack = NSStackView(views: [titleRow, statusLabel])
    textStack.orientation = .vertical
    textStack.alignment = .leading
    textStack.spacing = 1
    textStack.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    stack.addArrangedSubview(textStack)
    stack.addArrangedSubview(makeSpacerView())

    if row.runtimeID != nil, !row.isHistorical {
        if let action = row.manualAction {
            let toggle = DisplayMenuSwitch()
            toggle.controlSize = .small
            toggle.setContentHuggingPriority(.required, for: .horizontal)
            toggle.setContentCompressionResistancePriority(.required, for: .horizontal)
            toggle.state = (row.state == .active || row.state == .online) ? .on : .off
            toggle.isEnabled = row.recoveryEvidence != .pendingConfirmation && switchTarget != nil && switchAction != nil
            toggle.rowID = row.id
            toggle.expectedTarget = row.target
            toggle.expectedAction = action
            toggle.target = switchTarget
            toggle.action = switchAction
            toggle.setAccessibilityLabel("\(row.manualActionTitle ?? "切换状态")：\(row.title)")
            stack.addArrangedSubview(toggle)
        } else {
            stack.addArrangedSubview(makeLabel("不可操作", style: .secondary))
        }
    }
    return container
}

private enum LabelStyle { case title, section, body, secondary }

private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

private final class FlippedStackView: NSStackView {
    override var isFlipped: Bool { true }
}

private func makeLabel(_ text: String, style: LabelStyle = .body) -> NSTextField {
    let label = NSTextField(wrappingLabelWithString: text)
    label.isSelectable = false
    label.isEditable = false
    switch style {
    case .title:
        label.font = .systemFont(ofSize: NSFont.systemFontSize + 6, weight: .semibold)
        label.textColor = InterfaceColors.primaryText
    case .section:
        label.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
        label.textColor = InterfaceColors.primaryText
    case .body:
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.textColor = InterfaceColors.primaryText
    case .secondary:
        label.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        label.textColor = InterfaceColors.secondaryText
    }
    return label
}

private func clearArrangedSubviews(_ stack: NSStackView) {
    for view in stack.arrangedSubviews {
        stack.removeArrangedSubview(view)
        view.removeFromSuperview()
    }
}

private func showPresentationError(_ error: Error, message: String = "操作未完成", in window: NSWindow?) {
    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = message
    alert.informativeText = PresentationText.error(error)
    if let window { alert.beginSheetModal(for: window, completionHandler: nil) } else { alert.runModal() }
}

func runDisplayRecoveryFlow(runtime: DisplayManagingRuntime, in window: NSWindow?) {
    var retryTargets: [DisplayRecoveryTarget]?
    while true {
        let plan: DisplayRecoveryPlan
        do {
            plan = try runtime.prepareDisplayRecovery(only: retryTargets)
        } catch {
            showPresentationError(error, message: "无法刷新可恢复显示器", in: window)
            return
        }
        guard !plan.isEmpty else { return }

        let confirmation = PresentationText.displayRecoveryConfirmation(plan)
        let confirmAlert = NSAlert()
        confirmAlert.alertStyle = .warning
        confirmAlert.messageText = confirmation.title
        confirmAlert.informativeText = [confirmation.explanation, confirmation.details]
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
        confirmAlert.addButton(withTitle: confirmation.confirmTitle)
        confirmAlert.addButton(withTitle: "取消")
        guard confirmAlert.runModal() == .alertFirstButtonReturn else { return }

        let result = runtime.restoreDisplays(plan)
        let presentation = PresentationText.displayRecoveryResult(result)
        let resultAlert = NSAlert()
        switch presentation.severity {
        case .normal: resultAlert.alertStyle = .informational
        case .warning: resultAlert.alertStyle = .warning
        case .critical: resultAlert.alertStyle = .critical
        }
        resultAlert.messageText = presentation.title
        resultAlert.informativeText = [presentation.explanation, presentation.details]
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
        if presentation.retryAvailable {
            resultAlert.addButton(withTitle: "重试仍需恢复的显示器")
            resultAlert.addButton(withTitle: "关闭")
            guard resultAlert.runModal() == .alertFirstButtonReturn else { return }
            retryTargets = result.unresolvedTargets
        } else {
            resultAlert.addButton(withTitle: "好")
            resultAlert.runModal()
            return
        }
    }
}

func installStandardMainMenu() {
    let mainMenu = NSMenu()

    let appMenuItem = NSMenuItem()
    mainMenu.addItem(appMenuItem)
    let appMenu = NSMenu(title: displayStewardAppName)
    appMenuItem.submenu = appMenu
    let quitItem = NSMenuItem(
        title: "退出 \(displayStewardAppName)",
        action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q"
    )
    quitItem.target = NSApp
    appMenu.addItem(quitItem)

    let editMenuItem = NSMenuItem()
    mainMenu.addItem(editMenuItem)
    let editMenu = NSMenu(title: "编辑")
    editMenuItem.submenu = editMenu
    editMenu.addItem(NSMenuItem(title: "撤销", action: Selector(("undo:")), keyEquivalent: "z"))
    let redoItem = NSMenuItem(title: "重做", action: Selector(("redo:")), keyEquivalent: "z")
    redoItem.keyEquivalentModifierMask = NSEvent.ModifierFlags([.command, .shift])
    editMenu.addItem(redoItem)
    editMenu.addItem(.separator())
    editMenu.addItem(NSMenuItem(title: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
    editMenu.addItem(NSMenuItem(title: "拷贝", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
    editMenu.addItem(NSMenuItem(title: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
    editMenu.addItem(NSMenuItem(title: "删除", action: #selector(NSText.delete(_:)), keyEquivalent: ""))
    editMenu.addItem(.separator())
    editMenu.addItem(NSMenuItem(title: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))

    NSApp.mainMenu = mainMenu
}

private enum ProfileTableEntry {
    case profile(DisplayProfile)
    case invalid(InvalidDisplayProfile)
}

private final class InvalidProfileButton: NSButton {
    var invalidProfile: InvalidDisplayProfile?
}

final class SettingsWindowController: NSWindowController, NSWindowDelegate, NSTableViewDataSource, NSTableViewDelegate {
    enum Detail: Equatable { case rules, displays }

    private let viewModel: SettingsSummaryViewModel
    let profileViewModel: ProfileManagementViewModel
    private let shortcutProvider: () -> KeyShortcut
    private let shortcutSetter: (KeyShortcut) -> Bool
    private let shortcutResetter: () -> Bool
    private let dirtyDraftResolutionProvider: (() -> ProfileDraftResolution)?
    private let rootController = NSViewController()
    private let profileSplit = NSSplitView()
    private let profileTable = NSTableView()
    private var profileEntries: [ProfileTableEntry] = []
    private var restoringProfileSelection = false
    private let contentContainer = NSView()
    private let summaryScroll = NSScrollView()
    private let summaryDocument = FlippedView()
    private let summaryStack = NSStackView()
    private let sectionTabs = NSSegmentedControl(labels: ["通用", "规则", "显示器"], trackingMode: .selectOne, target: nil, action: nil)
    private let pageHost = NSView()
    private let stateIcon = NSImageView()
    private let stateLabel = makeLabel("", style: .section)
    private let profileNameField = NSTextField(string: "")
    private let automaticCheckbox = NSButton(checkboxWithTitle: "启用", target: nil, action: nil)
    private let pauseButton = NSButton(image: makeSymbolImage("pause.fill", pointSize: 14, weight: .medium), target: nil, action: nil)
    private let pollingCheckbox = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let pollingIntervalField = NSTextField(string: "3")
    private let shortcutRecorder = ShortcutRecorderButton()
    private let resetShortcutButton = NSButton(image: makeSymbolImage("arrow.counterclockwise"), target: nil, action: nil)
    private let recoverySection = NSStackView()
    private let recoveryNoticeLabel = makeLabel("", style: .secondary)
    private let restoreAllButton = NSButton(title: PresentationText.restoreAllTitle, target: nil, action: nil)
    private let profileReloadNoticeLabel = makeLabel("", style: .secondary)
    private let deleteProfileButton = NSButton(image: makeSymbolImage("trash"), target: nil, action: nil)
    private let saveButton = NSButton(title: "保存", target: nil, action: nil)
    private let saveAndActivateButton = NSButton(title: "保存并激活", target: nil, action: nil)
    private let saveFooter = NSStackView()
    private let saveSeparator = NSBox()
    private let saveStateIcon = NSImageView()
    private let saveStateLabel = makeLabel("", style: .secondary)
    let rulesController: RulesPageViewController
    let displaysController: DisplaysPageViewController
    private(set) var activeDetail: Detail?

    init(
        runtime: DisplayManagingRuntime,
        shortcutProvider: @escaping () -> KeyShortcut,
        shortcutSetter: @escaping (KeyShortcut) -> Bool,
        shortcutResetter: @escaping () -> Bool,
        onLastActiveSafetyBlock: @escaping () -> Void,
        dirtyDraftResolutionProvider: (() -> ProfileDraftResolution)? = nil
    ) {
        viewModel = SettingsSummaryViewModel(runtime: runtime)
        let profileViewModel = ProfileManagementViewModel(runtime: runtime)
        self.profileViewModel = profileViewModel
        self.shortcutProvider = shortcutProvider
        self.shortcutSetter = shortcutSetter
        self.shortcutResetter = shortcutResetter
        self.dirtyDraftResolutionProvider = dirtyDraftResolutionProvider
        rulesController = RulesPageViewController(viewModel: profileViewModel)
        displaysController = DisplaysPageViewController(runtime: runtime, onLastActiveSafetyBlock: onLastActiveSafetyBlock)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: InterfaceMetrics.settingsWindowSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "\(displayStewardAppName) 设置"
        window.center()
        window.isReleasedWhenClosed = false
        window.minSize = InterfaceMetrics.settingsWindowSize
        super.init(window: window)
        buildView()
        window.delegate = self
        showSummary()
        refresh()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(detail: Detail? = nil) {
        if let detail { showDetail(detail) } else { showSummary() }
        refresh()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showDisplays(selecting rowID: String? = nil) {
        showDetail(.displays)
        if let rowID { displaysController.select(rowID: rowID) }
        refresh()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showSummary() {
        activeDetail = nil
        sectionTabs.selectedSegment = 0
        installContent(summaryScroll)
    }

    func showDetail(_ detail: Detail) {
        activeDetail = detail
        sectionTabs.selectedSegment = detail == .rules ? 1 : 2
        let controller = detail == .rules ? rulesController : displaysController
        installContent(controller.view)
        refresh()
    }

    func refresh() {
        profileViewModel.refreshFromRuntime()
        rulesController.refreshFromRuntime()
        displaysController.refreshFromRuntime()
        rebuildProfileEntries()
        restoringProfileSelection = true
        profileTable.reloadData()
        restoreProfileSelection()
        restoringProfileSelection = false

        let presentation = viewModel.presentation
        let stateSymbol: String
        let stateTint: NSColor
        let shortState: String
        if presentation.hasFailure {
            stateSymbol = "exclamationmark.triangle.fill"
            stateTint = InterfaceColors.destructive
            shortState = "自动化异常"
        } else if presentation.isPaused {
            stateSymbol = "pause.circle.fill"
            stateTint = InterfaceColors.warning
            shortState = "自动化已暂停"
        } else if presentation.automaticEnabled {
            stateSymbol = "checkmark.circle.fill"
            stateTint = InterfaceColors.statusColor(.active)
            shortState = "自动化运行中"
        } else {
            stateSymbol = "pause.circle"
            stateTint = InterfaceColors.secondaryText
            shortState = "自动化已关闭"
        }
        stateIcon.image = makeSymbolImage(stateSymbol, pointSize: 16, weight: .semibold)
        stateIcon.contentTintColor = stateTint
        stateLabel.stringValue = shortState
        stateLabel.textColor = presentation.hasFailure ? InterfaceColors.destructive : InterfaceColors.primaryText
        stateLabel.toolTip = presentation.automationState
        pauseButton.image = makeSymbolImage(presentation.isPaused ? "play.fill" : "pause.fill", pointSize: 14, weight: .medium)
        pauseButton.toolTip = presentation.pauseButtonTitle
        pauseButton.setAccessibilityLabel(presentation.pauseButtonTitle)
        pauseButton.isEnabled = presentation.automaticEnabled || presentation.isPaused
        shortcutRecorder.shortcut = shortcutProvider()
        recoverySection.isHidden = presentation.recoveryCount == 0
        recoveryNoticeLabel.stringValue = presentation.recoveryNotice ?? ""
        restoreAllButton.isEnabled = presentation.recoveryCount > 0
        let reloadNotices = PresentationText.applicationSettingsReloadNotices(status: viewModel.runtime.status)
        profileReloadNoticeLabel.isHidden = reloadNotices.isEmpty
        profileReloadNoticeLabel.stringValue = reloadNotices.map(\.title).joined(separator: "\n")
        profileReloadNoticeLabel.toolTip = reloadNotices.map(\.explanation).joined(separator: "\n\n")
        profileReloadNoticeLabel.textColor = reloadNotices.contains(where: { $0.severity == .critical })
            ? InterfaceColors.destructive
            : InterfaceColors.warning

        deleteProfileButton.isEnabled = profileViewModel.draftProfile.map { _ in !profileViewModel.isSelectedProfileActive } ?? false
        deleteProfileButton.toolTip = deleteProfileButton.isEnabled ? "删除配置档…" : "当前配置档不能删除"
        deleteProfileButton.setAccessibilityLabel("删除配置档")
        guard let profile = profileViewModel.draftProfile else {
            profileNameField.stringValue = ""
            profileNameField.isEnabled = false
            profileNameField.toolTip = "未选择配置档"
            automaticCheckbox.isEnabled = false
            pollingCheckbox.isEnabled = false
            pollingIntervalField.isEnabled = false
            saveButton.isEnabled = false
            saveAndActivateButton.isHidden = true
            updateSaveStateIndicator(dirty: false, hasProfile: false)
            return
        }
        let isActiveProfile = profileViewModel.isSelectedProfileActive
        profileNameField.toolTip = isActiveProfile ? "当前配置档" : "未激活配置档"
        profileNameField.setAccessibilityLabel(isActiveProfile ? "配置档名称，当前配置档" : "配置档名称，未激活配置档")
        if window?.firstResponder !== profileNameField.currentEditor() { profileNameField.stringValue = profile.name }
        profileNameField.isEnabled = true
        automaticCheckbox.state = profile.automatic.isEnabled ? .on : .off
        automaticCheckbox.isEnabled = true
        pollingCheckbox.state = profile.polling.isEnabled ? .on : .off
        pollingCheckbox.isEnabled = profile.automatic.isEnabled
        if window?.firstResponder !== pollingIntervalField.currentEditor() {
            pollingIntervalField.doubleValue = profile.polling.intervalSeconds
        }
        pollingIntervalField.isEnabled = profile.automatic.isEnabled && profile.polling.isEnabled
        saveButton.title = profileViewModel.isSelectedProfileActive ? "保存并应用" : "保存"
        saveButton.isEnabled = profileViewModel.isDirty
        saveAndActivateButton.isHidden = profileViewModel.isSelectedProfileActive
        saveAndActivateButton.isEnabled = !profileViewModel.isSelectedProfileActive
        updateSaveStateIndicator(dirty: profileViewModel.isDirty, hasProfile: true)
    }

    private func updateSaveStateIndicator(dirty: Bool, hasProfile: Bool) {
        let symbol: String
        let tint: NSColor
        let description: String
        if !hasProfile {
            symbol = "exclamationmark.circle"
            tint = InterfaceColors.secondaryText
            description = "未选择配置档"
        } else if dirty {
            symbol = "pencil.circle.fill"
            tint = InterfaceColors.warning
            description = "有未保存修改"
        } else {
            symbol = "checkmark.circle.fill"
            tint = InterfaceColors.statusColor(.active)
            description = "已保存"
        }
        saveStateIcon.image = makeSymbolImage(symbol, pointSize: 15, weight: .semibold)
        saveStateIcon.contentTintColor = tint
        saveStateIcon.toolTip = description
        saveStateIcon.setAccessibilityLabel(description)
        saveStateLabel.stringValue = description
        saveStateLabel.textColor = dirty ? InterfaceColors.warning : InterfaceColors.secondaryText
    }

    func prepareForExternalProfileActivation() -> Bool {
        window?.makeFirstResponder(nil)
        flushDraftFields()
        do {
            return try profileViewModel.prepareForExternalProfileActivation { [weak self] in
                self?.dirtyDraftResolution(reason: "切换当前配置档前") ?? .cancel
            }
        } catch {
            showPresentationError(error, message: "无法处理配置档草稿", in: window)
            return false
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool { prepareForExternalProfileActivation() }

    private func buildView() {
        let root = NSView()
        rootController.view = root
        window?.contentViewController = rootController
        rootController.addChild(rulesController)
        rootController.addChild(displaysController)
        profileSplit.identifier = NSUserInterfaceItemIdentifier("settingsProfileSplit")
        profileSplit.isVertical = true
        profileSplit.dividerStyle = .thin
        profileSplit.translatesAutoresizingMaskIntoConstraints = false
        profileSplit.addArrangedSubview(buildProfileSidebar())
        profileSplit.addArrangedSubview(contentContainer)
        profileSplit.setHoldingPriority(.defaultHigh, forSubviewAt: 0)
        root.addSubview(profileSplit)
        NSLayoutConstraint.activate([
            profileSplit.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            profileSplit.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            profileSplit.topAnchor.constraint(equalTo: root.topAnchor),
            profileSplit.bottomAnchor.constraint(equalTo: root.bottomAnchor)
        ])
        buildSaveFooter()
        buildSectionTabs()
        buildSummaryView()
    }

    private func buildSectionTabs() {
        sectionTabs.identifier = NSUserInterfaceItemIdentifier("settingsSectionTabs")
        sectionTabs.target = self
        sectionTabs.action = #selector(sectionTabChanged(_:))
        sectionTabs.selectedSegment = 0
        sectionTabs.segmentStyle = .automatic
        sectionTabs.setAccessibilityLabel("设置分区")
        sectionTabs.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(sectionTabs)
        pageHost.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(pageHost)
        NSLayoutConstraint.activate([
            sectionTabs.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor, constant: InterfaceMetrics.space5),
            sectionTabs.topAnchor.constraint(equalTo: contentContainer.topAnchor, constant: InterfaceMetrics.space3),
            pageHost.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            pageHost.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            pageHost.topAnchor.constraint(equalTo: sectionTabs.bottomAnchor, constant: InterfaceMetrics.space2),
            pageHost.bottomAnchor.constraint(equalTo: saveSeparator.topAnchor)
        ])
    }

    @objc private func sectionTabChanged(_ sender: NSSegmentedControl) {
        window?.makeFirstResponder(nil)
        flushDraftFields()
        switch sender.selectedSegment {
        case 1: showDetail(.rules)
        case 2: showDetail(.displays)
        default: showSummary(); refresh()
        }
    }

    private func buildSaveFooter() {
        saveSeparator.boxType = .separator
        saveSeparator.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(saveSeparator)
        saveFooter.orientation = .horizontal
        saveFooter.alignment = .centerY
        saveFooter.spacing = InterfaceMetrics.space2
        saveFooter.edgeInsets = NSEdgeInsets(top: 10, left: InterfaceMetrics.space5, bottom: 12, right: InterfaceMetrics.space5)
        saveFooter.translatesAutoresizingMaskIntoConstraints = false
        saveStateIcon.translatesAutoresizingMaskIntoConstraints = false
        saveStateIcon.setContentHuggingPriority(.required, for: .horizontal)
        saveStateLabel.translatesAutoresizingMaskIntoConstraints = false
        saveStateLabel.setContentHuggingPriority(.required, for: .horizontal)
        updateSaveStateIndicator(dirty: false, hasProfile: false)
        saveButton.identifier = NSUserInterfaceItemIdentifier("saveProfileButton")
        saveButton.image = makeSymbolImage("checkmark.circle.fill", pointSize: 13, weight: .medium)
        saveButton.imagePosition = .imageLeading
        saveAndActivateButton.identifier = NSUserInterfaceItemIdentifier("saveAndActivateProfileButton")
        saveAndActivateButton.image = makeSymbolImage("play.circle.fill", pointSize: 13, weight: .medium)
        saveAndActivateButton.imagePosition = .imageLeading
        saveFooter.addArrangedSubview(saveStateIcon)
        saveFooter.addArrangedSubview(saveStateLabel)
        saveFooter.addArrangedSubview(makeSpacerView())
        saveFooter.addArrangedSubview(saveButton)
        saveFooter.addArrangedSubview(saveAndActivateButton)
        contentContainer.addSubview(saveFooter)
        NSLayoutConstraint.activate([
            saveSeparator.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            saveSeparator.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            saveSeparator.bottomAnchor.constraint(equalTo: saveFooter.topAnchor),
            saveSeparator.heightAnchor.constraint(equalToConstant: 1),
            saveFooter.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            saveFooter.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            saveFooter.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
            saveFooter.heightAnchor.constraint(equalToConstant: 52)
        ])
        saveButton.target = self
        saveButton.action = #selector(saveProfileClicked)
        saveButton.keyEquivalent = "s"
        saveButton.keyEquivalentModifierMask = [.command]
        saveAndActivateButton.target = self
        saveAndActivateButton.action = #selector(saveAndActivateClicked)
    }

    private func buildProfileSidebar() -> NSView {
        let container = NSView()
        container.identifier = NSUserInterfaceItemIdentifier("settingsProfileSidebar")
        let heading = makeLabel("配置档", style: .section)
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("profile"))
        profileTable.identifier = NSUserInterfaceItemIdentifier("settingsProfileList")
        profileTable.addTableColumn(column)
        profileTable.headerView = nil
        profileTable.delegate = self
        profileTable.dataSource = self
        profileTable.allowsEmptySelection = false
        profileTable.backgroundColor = .clear
        profileTable.selectionHighlightStyle = .regular
        profileTable.intercellSpacing = NSSize(width: 0, height: 2)
        profileReloadNoticeLabel.identifier = NSUserInterfaceItemIdentifier("profileReloadNotice")
        profileReloadNoticeLabel.maximumNumberOfLines = 6
        scroll.documentView = profileTable

        let add = makeTextIconButton(
            title: "新建",
            systemName: "plus",
            target: self,
            action: #selector(newProfileClicked),
            controlSize: .small
        )
        add.toolTip = "新建配置档…"
        configureIconButton(deleteProfileButton, systemName: "trash", label: "删除配置档…", tint: InterfaceColors.destructive)
        deleteProfileButton.identifier = NSUserInterfaceItemIdentifier("deleteProfileButton")
        deleteProfileButton.target = self
        deleteProfileButton.action = #selector(deleteProfileClicked)
        let reload = makeIconButton(systemName: "arrow.clockwise", label: "重新加载配置档", target: self, action: #selector(reloadProfilesClicked))
        reload.identifier = NSUserInterfaceItemIdentifier("reloadProfilesButton")
        let footer = NSStackView(views: [add, deleteProfileButton, makeSpacerView(), reload])
        footer.orientation = .horizontal
        footer.alignment = .centerY
        footer.spacing = InterfaceMetrics.space1
        for child in [heading, scroll, profileReloadNoticeLabel, footer] {
            child.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(child)
        }
        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: InterfaceMetrics.profilesListWidth),
            heading.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: InterfaceMetrics.space4),
            heading.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            heading.topAnchor.constraint(equalTo: container.topAnchor, constant: InterfaceMetrics.space4),
            scroll.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: InterfaceMetrics.space2),
            scroll.bottomAnchor.constraint(equalTo: profileReloadNoticeLabel.topAnchor, constant: -InterfaceMetrics.space2),
            profileReloadNoticeLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: InterfaceMetrics.space4),
            profileReloadNoticeLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            profileReloadNoticeLabel.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -InterfaceMetrics.space2),
            footer.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: InterfaceMetrics.space4),
            footer.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            footer.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -InterfaceMetrics.space4)
        ])
        return container
    }

    private func buildSummaryView() {
        summaryScroll.hasVerticalScroller = true
        summaryScroll.drawsBackground = false
        summaryDocument.translatesAutoresizingMaskIntoConstraints = false
        summaryStack.orientation = .vertical
        summaryStack.alignment = .centerX
        summaryStack.spacing = InterfaceMetrics.space5
        summaryStack.translatesAutoresizingMaskIntoConstraints = false
        summaryDocument.addSubview(summaryStack)
        summaryScroll.documentView = summaryDocument
        let contentHeight = summaryDocument.heightAnchor.constraint(equalTo: summaryStack.heightAnchor, constant: InterfaceMetrics.space4 * 2)
        contentHeight.priority = NSLayoutConstraint.Priority(200)
        let viewportHeight = summaryDocument.heightAnchor.constraint(equalTo: summaryScroll.contentView.heightAnchor)
        viewportHeight.priority = .init(750)
        NSLayoutConstraint.activate([
            summaryDocument.widthAnchor.constraint(equalTo: summaryScroll.contentView.widthAnchor),
            summaryDocument.heightAnchor.constraint(greaterThanOrEqualTo: summaryScroll.contentView.heightAnchor),
            summaryDocument.heightAnchor.constraint(greaterThanOrEqualTo: summaryStack.heightAnchor, constant: InterfaceMetrics.space4 * 2),
            summaryStack.widthAnchor.constraint(equalToConstant: InterfaceMetrics.settingsContentWidth),
            summaryStack.centerXAnchor.constraint(equalTo: summaryDocument.centerXAnchor),
            summaryStack.topAnchor.constraint(equalTo: summaryDocument.topAnchor, constant: InterfaceMetrics.space4),
            summaryStack.leadingAnchor.constraint(greaterThanOrEqualTo: summaryDocument.leadingAnchor, constant: InterfaceMetrics.space5),
            summaryStack.trailingAnchor.constraint(lessThanOrEqualTo: summaryDocument.trailingAnchor, constant: -InterfaceMetrics.space5),
            summaryStack.bottomAnchor.constraint(lessThanOrEqualTo: summaryDocument.bottomAnchor, constant: -InterfaceMetrics.space4),
            viewportHeight,
            contentHeight
        ])

        let (statusCard, statusContent) = makeCard(
            identifier: "settingsStatusCard",
            systemImage: "bolt.circle",
            title: "状态"
        )
        stateIcon.translatesAutoresizingMaskIntoConstraints = false
        stateIcon.setContentHuggingPriority(.required, for: .horizontal)
        pauseButton.bezelStyle = .rounded
        pauseButton.translatesAutoresizingMaskIntoConstraints = false
        pauseButton.setContentHuggingPriority(.required, for: .horizontal)
        pauseButton.target = self
        pauseButton.action = #selector(pauseClicked)
        let stateRow = NSStackView(views: [stateIcon, stateLabel, makeSpacerView(), pauseButton])
        stateRow.orientation = .horizontal
        stateRow.alignment = .centerY
        stateRow.spacing = InterfaceMetrics.space2
        statusContent.addArrangedSubview(stateRow)
        stateRow.widthAnchor.constraint(equalTo: statusContent.widthAnchor).isActive = true

        recoverySection.orientation = .vertical
        recoverySection.alignment = .leading
        recoverySection.spacing = InterfaceMetrics.space2
        let recoveryHeader = NSStackView(views: [
            makeSymbolView("exclamationmark.triangle.fill", pointSize: 13, weight: .semibold, tint: InterfaceColors.warning),
            makeLabel("需要恢复", style: .section)
        ])
        recoveryHeader.orientation = .horizontal
        recoveryHeader.alignment = .centerY
        recoveryHeader.spacing = InterfaceMetrics.space2
        recoverySection.addArrangedSubview(recoveryHeader)
        recoveryNoticeLabel.maximumNumberOfLines = 3
        recoverySection.addArrangedSubview(recoveryNoticeLabel)
        restoreAllButton.image = makeSymbolImage("arrow.counterclockwise.circle.fill", pointSize: 13, weight: .medium)
        restoreAllButton.imagePosition = .imageLeading
        recoverySection.addArrangedSubview(restoreAllButton)
        statusContent.addArrangedSubview(recoverySection)
        summaryStack.addArrangedSubview(statusCard)
        statusCard.widthAnchor.constraint(equalTo: summaryStack.widthAnchor).isActive = true

        let (profileCard, profileContent) = makeCard(
            identifier: "settingsAutomationCard",
            systemImage: "square.stack.3d.up",
            title: "配置档"
        )
        profileNameField.identifier = NSUserInterfaceItemIdentifier("profileNameField")
        profileNameField.placeholderString = "配置档名称"
        profileNameField.widthAnchor.constraint(equalToConstant: InterfaceMetrics.controlWidth * 2).isActive = true
        automaticCheckbox.target = self
        automaticCheckbox.action = #selector(automaticChanged)
        automaticCheckbox.toolTip = "启用自动化"
        automaticCheckbox.setAccessibilityLabel("启用自动化")
        pollingCheckbox.toolTip = "启用定时检查"
        pollingCheckbox.setAccessibilityLabel("启用定时检查")
        pollingCheckbox.target = self
        pollingCheckbox.action = #selector(pollingChanged)
        pollingIntervalField.widthAnchor.constraint(equalToConstant: 64).isActive = true
        pollingIntervalField.target = self
        pollingIntervalField.action = #selector(pollingIntervalChanged)
        let pollingRow = NSStackView(views: [
            pollingCheckbox,
            makeLabel("每", style: .secondary),
            pollingIntervalField,
            makeLabel("秒", style: .secondary)
        ])
        pollingRow.orientation = .horizontal
        pollingRow.alignment = .centerY
        pollingRow.spacing = InterfaceMetrics.space2
        profileContent.addArrangedSubview(formRow(label: "名称", control: profileNameField))
        profileContent.addArrangedSubview(formRow(label: "自动化", control: automaticCheckbox))
        profileContent.addArrangedSubview(formRow(label: "定时检查", control: pollingRow))
        summaryStack.addArrangedSubview(profileCard)
        profileCard.widthAnchor.constraint(equalTo: summaryStack.widthAnchor).isActive = true

        let (applicationCard, applicationContent) = makeCard(
            identifier: "settingsApplicationCard",
            systemImage: "keyboard",
            title: "快捷键"
        )
        configureIconButton(resetShortcutButton, systemName: "arrow.counterclockwise", label: "恢复默认快捷键")
        resetShortcutButton.target = self
        resetShortcutButton.action = #selector(resetShortcutClicked)
        shortcutRecorder.target = self
        shortcutRecorder.action = #selector(startShortcutRecording)
        shortcutRecorder.onShortcutRecorded = { [weak self] shortcut in self?.recordShortcut(shortcut) }
        shortcutRecorder.onInvalidInput = { [weak self] message in self?.shortcutRecorder.toolTip = message }
        shortcutRecorder.widthAnchor.constraint(equalToConstant: InterfaceMetrics.controlWidth).isActive = true
        let shortcutRow = NSStackView(views: [
            makeLabel("切换内置显示器", style: .body),
            makeSpacerView(),
            shortcutRecorder,
            resetShortcutButton
        ])
        shortcutRow.orientation = .horizontal
        shortcutRow.alignment = .centerY
        shortcutRow.spacing = InterfaceMetrics.space2
        applicationContent.addArrangedSubview(shortcutRow)
        shortcutRow.widthAnchor.constraint(equalTo: applicationContent.widthAnchor).isActive = true
        summaryStack.addArrangedSubview(applicationCard)
        applicationCard.widthAnchor.constraint(equalTo: summaryStack.widthAnchor).isActive = true

        profileNameField.target = self
        profileNameField.action = #selector(profileNameChanged)
        let formatter = NumberFormatter()
        formatter.minimum = 1
        formatter.maximum = 3600
        formatter.allowsFloats = true
        pollingIntervalField.formatter = formatter
        restoreAllButton.target = self
        restoreAllButton.action = #selector(restoreAllClicked)
    }

    private func formRow(label: String, control: NSView) -> NSView {
        let caption = makeLabel(label, style: .secondary)
        caption.alignment = .right
        caption.translatesAutoresizingMaskIntoConstraints = false
        caption.widthAnchor.constraint(equalToConstant: 72).isActive = true
        let row = NSStackView(views: [caption, control])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = InterfaceMetrics.space3
        row.translatesAutoresizingMaskIntoConstraints = false
        return row
    }

    private func makeCard(identifier: String, systemImage: String, title: String) -> (NSBox, NSStackView) {
        let card = NSBox()
        card.identifier = NSUserInterfaceItemIdentifier(identifier)
        card.boxType = .custom
        card.borderWidth = 1
        card.cornerRadius = 10
        card.fillColor = .controlBackgroundColor
        card.borderColor = .separatorColor
        card.titlePosition = .noTitle
        card.contentViewMargins = NSSize(width: InterfaceMetrics.space4, height: InterfaceMetrics.space4)
        let content = NSStackView()
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = InterfaceMetrics.space3
        let header = NSStackView(views: [
            makeSymbolView(systemImage, pointSize: 13, weight: .semibold, tint: .controlAccentColor),
            makeLabel(title, style: .section)
        ])
        header.orientation = .horizontal
        header.alignment = .centerY
        header.spacing = InterfaceMetrics.space2
        content.addArrangedSubview(header)
        card.contentView = content
        return (card, content)
    }

    private func installContent(_ view: NSView) {
        for subview in pageHost.subviews { subview.removeFromSuperview() }
        view.translatesAutoresizingMaskIntoConstraints = false
        pageHost.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: pageHost.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: pageHost.trailingAnchor),
            view.topAnchor.constraint(equalTo: pageHost.topAnchor),
            view.bottomAnchor.constraint(equalTo: pageHost.bottomAnchor)
        ])
    }

    private func rebuildProfileEntries() {
        profileEntries = profileViewModel.profiles.map(ProfileTableEntry.profile)
            + profileViewModel.invalidProfiles.map(ProfileTableEntry.invalid)
    }

    func numberOfRows(in tableView: NSTableView) -> Int { profileEntries.count }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        guard profileEntries.indices.contains(row) else { return 40 }
        if case .invalid = profileEntries[row] { return 88 }
        return 40
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        guard profileEntries.indices.contains(row) else { return false }
        if case .profile = profileEntries[row] { return true }
        return false
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        DisplayTableRowView()
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard profileEntries.indices.contains(row) else { return nil }
        switch profileEntries[row] {
        case .profile(let profile):
            let isActive = profile.id == profileViewModel.activeProfileID
            let title = makeLabel(profile.name, style: .body)
            title.lineBreakMode = .byTruncatingTail
            title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            var views: [NSView] = [title, makeSpacerView()]
            if isActive {
                let activeIcon = makeSymbolView("checkmark.circle.fill", pointSize: 14, weight: .semibold, tint: .controlAccentColor)
                activeIcon.toolTip = "当前配置档"
                activeIcon.setAccessibilityLabel("当前配置档")
                views.append(activeIcon)
            }
            let stack = NSStackView(views: views)
            stack.orientation = .horizontal
            stack.alignment = .centerY
            stack.spacing = InterfaceMetrics.space2
            stack.edgeInsets = NSEdgeInsets(top: 2, left: 8, bottom: 2, right: 8)
            return stack
        case .invalid(let invalid):
            let icon = makeSymbolView("exclamationmark.triangle.fill", pointSize: 14, weight: .semibold, tint: InterfaceColors.destructive)
            let title = makeLabel("错误配置档 · \(invalid.profileName ?? invalid.fileName)", style: .section)
            title.textColor = InterfaceColors.destructive
            title.lineBreakMode = .byTruncatingTail
            let titleRow = NSStackView(views: [icon, title])
            titleRow.orientation = .horizontal
            titleRow.alignment = .centerY
            titleRow.spacing = InterfaceMetrics.space2
            let detail = makeLabel(invalid.errorDescription, style: .secondary)
            detail.maximumNumberOfLines = 2
            detail.toolTip = invalid.fileName
            let restore = InvalidProfileButton(title: "", target: self, action: #selector(restoreInvalidProfile(_:)))
            configureIconButton(restore, systemName: "arrow.counterclockwise", label: "从上次可用版本恢复")
            restore.invalidProfile = invalid
            restore.isHidden = invalid.profileID == nil
            let remove = InvalidProfileButton(title: "", target: self, action: #selector(removeInvalidProfile(_:)))
            configureIconButton(remove, systemName: "trash", label: "移除此错误文件…", tint: InterfaceColors.destructive)
            remove.invalidProfile = invalid
            let actions = NSStackView(views: [restore, remove])
            actions.orientation = .horizontal
            actions.spacing = InterfaceMetrics.space1
            let stack = NSStackView(views: [titleRow, detail, actions])
            stack.orientation = .vertical
            stack.alignment = .leading
            stack.spacing = InterfaceMetrics.space1
            return stack
        }
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        guard !restoringProfileSelection else { return }
        let row = profileTable.selectedRow
        guard profileEntries.indices.contains(row), case .profile(let profile) = profileEntries[row] else {
            restoreProfileSelection()
            return
        }
        guard profile.id != profileViewModel.selectedProfileID else { return }
        guard resolveDirtyDraft(reason: "切换所选配置档前") else { restoreProfileSelection(); return }
        do {
            _ = try profileViewModel.selectProfile(id: profile.id)
            if activeDetail == .rules { rulesController.refreshFromRuntime() }
            refresh()
        } catch {
            showPresentationError(error, message: "无法打开配置档", in: window)
            restoreProfileSelection()
        }
    }

    private func restoreProfileSelection() {
        let wasRestoring = restoringProfileSelection
        restoringProfileSelection = true
        defer { restoringProfileSelection = wasRestoring }
        guard let id = profileViewModel.selectedProfileID,
              let index = profileEntries.firstIndex(where: { if case .profile(let profile) = $0 { return profile.id == id }; return false }) else {
            profileTable.deselectAll(nil)
            return
        }
        profileTable.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
    }

    private func dirtyDraftResolution(reason: String) -> ProfileDraftResolution {
        if let dirtyDraftResolutionProvider { return dirtyDraftResolutionProvider() }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "\(reason)处理未保存修改"
        alert.informativeText = "“\(profileViewModel.draftProfile?.name ?? "所选配置档")”的名称、自动化、定时检查或规则已修改。"
        alert.addButton(withTitle: profileViewModel.isSelectedProfileActive ? "保存并应用" : "保存")
        alert.addButton(withTitle: "不保存")
        alert.addButton(withTitle: "取消")
        switch alert.runModal() {
        case .alertFirstButtonReturn: return .save
        case .alertSecondButtonReturn: return .discard
        default: return .cancel
        }
    }

    private func resolveDirtyDraft(reason: String) -> Bool {
        window?.makeFirstResponder(nil)
        flushDraftFields()
        do {
            return try profileViewModel.prepareForExternalProfileActivation { [weak self] in
                self?.dirtyDraftResolution(reason: reason) ?? .cancel
            }
        } catch {
            showPresentationError(error, message: "无法保存配置档草稿", in: window)
            return false
        }
    }

    private func flushDraftFields() {
        profileViewModel.setProfileName(profileNameField.stringValue)
        profileViewModel.setPollingInterval(pollingIntervalField.doubleValue)
    }

    private func activationConfirmed(_ preview: ProfileActivationPreview) -> Bool {
        let presentation = PresentationText.profileActivationConfirmation(preview)
        guard presentation.requiresConfirmation else { return true }
        let alert = NSAlert()
        alert.alertStyle = presentation.isCritical ? .critical : .warning
        alert.messageText = presentation.title
        alert.informativeText = presentation.explanation
        alert.addButton(withTitle: presentation.confirmTitle)
        alert.addButton(withTitle: "取消")
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func presentActivationResult(_ result: ProfileActivationResult) {
        let alert = NSAlert()
        switch result.hardwareOutcome {
        case .notNeeded, .applied: alert.alertStyle = .informational
        case .partiallyFailed: alert.alertStyle = .warning
        case .failed, .blockedBySafety: alert.alertStyle = .critical
        }
        alert.messageText = "当前配置档已更新"
        alert.informativeText = PresentationText.profileActivationResult(result)
        alert.addButton(withTitle: "好")
        alert.runModal()
    }

    private func suggestedProfileName(_ base: String) -> String {
        var candidate = base
        var suffix = 2
        let names = profileViewModel.profiles.map(\.name)
        while names.contains(where: { DisplayProfile.namesAreEqual($0, candidate) }) {
            candidate = "\(base) \(suffix)"
            suffix += 1
        }
        return candidate
    }

    private func askProfileName(message: String, suggestion: String, firstButton: String, secondButton: String? = nil) -> (String, NSApplication.ModalResponse)? {
        let alert = NSAlert()
        alert.messageText = message
        let field = NSTextField(string: suggestion)
        field.placeholderString = "配置档名称"
        field.frame = NSRect(origin: .zero, size: NSSize(width: InterfaceMetrics.controlWidth * 2, height: InterfaceMetrics.space5))
        alert.accessoryView = field
        alert.addButton(withTitle: firstButton)
        if let secondButton { alert.addButton(withTitle: secondButton) }
        alert.addButton(withTitle: "取消")
        let response = alert.runModal()
        let cancelResponse: NSApplication.ModalResponse = secondButton == nil ? .alertSecondButtonReturn : .alertThirdButtonReturn
        guard response != cancelResponse else { return nil }
        return (field.stringValue, response)
    }

    @objc private func newProfileClicked() {
        guard resolveDirtyDraft(reason: "新建配置档前") else { return }
        guard let answer = askProfileName(message: "新建显示配置档", suggestion: suggestedProfileName("新配置档"), firstButton: "新建空白配置档", secondButton: "复制当前配置档") else { return }
        do {
            if answer.1 == .alertFirstButtonReturn { _ = try profileViewModel.createBlankProfile(named: answer.0) }
            else { _ = try profileViewModel.createProfileCopy(named: answer.0) }
            showSummary()
            refresh()
        } catch { showPresentationError(error, message: "无法新建配置档", in: window) }
    }

    @objc private func deleteProfileClicked() {
        _ = deleteSelectedProfile()
    }

    @discardableResult
    func deleteSelectedProfile(
        confirm: ((DisplayProfile) -> Bool)? = nil
    ) -> Bool {
        guard resolveDirtyDraft(reason: "删除配置档前") else { return false }
        do {
            let confirmationProfile = try selectedPersistedProfileForDeletion()
            let isConfirmed: Bool
            if let confirm {
                isConfirmed = confirm(confirmationProfile)
            } else {
                let alert = NSAlert()
                alert.alertStyle = .critical
                alert.messageText = "删除“\(confirmationProfile.name)”？"
                alert.informativeText = "只会删除这个未激活配置档及其上次可用备份，不会激活其他配置档或操作显示器。"
                alert.addButton(withTitle: "删除")
                alert.addButton(withTitle: "取消")
                isConfirmed = alert.runModal() == .alertFirstButtonReturn
            }
            guard isConfirmed else { return false }

            let deletionProfile = try selectedPersistedProfileForDeletion()
            guard deletionProfile.id == confirmationProfile.id,
                  deletionProfile.name == confirmationProfile.name else {
                throw PresentationError.staleProfileDraft
            }
            try profileViewModel.deleteSelectedProfile()
            showSummary()
            refresh()
            return true
        } catch {
            showPresentationError(error, message: "无法删除配置档", in: window)
            return false
        }
    }

    private func selectedPersistedProfileForDeletion() throws -> DisplayProfile {
        guard !profileViewModel.isDirty,
              let selectedID = profileViewModel.selectedProfileID,
              let profile = profileViewModel.profiles.first(where: { $0.id == selectedID }) else {
            throw PresentationError.staleProfileDraft
        }
        guard selectedID != profileViewModel.activeProfileID else {
            throw ConfigurationStoreError.cannotDeleteActiveProfile
        }
        return profile
    }

    @objc private func reloadProfilesClicked() {
        guard resolveDirtyDraft(reason: "重新加载配置档前") else { return }
        do {
            let status = try profileViewModel.reloadProfileCatalog()
            let settingsNotices = PresentationText.applicationSettingsReloadNotices(status: status)
            refresh()
            presentApplicationSettingsReloadNotices(settingsNotices)
            guard !settingsNotices.contains(where: { $0.blocksProfileReloadApply }) else { return }
            guard let externalID = profileViewModel.externalActiveProfileID else { return }
            let externalName = profileViewModel.profiles.first(where: { $0.id == externalID })?.name ?? externalID.uuidString
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "磁盘上的当前配置档已变化"
            alert.informativeText = "磁盘指向或修改了“\(externalName)”。重新加载并应用会读取磁盘版本、更新当前配置档并立即评估；保留当前状态不会操作显示器，磁盘差异仍会保留。"
            alert.addButton(withTitle: "重新加载并应用")
            alert.addButton(withTitle: "保留当前状态")
            if alert.runModal() == .alertFirstButtonReturn {
                guard let preview = try profileViewModel.previewExternalProfileReload(), activationConfirmed(preview) else { return }
                presentActivationResult(
                    try profileViewModel.reloadAndApplyExternalProfile(confirmedPreview: preview)
                )
            } else {
                profileViewModel.keepCurrentProfileAfterExternalDrift()
            }
            refresh()
        } catch { showPresentationError(error, message: "无法重新加载配置档", in: window) }
    }

    private func presentApplicationSettingsReloadNotices(
        _ notices: [ApplicationSettingsReloadNoticePresentation]
    ) {
        guard !notices.isEmpty else { return }
        let alert = NSAlert()
        alert.alertStyle = notices.contains(where: { $0.severity == .critical }) ? .critical : .warning
        alert.messageText = notices.count == 1 ? notices[0].title : "磁盘应用设置需要处理"
        alert.informativeText = notices.map { "\($0.title)\n\($0.explanation)" }.joined(separator: "\n\n")
        alert.addButton(withTitle: "好")
        alert.runModal()
    }

    @objc private func restoreInvalidProfile(_ sender: InvalidProfileButton) {
        guard let invalid = sender.invalidProfile else { return }
        do { _ = try profileViewModel.restoreInvalidProfile(invalid); refresh() }
        catch { showPresentationError(error, message: "无法从上次可用版本恢复", in: window) }
    }

    @objc private func removeInvalidProfile(_ sender: InvalidProfileButton) {
        guard let invalid = sender.invalidProfile else { return }
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = "移除错误文件“\(invalid.fileName)”？"
        alert.informativeText = "只会移除列表中这个精确文件；不会自动修复、重命名或删除其他错误条目。若同一标识有上次可用备份，也会一并移除。"
        alert.addButton(withTitle: "移除精确文件")
        alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do { _ = try profileViewModel.removeInvalidProfile(invalid); refresh() }
        catch { showPresentationError(error, message: "无法移除错误配置档", in: window) }
    }

    @objc private func profileNameChanged() { profileViewModel.setProfileName(profileNameField.stringValue); refresh() }
    @objc private func automaticChanged() { profileViewModel.setAutomaticEnabled(automaticCheckbox.state == .on); refresh() }
    @objc private func pollingChanged() { profileViewModel.setPollingEnabled(pollingCheckbox.state == .on); refresh() }
    @objc private func pollingIntervalChanged() { profileViewModel.setPollingInterval(pollingIntervalField.doubleValue); refresh() }
    @objc private func pauseClicked() { viewModel.togglePause(); refresh() }
    @objc private func startShortcutRecording() { shortcutRecorder.beginRecording() }
    private func recordShortcut(_ shortcut: KeyShortcut) {
        guard shortcutSetter(shortcut) else {
            showPresentationError(NSError(domain: "DisplaySteward", code: 1, userInfo: [NSLocalizedDescriptionKey: "快捷键注册失败，已保留原快捷键。"]), in: window)
            refresh()
            return
        }
        shortcutRecorder.toolTip = "全局快捷键已生效：\(shortcut.displayName)"
        refresh()
    }
    @objc private func resetShortcutClicked() {
        guard shortcutResetter() else {
            showPresentationError(NSError(domain: "DisplaySteward", code: 2, userInfo: [NSLocalizedDescriptionKey: "默认快捷键注册失败，已保留原快捷键。"]), in: window)
            return
        }
        refresh()
    }
    @objc private func restoreAllClicked() { runDisplayRecoveryFlow(runtime: viewModel.runtime, in: window); refresh() }
    @objc private func saveProfileClicked() {
        flushDraftFields()
        do { _ = try profileViewModel.saveSelectedProfile(); refresh() }
        catch { showPresentationError(error, message: "无法保存配置档", in: window) }
    }
    @objc private func saveAndActivateClicked() {
        flushDraftFields()
        do {
            _ = try profileViewModel.saveSelectedProfile()
            let preview = try profileViewModel.previewSelectedProfileActivation()
            guard activationConfirmed(preview) else { refresh(); return }
            presentActivationResult(try profileViewModel.activateSelectedProfile(confirmedPreview: preview))
            refresh()
        } catch { showPresentationError(error, message: "无法保存并激活配置档", in: window) }
    }
    @objc private func openRules() { showDetail(.rules) }
    @objc private func openDisplays() { showDetail(.displays) }
    @objc private func backToSummary() { showSummary(); refresh() }
}

private final class TargetPopUpButton: NSPopUpButton { var representedTargets: [DisplayTarget] = [] }
private final class ActionSegmentedControl: NSSegmentedControl { var representedTarget: DisplayTarget? }
private final class RuleListSwitch: ColoredSwitch { var ruleID: UUID? }

final class RulesPageViewController: NSViewController, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
    let viewModel: ProfileManagementViewModel
    private let tableView = NSTableView()
    private let editorStack = FlippedStackView()
    private let previewLabel = makeLabel("", style: .secondary)
    private let previewButton = makeTextIconButton(title: "预览", systemName: "eye", target: nil, action: nil)
    private let restoreButton = makeTextIconButton(title: "恢复默认规则…", systemName: "arrow.counterclockwise", target: nil, action: nil, tint: InterfaceColors.destructive)
    private let duplicateButton = makeTextIconButton(title: "复制", systemName: "doc.on.doc", target: nil, action: nil, controlSize: .small)
    private let deleteButton = makeTextIconButton(title: "删除", systemName: "trash", target: nil, action: nil, tint: InterfaceColors.destructive, controlSize: .small)
    private let pasteboardType = NSPasteboard.PasteboardType("com.anhoder.display-steward.rule-row")

    init(viewModel: ProfileManagementViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        previewButton.toolTip = "预览规则效果"
        previewButton.target = self
        previewButton.action = #selector(previewRules)
        restoreButton.toolTip = "恢复两条默认规则到草稿"
        restoreButton.target = self
        restoreButton.action = #selector(restoreDefaults)
        duplicateButton.toolTip = "复制所选规则"
        duplicateButton.target = self
        duplicateButton.action = #selector(duplicateRule)
        deleteButton.toolTip = "删除所选规则"
        deleteButton.target = self
        deleteButton.action = #selector(deleteRule)
    }
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func loadView() {
        let split = NSSplitView()
        split.isVertical = true
        split.dividerStyle = .thin
        split.addArrangedSubview(buildRuleList())
        split.addArrangedSubview(buildEditor())
        split.setHoldingPriority(.defaultHigh, forSubviewAt: 0)
        view = split
        rebuildEditor()
        selectCurrentRule()
    }
    func refreshFromRuntime() {
        if isViewLoaded, view.window?.isVisible == true, view.window?.firstResponder is NSTextView { return }
        viewModel.refreshFromRuntime()
        if viewModel.isDirty { viewModel.synchronizeActionMatrix() }
        guard isViewLoaded else { return }
        tableView.reloadData()
        selectCurrentRule()
        rebuildEditor()
    }
    private func buildRuleList() -> NSView {
        let container = NSView()
        let addButton = makeTextIconButton(
            title: "新建",
            systemName: "plus",
            target: self,
            action: #selector(addRule),
            controlSize: .small
        )
        addButton.toolTip = "新建规则"
        let titleRow = NSStackView(views: [makeLabel("规则", style: .section), makeSpacerView(), addButton])
        titleRow.orientation = .horizontal
        titleRow.alignment = .centerY
        titleRow.spacing = InterfaceMetrics.space2
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("rule"))
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.backgroundColor = .clear
        tableView.selectionHighlightStyle = .regular
        tableView.intercellSpacing = NSSize(width: 0, height: 2)
        tableView.delegate = self
        tableView.dataSource = self
        tableView.allowsEmptySelection = true
        tableView.registerForDraggedTypes([pasteboardType])
        tableView.toolTip = "拖动规则调整顺序"
        scroll.documentView = tableView
        let footer = NSStackView(views: [duplicateButton, deleteButton, makeSpacerView()])
        footer.orientation = .horizontal
        footer.alignment = .centerY
        footer.spacing = InterfaceMetrics.space1
        for child in [titleRow, scroll, footer] {
            child.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(child)
        }
        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: InterfaceMetrics.rulesListWidth),
            titleRow.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: InterfaceMetrics.space4),
            titleRow.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            titleRow.topAnchor.constraint(equalTo: container.topAnchor, constant: InterfaceMetrics.space4),
            scroll.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: titleRow.bottomAnchor, constant: InterfaceMetrics.space2),
            scroll.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -InterfaceMetrics.space2),
            footer.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: InterfaceMetrics.space4),
            footer.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            footer.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -InterfaceMetrics.space4)
        ])
        return container
    }
    private func buildEditor() -> NSView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        editorStack.orientation = .vertical
        editorStack.alignment = .leading
        editorStack.spacing = InterfaceMetrics.space4
        editorStack.edgeInsets = NSEdgeInsets(top: InterfaceMetrics.space4, left: InterfaceMetrics.space5, bottom: InterfaceMetrics.space5, right: InterfaceMetrics.space5)
        editorStack.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = editorStack
        NSLayoutConstraint.activate([
            editorStack.widthAnchor.constraint(greaterThanOrEqualToConstant: InterfaceMetrics.editorMinimumWidth),
            editorStack.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor)
        ])
        return scroll
    }
    private func rebuildEditor() {
        clearArrangedSubviews(editorStack)
        duplicateButton.isEnabled = viewModel.selectedRule != nil
        deleteButton.isEnabled = viewModel.selectedRule != nil
        guard let rule = viewModel.selectedRule else {
            let emptyRow = NSStackView(views: [
                makeSymbolView("tray", pointSize: 16, weight: .semibold, tint: InterfaceColors.secondaryText),
                makeLabel("没有规则", style: .title)
            ])
            emptyRow.orientation = .horizontal
            emptyRow.alignment = .centerY
            emptyRow.spacing = InterfaceMetrics.space2
            editorStack.addArrangedSubview(emptyRow)
            addEditorFooter()
            return
        }
        let nameField = NSTextField(string: rule.name)
        nameField.identifier = NSUserInterfaceItemIdentifier("ruleName")
        nameField.delegate = self
        nameField.placeholderString = "规则名称"
        nameField.widthAnchor.constraint(equalToConstant: InterfaceMetrics.controlWidth * 2).isActive = true
        let enabled = ColoredSwitch()
        enabled.controlSize = .small
        enabled.state = rule.isEnabled ? .on : .off
        enabled.target = self
        enabled.action = #selector(selectedRuleEnabledChanged(_:))
        enabled.toolTip = "启用此规则"
        enabled.setAccessibilityLabel("启用此规则")
        nameField.setAccessibilityLabel("规则名称")
        let nameRow = NSStackView(views: [
            nameField,
            makeSpacerView(),
            enabled
        ])
        nameRow.orientation = .horizontal
        nameRow.alignment = .centerY
        nameRow.spacing = InterfaceMetrics.space2
        editorStack.addArrangedSubview(nameRow)
        let addCondition = makeTextIconButton(
            title: "添加条件",
            systemName: "plus",
            target: self,
            action: #selector(addCondition),
            controlSize: .small
        )
        let conditionsHeader = NSStackView(views: [makeLabel("条件", style: .section), makeSpacerView(), addCondition])
        conditionsHeader.orientation = .horizontal
        conditionsHeader.alignment = .centerY
        conditionsHeader.spacing = InterfaceMetrics.space2
        editorStack.addArrangedSubview(conditionsHeader)
        for (index, condition) in rule.conditions.enumerated() {
            editorStack.addArrangedSubview(conditionRow(condition, index: index, count: rule.conditions.count))
        }
        let actionsTitle = makeLabel("显示器操作", style: .section)
        actionsTitle.toolTip = "不处理表示这条规则不控制该显示器。"
        let actionsHeader = NSStackView(views: [actionsTitle])
        actionsHeader.orientation = .horizontal
        actionsHeader.alignment = .centerY
        editorStack.addArrangedSubview(actionsHeader)
        let options = viewModel.targetOptions()
        if options.isEmpty {
            let empty = makeLabel("没有可靠的显示器目标。连接显示器并刷新后才能保存包含规则的配置。", style: .secondary)
            empty.maximumNumberOfLines = 2
            editorStack.addArrangedSubview(empty)
        } else {
            for option in options {
                let action = rule.actions.first(where: { $0.target == option.target })?.action ?? .noAction
                editorStack.addArrangedSubview(actionRow(option: option, action: action))
            }
        }
        addEditorFooter()
    }

    private func conditionRow(_ condition: RuleCondition, index: Int, count: Int) -> NSView {
        let container = NSStackView()
        container.orientation = .vertical
        container.alignment = .leading
        container.spacing = 6
        let kindPopup = NSPopUpButton()
        kindPopup.addItems(withTitles: RuleConditionKind.allCases.map(\.presentationName))
        kindPopup.selectItem(at: kindIndex(condition))
        kindPopup.tag = index
        kindPopup.target = self
        kindPopup.action = #selector(conditionKindChanged(_:))
        let remove = makeTextIconButton(
            title: "移除",
            systemName: "minus.circle",
            target: self,
            action: #selector(removeCondition(_:)),
            tint: InterfaceColors.destructive,
            controlSize: .small
        )
        remove.isBordered = false
        remove.tag = index
        remove.isEnabled = count > 1
        let topRow = NSStackView(views: [kindPopup, remove])
        topRow.orientation = .horizontal
        topRow.alignment = .centerY
        topRow.spacing = InterfaceMetrics.space2
        container.addArrangedSubview(topRow)

        switch condition {
        case .always:
            break
        case .count(let value):
            let detailRow = NSStackView()
            detailRow.orientation = .horizontal
            detailRow.alignment = .centerY
            detailRow.spacing = InterfaceMetrics.space2
            let kind = NSPopUpButton()
            kind.addItems(withTitles: [DisplayCountKind.online, .active].map(\.presentationName))
            kind.selectItem(at: value.kind == .online ? 0 : 1)
            kind.tag = index; kind.target = self; kind.action = #selector(countKindChanged(_:)); detailRow.addArrangedSubview(kind)
            let scope = NSPopUpButton()
            scope.addItems(withTitles: [DisplayCountScope.all, .external].map(\.presentationName))
            scope.selectItem(at: value.scope == .all ? 0 : 1)
            scope.tag = index; scope.target = self; scope.action = #selector(countScopeChanged(_:)); detailRow.addArrangedSubview(scope)
            let comparison = NSPopUpButton()
            let operators: [CountComparisonOperator] = [.equal, .greaterThan, .greaterThanOrEqual, .lessThan, .lessThanOrEqual]
            comparison.addItems(withTitles: operators.map(\.presentationName))
            comparison.selectItem(at: operators.firstIndex(of: value.comparison) ?? 0)
            comparison.tag = index; comparison.target = self; comparison.action = #selector(countComparisonChanged(_:)); detailRow.addArrangedSubview(comparison)
            let field = NSTextField(string: String(value.value))
            field.tag = index; field.target = self; field.action = #selector(countValueChanged(_:)); field.alignment = .right
            field.widthAnchor.constraint(equalToConstant: 64).isActive = true
            detailRow.addArrangedSubview(field)
            container.addArrangedSubview(detailRow)
        case .exactState(let identity, let state):
            let detailRow = NSStackView()
            detailRow.orientation = .horizontal
            detailRow.alignment = .centerY
            detailRow.spacing = InterfaceMetrics.space2
            addTargetStateControls(to: detailRow, index: index, selected: .exact(identity), state: state, exactOnly: true)
            container.addArrangedSubview(detailRow)
        case .familyState(let family, let state):
            let detailRow = NSStackView()
            detailRow.orientation = .horizontal
            detailRow.alignment = .centerY
            detailRow.spacing = InterfaceMetrics.space2
            addTargetStateControls(to: detailRow, index: index, selected: .family(family), state: state, exactOnly: false)
            container.addArrangedSubview(detailRow)
        }
        return container
    }

    private func addTargetStateControls(to row: NSStackView, index: Int, selected: DisplayTarget, state: ObservableDisplayState, exactOnly: Bool) {
        let popup = TargetPopUpButton()
        var targets: [DisplayTarget]
        if exactOnly {
            targets = viewModel.targetOptions().compactMap { if case .exact = $0.target { return $0.target }; return nil }
        } else {
            var families = Set<DisplayFamily>()
            targets = viewModel.targetOptions().compactMap {
                let family: DisplayFamily
                switch $0.target { case .exact(let identity): family = identity.family; case .family(let value): family = value }
                return families.insert(family).inserted ? .family(family) : nil
            }
        }
        if !targets.contains(selected) { targets.insert(selected, at: 0) }
        popup.representedTargets = targets
        popup.addItems(withTitles: targets.map(PresentationText.targetName))
        popup.selectItem(at: targets.firstIndex(of: selected) ?? 0)
        popup.tag = index; popup.target = self; popup.action = #selector(conditionTargetChanged(_:)); row.addArrangedSubview(popup)
        let states: [ObservableDisplayState] = [.active, .online, .disabledByThisAppConnectionUnknown, .notObserved]
        let statePopup = NSPopUpButton()
        statePopup.addItems(withTitles: states.map(\.presentationName))
        statePopup.selectItem(at: states.firstIndex(of: state) ?? 0)
        statePopup.tag = index; statePopup.target = self; statePopup.action = #selector(conditionStateChanged(_:)); row.addArrangedSubview(statePopup)
    }

    private func actionRow(option: RuleDisplayOption, action: DisplayAction) -> NSView {
        let title = makeLabel(option.title, style: .body)
        title.toolTip = PresentationText.targetName(option.target)
        title.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        title.widthAnchor.constraint(greaterThanOrEqualToConstant: InterfaceMetrics.controlWidth).isActive = true
        let scopeIcon = makeSymbolView(option.isBuiltIn ? "laptopcomputer" : "display", pointSize: 13, weight: .regular)
        scopeIcon.toolTip = option.isBuiltIn ? "内置显示器" : "外接显示器"
        var views: [NSView] = [scopeIcon, title]
        if let state = option.state {
            let dot = StatusDotView(tone: statusTone(for: state), diameter: 8, accessibilityLabel: state.presentationName)
            dot.toolTip = state.presentationName
            views.append(dot)
        }
        let segmented = ActionSegmentedControl()
        segmented.segmentCount = 3
        segmented.trackingMode = .selectOne
        segmented.segmentStyle = .rounded
        segmented.controlSize = .small
        let actions: [DisplayAction] = [.noAction, .enable, .disable]
        let labels = ["不处理", "开启", "关闭"]
        for index in actions.indices {
            segmented.setLabel(labels[index], forSegment: index)
            segmented.setToolTip(labels[index], forSegment: index)
            segmented.setWidth(52, forSegment: index)
        }
        segmented.selectedSegment = actions.firstIndex(of: action) ?? 0
        segmented.toolTip = "不处理 / 开启 / 关闭"
        segmented.setAccessibilityLabel("\(option.title) 的操作：\(labels[actions.firstIndex(of: action) ?? 0])")
        segmented.representedTarget = option.target
        segmented.target = self
        segmented.action = #selector(actionChanged(_:))
        views.append(segmented)
        let row = NSStackView(views: views)
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = InterfaceMetrics.space2
        return row
    }

    private func statusTone(for state: ObservableDisplayState) -> DisplayStatusTone {
        switch state {
        case .active: return .active
        case .online: return .online
        case .disabledByThisAppConnectionUnknown: return .warning
        case .notObserved: return .historical
        }
    }

    private func addEditorFooter() {
        previewLabel.maximumNumberOfLines = 4
        previewLabel.preferredMaxLayoutWidth = InterfaceMetrics.editorMinimumWidth - InterfaceMetrics.space5 * 2
        previewLabel.stringValue = viewModel.lastPreview.map(PresentationText.previewSummary) ?? ""
        if let preview = viewModel.lastPreview {
            previewLabel.stringValue = PresentationText.previewSummary(preview)
            let previewRow = NSStackView(views: [
                makeSymbolView("info.circle", pointSize: 12, weight: .regular),
                previewLabel
            ])
            previewRow.orientation = .horizontal
            previewRow.alignment = .firstBaseline
            previewRow.spacing = InterfaceMetrics.space1
            editorStack.addArrangedSubview(previewRow)
        }
        let buttons = NSStackView(views: [previewButton, restoreButton])
        buttons.orientation = .horizontal
        buttons.alignment = .centerY
        buttons.spacing = InterfaceMetrics.space2
        editorStack.addArrangedSubview(buttons)
    }
    func numberOfRows(in tableView: NSTableView) -> Int { viewModel.draftConfiguration.rules.count }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat { 40 }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        DisplayTableRowView()
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard viewModel.draftConfiguration.rules.indices.contains(row) else { return nil }
        let rule = viewModel.draftConfiguration.rules[row]
        let dragIcon = makeSymbolView("line.3.horizontal", pointSize: 12, weight: .regular)
        dragIcon.toolTip = "拖动重新排序"
        let label = makeLabel(rule.name, style: .body)
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let toggle = RuleListSwitch()
        toggle.controlSize = .small
        toggle.ruleID = rule.id
        toggle.state = rule.isEnabled ? .on : .off
        toggle.target = self
        toggle.action = #selector(ruleListEnabledChanged(_:))
        toggle.setAccessibilityLabel("启用规则：\(rule.name)")
        let stack = NSStackView(views: [dragIcon, label, makeSpacerView(), toggle])
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = InterfaceMetrics.space2
        stack.edgeInsets = NSEdgeInsets(top: 2, left: 6, bottom: 2, right: 6)
        return stack
    }
    func tableViewSelectionDidChange(_ notification: Notification) {
        let row = tableView.selectedRow
        viewModel.selectRule(id: viewModel.draftConfiguration.rules.indices.contains(row) ? viewModel.draftConfiguration.rules[row].id : nil)
        rebuildEditor()
    }
    func tableView(_ tableView: NSTableView, pasteboardWriterForRow row: Int) -> NSPasteboardWriting? {
        let item = NSPasteboardItem(); item.setString(String(row), forType: pasteboardType); return item
    }
    func tableView(_ tableView: NSTableView, validateDrop info: NSDraggingInfo, proposedRow row: Int, proposedDropOperation dropOperation: NSTableView.DropOperation) -> NSDragOperation {
        tableView.setDropRow(row, dropOperation: .above); return .move
    }
    func tableView(_ tableView: NSTableView, acceptDrop info: NSDraggingInfo, row: Int, dropOperation: NSTableView.DropOperation) -> Bool {
        guard let value = info.draggingPasteboard.string(forType: pasteboardType), let source = Int(value) else { return false }
        viewModel.moveRule(from: source, to: row); tableView.reloadData(); selectCurrentRule(); rebuildEditor(); return true
    }
    func controlTextDidEndEditing(_ obj: Notification) {
        guard let field = obj.object as? NSTextField, field.identifier == NSUserInterfaceItemIdentifier("ruleName") else { return }
        viewModel.updateSelectedRule { $0.name = field.stringValue }; tableView.reloadData()
    }
    @objc private func addRule() {
        do { _ = try viewModel.addRule(); tableView.reloadData(); selectCurrentRule(); rebuildEditor() } catch { showPresentationError(error, in: view.window) }
    }
    @objc private func duplicateRule() {
        do { _ = try viewModel.duplicateSelectedRule(); tableView.reloadData(); selectCurrentRule(); rebuildEditor() } catch { showPresentationError(error, in: view.window) }
    }
    @objc private func deleteRule() {
        guard viewModel.selectedRule != nil else { return }
        let alert = NSAlert(); alert.alertStyle = .warning; alert.messageText = "删除这条规则？"; alert.informativeText = "只会修改当前草稿，保存前不会写入。"; alert.addButton(withTitle: "删除"); alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        viewModel.deleteSelectedRule(); tableView.reloadData(); selectCurrentRule(); rebuildEditor()
    }
    @objc private func ruleListEnabledChanged(_ sender: RuleListSwitch) {
        guard let id = sender.ruleID else { return }
        viewModel.setRuleEnabled(id: id, enabled: sender.state == .on)
        tableView.reloadData()
        rebuildEditor()
    }

    @objc private func selectedRuleEnabledChanged(_ sender: ColoredSwitch) {
        guard let id = viewModel.selectedRuleID else { return }
        viewModel.setRuleEnabled(id: id, enabled: sender.state == .on)
        tableView.reloadData()
    }
    @objc private func addCondition() { viewModel.addCondition(); rebuildEditor() }
    @objc private func removeCondition(_ sender: NSButton) {
        do { try viewModel.removeCondition(at: sender.tag); rebuildEditor() } catch { showPresentationError(error, in: view.window) }
    }
    @objc private func conditionKindChanged(_ sender: NSPopUpButton) {
        guard let kind = RuleConditionKind.allCases[safe: sender.indexOfSelectedItem] else { return }
        let condition: RuleCondition
        switch kind {
        case .always: condition = .always
        case .count: condition = .count(.init(kind: .online, scope: .all, comparison: .equal, value: 1))
        case .exactState:
            guard let target = viewModel.targetOptions().map(\.target).first(where: { if case .exact = $0 { return true }; return false }), case .exact(let identity) = target else {
                showPresentationError(PresentationError.noReliableDisplayTarget, in: view.window); rebuildEditor(); return
            }
            condition = .exactState(identity: identity, state: .active)
        case .familyState:
            guard let target = viewModel.targetOptions().first?.target else { showPresentationError(PresentationError.noReliableDisplayTarget, in: view.window); rebuildEditor(); return }
            let family: DisplayFamily
            switch target { case .exact(let identity): family = identity.family; case .family(let value): family = value }
            condition = .familyState(family: family, state: .active)
        }
        viewModel.replaceCondition(at: sender.tag, with: condition); rebuildEditor()
    }
    @objc private func countKindChanged(_ sender: NSPopUpButton) { updateCountCondition(at: sender.tag) { $0.kind = sender.indexOfSelectedItem == 0 ? .online : .active } }
    @objc private func countScopeChanged(_ sender: NSPopUpButton) { updateCountCondition(at: sender.tag) { $0.scope = sender.indexOfSelectedItem == 0 ? .all : .external } }
    @objc private func countComparisonChanged(_ sender: NSPopUpButton) {
        let values: [CountComparisonOperator] = [.equal, .greaterThan, .greaterThanOrEqual, .lessThan, .lessThanOrEqual]
        if let value = values[safe: sender.indexOfSelectedItem] { updateCountCondition(at: sender.tag) { $0.comparison = value } }
    }
    @objc private func countValueChanged(_ sender: NSTextField) { updateCountCondition(at: sender.tag) { $0.value = max(0, sender.integerValue) }; rebuildEditor() }
    private func updateCountCondition(at index: Int, change: (inout DisplayCountCondition) -> Void) {
        guard let rule = viewModel.selectedRule, rule.conditions.indices.contains(index), case .count(var value) = rule.conditions[index] else { return }
        change(&value); viewModel.replaceCondition(at: index, with: .count(value))
    }
    @objc private func conditionTargetChanged(_ sender: TargetPopUpButton) {
        guard let target = sender.representedTargets[safe: sender.indexOfSelectedItem], let rule = viewModel.selectedRule, rule.conditions.indices.contains(sender.tag) else { return }
        switch (rule.conditions[sender.tag], target) {
        case let (.exactState(_, state), .exact(identity)): viewModel.replaceCondition(at: sender.tag, with: .exactState(identity: identity, state: state))
        case let (.familyState(_, state), .family(family)): viewModel.replaceCondition(at: sender.tag, with: .familyState(family: family, state: state))
        default: break
        }
    }
    @objc private func conditionStateChanged(_ sender: NSPopUpButton) {
        let states: [ObservableDisplayState] = [.active, .online, .disabledByThisAppConnectionUnknown, .notObserved]
        guard let state = states[safe: sender.indexOfSelectedItem], let rule = viewModel.selectedRule, rule.conditions.indices.contains(sender.tag) else { return }
        switch rule.conditions[sender.tag] {
        case .exactState(let identity, _): viewModel.replaceCondition(at: sender.tag, with: .exactState(identity: identity, state: state))
        case .familyState(let family, _): viewModel.replaceCondition(at: sender.tag, with: .familyState(family: family, state: state))
        default: break
        }
    }
    @objc private func actionChanged(_ sender: ActionSegmentedControl) {
        let actions: [DisplayAction] = [.noAction, .enable, .disable]
        if let target = sender.representedTarget, let action = actions[safe: sender.selectedSegment] {
            viewModel.setAction(action, for: target)
        }
    }
    @objc private func previewRules() {
        do {
            _ = try viewModel.preview()
            rebuildEditor()
        } catch {
            showPresentationError(error, message: "无法预览规则", in: view.window)
        }
    }
    @objc private func restoreDefaults() {
        do {
            let candidate = try viewModel.defaultRulesCandidate()
            let alert = NSAlert(); alert.alertStyle = .warning; alert.messageText = "恢复两条默认规则到草稿？"; alert.informativeText = "将仅替换所选配置档草稿中的规则，不会重置自动化、定时检查、全局快捷键、显示器历史或别名，也不会立即应用。\n\n预览：\(PresentationText.previewSummary(candidate.preview))"; alert.addButton(withTitle: "替换草稿规则"); alert.addButton(withTitle: "取消")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            try viewModel.useDefaultRulesCandidate(candidate.profile); tableView.reloadData(); selectCurrentRule(); rebuildEditor()
        } catch { showPresentationError(error, message: "无法恢复默认规则", in: view.window) }
    }
    private func kindIndex(_ condition: RuleCondition) -> Int { switch condition { case .always: return 0; case .count: return 1; case .exactState: return 2; case .familyState: return 3 } }
    private func selectCurrentRule() {
        guard let id = viewModel.selectedRuleID, let row = viewModel.draftConfiguration.rules.firstIndex(where: { $0.id == id }) else { tableView.deselectAll(nil); return }
        tableView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
    }
}

private enum DisplayTableEntry { case section(String); case display(DisplayPresentationRow) }
private final class AliasTextField: NSTextField { var rowID: String? }
private final class DisplayActionButton: NSButton { var rowID: String? }
private final class DisplayConnectionSwitch: ColoredSwitch { var rowID: String? }
private enum GeometryControlProperty { case displayMode, refreshRate, rotation }
private final class GeometryModePicker: NSPopUpButton { var display: EvaluatedDisplayKey? }
private final class GeometryRefreshPicker: NSPopUpButton { var display: EvaluatedDisplayKey? }
private final class GeometryRotationPicker: NSPopUpButton { var display: EvaluatedDisplayKey? }
private final class GeometryLockButton: NSButton {
    var display: EvaluatedDisplayKey?
    var property: GeometryControlProperty = .displayMode
}

// AppKit can inspect a nested status menu before sending menuNeedsUpdate.
final class DisplayColorMenu: NSMenu, NSMenuDelegate {
    private let runtime: DisplayManagingRuntime
    private let display: EvaluatedDisplayKey
    private weak var picker: NSPopUpButton?
    private var observedMode: DisplayColorMode?
    private var shownPreference: ColorPreference?

    init(runtime: DisplayManagingRuntime, display: EvaluatedDisplayKey, picker: NSPopUpButton? = nil) {
        self.runtime = runtime
        self.display = display
        self.picker = picker
        super.init(title: "色彩模式")
        autoenablesItems = false
        delegate = self
        if let picker {
            picker.menu = self
            picker.setAccessibilityLabel(title)
            picker.target = self
            picker.action = #selector(choose(_:))
        }
        reload()
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func menuNeedsUpdate(_ menu: NSMenu) { reload() }

    private func reload() {
        removeAllItems()
        let status = runtime.status
        shownPreference = status.colorPreference(for: display)
        observedMode = nil
        do {
            let modes = try runtime.colorModes(for: display)
            observedMode = modes.current
            var selected: NSMenuItem?
            for mode in modes.options {
                let item = addItem(withTitle: mode.title, action: #selector(choose(_:)), keyEquivalent: "")
                item.representedObject = mode
                item.target = self
                item.isEnabled = shownPreference == nil
                if mode == modes.current {
                    selected = item
                    item.state = .on
                }
            }
            picker?.select(selected)
            // A disabled pop-up cannot reopen to discover options after link negotiation.
            picker?.isEnabled = shownPreference == nil
            if modes.options.count == 1 {
                addItem(withTitle: "当前连接没有其他可用模式", action: nil, keyEquivalent: "").isEnabled = false
            }
        } catch {
            addItem(withTitle: error.localizedDescription, action: nil, keyEquivalent: "").isEnabled = false
            picker?.selectItem(at: 0)
            picker?.isEnabled = shownPreference == nil
        }
        guard picker == nil else { return }
        addItem(.separator())
        let lock = addItem(withTitle: "锁定当前色彩模式", action: #selector(toggleLock), keyEquivalent: "")
        lock.target = self
        lock.state = shownPreference == nil ? .off : .on
        lock.isEnabled = shownPreference != nil || (observedMode != nil && status.inventory.hasUniqueActiveDisplay(display))
        if let preference = shownPreference {
            addItem(withTitle: "首选：\(preference.title)", action: nil, keyEquivalent: "").isEnabled = false
            let fallback = addItem(withTitle: "首选不可用时允许降级", action: #selector(toggleFallback), keyEquivalent: "")
            fallback.target = self
            fallback.state = preference.allowsFallback ? .on : .off
            fallback.toolTip = Self.fallbackHint
            if let warning = display.stableIdentity.flatMap({ status.colorWarnings[$0] }) {
                addItem(withTitle: warning, action: nil, keyEquivalent: "").isEnabled = false
            }
        } else if !status.inventory.hasUniqueActiveDisplay(display) {
            addItem(withTitle: "缺少唯一硬件标识，无法锁定", action: nil, keyEquivalent: "").isEnabled = false
        }
    }

    static let fallbackHint = "先尝试 8-bit SDR RGB 全范围，再尝试 8-bit SDR YCbCr 4:4:4；均不可用时保留当前模式。"

    func protectionControls() -> NSView {
        let status = runtime.status
        let lock = NSButton(checkboxWithTitle: "锁定当前色彩模式", target: self, action: #selector(toggleLock))
        lock.state = shownPreference == nil ? .off : .on
        lock.isEnabled = shownPreference != nil || (observedMode != nil && status.inventory.hasUniqueActiveDisplay(display))
        let stack = NSStackView(views: [lock])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = InterfaceMetrics.space1
        if let preference = shownPreference {
            let fallback = NSButton(checkboxWithTitle: "首选不可用时允许降级", target: self, action: #selector(toggleFallback))
            fallback.state = preference.allowsFallback ? .on : .off
            fallback.toolTip = "\(Self.fallbackHint)\n首选：\(preference.title)"
            stack.addArrangedSubview(fallback)
            if let warning = display.stableIdentity.flatMap({ status.colorWarnings[$0] }) {
                let label = makeLabel(warning, style: .secondary)
                label.textColor = InterfaceColors.warning
                stack.addArrangedSubview(label)
            }
        } else if !status.inventory.hasUniqueActiveDisplay(display) {
            lock.toolTip = "缺少唯一硬件标识，无法锁定"
        }
        return stack
    }

    @objc private func toggleLock() {
        savePreference(shownPreference == nil ? observedMode?.preference : nil)
    }

    @objc private func toggleFallback() {
        guard var preference = shownPreference else { return }
        preference.allowsFallback.toggle()
        savePreference(preference)
    }

    private func savePreference(_ preference: ColorPreference?) {
        do {
            guard runtime.status.colorPreference(for: display) == shownPreference else { throw DisplayColorModeError.stale }
            try runtime.setColorPreference(preference, for: display)
        } catch {
            showPresentationError(error, message: "无法更新色彩模式锁定", in: picker?.window)
            _ = try? runtime.refresh()
        }
        reload()
    }

    @objc private func choose(_ sender: AnyObject) {
        let item = (sender as? NSMenuItem) ?? picker?.selectedItem
        guard let mode = item?.representedObject as? DisplayColorMode else { return }
        picker?.isEnabled = false
        Task { @MainActor in
            do {
                try await runtime.setColorMode(mode, for: display)
            } catch {
                showPresentationError(error, message: "色彩模式切换未完成", in: picker?.window)
            }
            reload()
        }
    }
}

final class DisplayGeometryMenu: NSMenu, NSMenuDelegate {
    enum Kind {
        case displayMode
        case refreshRate
        case rotation

        var title: String {
            switch self {
            case .displayMode: return "显示模式"
            case .refreshRate: return "刷新率"
            case .rotation: return "旋转"
            }
        }

        var lockTitle: String {
            switch self {
            case .displayMode: return "锁定当前显示模式"
            case .refreshRate: return "锁定当前刷新率"
            case .rotation: return "锁定当前旋转"
            }
        }
    }

    private let runtime: DisplayManagingRuntime
    private let display: EvaluatedDisplayKey
    private let kind: Kind

    init(runtime: DisplayManagingRuntime, display: EvaluatedDisplayKey, kind: Kind) {
        self.runtime = runtime
        self.display = display
        self.kind = kind
        super.init(title: kind.title)
        autoenablesItems = false
        delegate = self
        reload()
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func menuNeedsUpdate(_ menu: NSMenu) { reload() }

    private func isLocked(_ status: AutomationRuntimeStatus) -> Bool {
        switch kind {
        case .displayMode: return status.displayModePreference(for: display) != nil
        case .refreshRate: return status.refreshRatePreference(for: display) != nil
        case .rotation: return status.rotationPreference(for: display) != nil
        }
    }

    private func reload() {
        removeAllItems()
        let status = runtime.status
        let locked = isLocked(status)
        let modePreference = status.displayModePreference(for: display)
        let refreshPreference = status.refreshRatePreference(for: display)
        let rotationPreference = status.rotationPreference(for: display)
        let geometry: DisplayGeometry?
        do {
            geometry = try runtime.displayGeometry(for: display)
        } catch {
            geometry = nil
            let unavailable = addItem(
                withTitle: error.localizedDescription,
                action: nil,
                keyEquivalent: ""
            )
            unavailable.isEnabled = false
        }
        if let geometry {
            switch kind {
            case .displayMode:
                let selectedPreference = modePreference ?? geometry.current.preference
                for option in geometry.resolutionOptions {
                    let item = addItem(withTitle: option.title, action: #selector(chooseResolution(_:)), keyEquivalent: "")
                    item.representedObject = option
                    item.target = self
                    item.state = option == selectedPreference ? .on : .off
                    item.isEnabled = !locked
                }
            case .refreshRate:
                let rates = geometry.refreshRateOptions(for: geometry.current.preference)
                let selectedRate = refreshPreference ?? geometry.current.refreshRate
                for rate in rates {
                    let item = addItem(withTitle: DisplayGeometryText.refreshRate(rate), action: #selector(chooseRefresh(_:)), keyEquivalent: "")
                    item.representedObject = NSNumber(value: rate)
                    item.target = self
                    item.state = abs(rate - selectedRate) < 0.01 ? .on : .off
                    item.isEnabled = !locked
                }
                if rates.isEmpty {
                    let empty = addItem(withTitle: "当前模式没有可选刷新率", action: nil, keyEquivalent: "")
                    empty.isEnabled = false
                }
            case .rotation:
                if geometry.supportsRotation {
                    let selectedRotation = rotationPreference ?? geometry.rotationDegrees
                    for degrees in DisplayGeometryText.rotations {
                        let item = addItem(withTitle: DisplayGeometryText.rotation(degrees), action: #selector(chooseRotation(_:)), keyEquivalent: "")
                        item.representedObject = NSNumber(value: degrees)
                        item.target = self
                        item.state = abs(degrees - selectedRotation) < 0.5 ? .on : .off
                        item.isEnabled = !locked
                    }
                } else {
                    let unavailable = addItem(withTitle: "旋转控制不可用", action: nil, keyEquivalent: "")
                    unavailable.isEnabled = false
                }
            }
        }
        addItem(.separator())
        let lock = addItem(withTitle: kind.lockTitle, action: #selector(toggleLock), keyEquivalent: "")
        lock.target = self
        lock.state = locked ? .on : .off
        let canLock: Bool
        switch kind {
        case .rotation:
            canLock = geometry?.supportsRotation == true && status.inventory.hasUniqueActiveDisplay(display)
        default:
            canLock = geometry != nil && status.inventory.hasUniqueActiveDisplay(display)
        }
        lock.isEnabled = locked || canLock
        if let identity = display.stableIdentity, let warning = status.geometryWarnings[identity] {
            let warningItem = addItem(withTitle: warning, action: nil, keyEquivalent: "")
            warningItem.isEnabled = false
        }
    }

    @objc private func chooseResolution(_ sender: NSMenuItem) {
        guard let preference = sender.representedObject as? DisplayModePreference else { return }
        Task { @MainActor in
            do {
                let geometry = try runtime.displayGeometry(for: display)
                guard let target = geometry.mode(
                    for: preference,
                    refreshRate: runtime.status.refreshRatePreference(for: display),
                    preferredRefreshRate: geometry.current.refreshRate
                ) else { throw DisplayGeometryError.stale }
                try await runtime.setDisplayMode(target, for: display)
            } catch {
                showPresentationError(error, message: "显示模式切换未完成", in: nil)
            }
        }
    }

    @objc private func chooseRefresh(_ sender: NSMenuItem) {
        guard let rate = (sender.representedObject as? NSNumber)?.doubleValue else { return }
        Task { @MainActor in
            do {
                try await runtime.setRefreshRate(rate, for: display)
            } catch {
                showPresentationError(error, message: "刷新率切换未完成", in: nil)
            }
        }
    }

    @objc private func chooseRotation(_ sender: NSMenuItem) {
        guard let degrees = (sender.representedObject as? NSNumber)?.doubleValue else { return }
        Task { @MainActor in
            do {
                try await runtime.setRotation(degrees, for: display)
            } catch {
                showPresentationError(error, message: "旋转变更未完成", in: nil)
            }
        }
    }

    @objc private func toggleLock() {
        let status = runtime.status
        do {
            switch kind {
            case .displayMode:
                if status.displayModePreference(for: display) != nil {
                    try runtime.setDisplayModePreference(nil, for: display)
                } else {
                    let geometry = try runtime.displayGeometry(for: display)
                    try runtime.setDisplayModePreference(geometry.current.preference, for: display)
                }
            case .refreshRate:
                if status.refreshRatePreference(for: display) != nil {
                    try runtime.setRefreshRatePreference(nil, for: display)
                } else {
                    let geometry = try runtime.displayGeometry(for: display)
                    guard geometry.current.refreshRate > 0 else { throw DisplayGeometryError.stale }
                    try runtime.setRefreshRatePreference(geometry.current.refreshRate, for: display)
                }
            case .rotation:
                if status.rotationPreference(for: display) != nil {
                    try runtime.setRotationPreference(nil, for: display)
                } else {
                    let geometry = try runtime.displayGeometry(for: display)
                    guard geometry.supportsRotation else { throw DisplayGeometryError.rotationUnavailable }
                    try runtime.setRotationPreference(geometry.rotationDegrees, for: display)
                }
            }
        } catch {
            showPresentationError(error, message: "无法更新显示锁定", in: nil)
        }
        reload()
    }
}

final class DisplaysPageViewController: NSViewController, NSTableViewDataSource, NSTableViewDelegate, NSTextFieldDelegate {
    let viewModel: DisplaysViewModel
    private let onLastActiveSafetyBlock: () -> Void
    private let tableView = NSTableView()
    private let detailStack = FlippedStackView()
    private let restoreAllButton = NSButton(title: PresentationText.restoreAllTitle, target: nil, action: nil)
    private let recoveryExplanation = makeLabel("", style: .secondary)
    private var entries: [DisplayTableEntry] = []
    private var selectedRowID: String?

    init(runtime: DisplayManagingRuntime, onLastActiveSafetyBlock: @escaping () -> Void) {
        viewModel = DisplaysViewModel(runtime: runtime)
        self.onLastActiveSafetyBlock = onLastActiveSafetyBlock
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func loadView() {
        let split = NSSplitView()
        split.isVertical = true
        split.dividerStyle = .thin
        split.addArrangedSubview(buildDisplayList())
        split.addArrangedSubview(buildDetails())
        split.setHoldingPriority(.defaultHigh, forSubviewAt: 0)
        view = split
        rebuildEntries()
        selectDefaultRowIfNeeded()
        tableView.reloadData()
        restoreSelection()
        rebuildDetails()
        updateRecoveryControls()
    }

    func refreshFromRuntime() {
        guard isViewLoaded else { return }
        rebuildEntries()
        selectDefaultRowIfNeeded()
        tableView.reloadData()
        restoreSelection()
        rebuildDetails()
        updateRecoveryControls()
    }

    func select(rowID: String) {
        guard viewModel.row(id: rowID) != nil else { return }
        selectedRowID = rowID
        guard isViewLoaded else { return }
        rebuildEntries()
        tableView.reloadData()
        restoreSelection()
        rebuildDetails()
    }

    private func buildDisplayList() -> NSView {
        let container = NSView()
        let refresh = makeIconButton(
            systemName: "arrow.clockwise",
            label: "刷新显示器状态",
            target: self,
            action: #selector(refreshClicked)
        )
        refresh.controlSize = .small
        refresh.toolTip = "刷新显示器状态"
        let headingRow = NSStackView(views: [makeSpacerView(), refresh])
        headingRow.orientation = .horizontal
        headingRow.alignment = .centerY
        headingRow.spacing = InterfaceMetrics.space2
        let legend = makeLegend()
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        tableView.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("display")))
        tableView.headerView = nil
        tableView.delegate = self
        tableView.dataSource = self
        tableView.rowHeight = InterfaceMetrics.space6 + InterfaceMetrics.space5
        tableView.intercellSpacing = NSSize(width: 0, height: 2)
        tableView.backgroundColor = .clear
        tableView.selectionHighlightStyle = .regular
        scroll.documentView = tableView
        restoreAllButton.target = self
        restoreAllButton.action = #selector(restoreAllClicked)
        restoreAllButton.toolTip = "先确认每台可恢复显示器，再批量恢复。"
        updateRecoveryControls()
        for child in [headingRow, legend, scroll, recoveryExplanation, restoreAllButton] {
            child.translatesAutoresizingMaskIntoConstraints = false
            container.addSubview(child)
        }
        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: InterfaceMetrics.displaysListWidth),
            headingRow.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: InterfaceMetrics.space4),
            headingRow.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            headingRow.topAnchor.constraint(equalTo: container.topAnchor, constant: InterfaceMetrics.space4),
            legend.leadingAnchor.constraint(equalTo: headingRow.leadingAnchor),
            legend.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            legend.topAnchor.constraint(equalTo: headingRow.bottomAnchor, constant: InterfaceMetrics.space2),
            scroll.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: legend.bottomAnchor, constant: InterfaceMetrics.space2),
            scroll.bottomAnchor.constraint(equalTo: recoveryExplanation.topAnchor, constant: -InterfaceMetrics.space2),
            recoveryExplanation.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: InterfaceMetrics.space4),
            recoveryExplanation.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            recoveryExplanation.bottomAnchor.constraint(equalTo: restoreAllButton.topAnchor, constant: -InterfaceMetrics.space1),
            restoreAllButton.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: InterfaceMetrics.space4),
            restoreAllButton.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -InterfaceMetrics.space4),
            restoreAllButton.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -InterfaceMetrics.space4)
        ])
        return container
    }

    private func makeLegend() -> NSView {
        let items: [(String, DisplayStatusTone)] = [
            ("活动", .active), ("在线", .online), ("关闭/待恢复", .warning), ("未观察到", .historical)
        ]
        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = InterfaceMetrics.space2
        for (title, tone) in items {
            let dot = StatusDotView(tone: tone, diameter: 7, accessibilityLabel: title)
            let label = makeLabel(title, style: .secondary)
            label.font = .systemFont(ofSize: NSFont.smallSystemFontSize - 1)
            let item = NSStackView(views: [dot, label])
            item.orientation = .horizontal
            item.alignment = .centerY
            item.spacing = 3
            stack.addArrangedSubview(item)
        }
        stack.toolTip = "绿色：活动且可绘制；蓝色：在线；橙色：由本应用关闭或恢复待确认；红色：恢复异常；灰色：当前未观察到。"
        return stack
    }

    private func updateRecoveryControls() {
        let plan = viewModel.runtime.status.recoveryPlan
        restoreAllButton.isEnabled = !plan.isEmpty
        restoreAllButton.isHidden = plan.isEmpty
        recoveryExplanation.isHidden = plan.isEmpty
        recoveryExplanation.stringValue = plan.isEmpty
            ? PresentationText.noRecoverableDisplays
            : "可恢复 \(plan.targets.count) 台显示器"
    }

    private func buildDetails() -> NSView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        detailStack.orientation = .vertical
        detailStack.alignment = .leading
        detailStack.spacing = InterfaceMetrics.space4
        detailStack.edgeInsets = NSEdgeInsets(
            top: InterfaceMetrics.space4,
            left: InterfaceMetrics.space5,
            bottom: InterfaceMetrics.space5,
            right: InterfaceMetrics.space5
        )
        detailStack.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = detailStack
        NSLayoutConstraint.activate([
            detailStack.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            detailStack.widthAnchor.constraint(greaterThanOrEqualToConstant: InterfaceMetrics.editorMinimumWidth)
        ])
        return scroll
    }

    private func rebuildEntries() {
        entries = []
        if !viewModel.currentRows.isEmpty {
            entries.append(.section("当前"))
            entries.append(contentsOf: viewModel.currentRows.map(DisplayTableEntry.display))
        }
        if !viewModel.historicalRows.isEmpty {
            entries.append(.section("历史记录"))
            entries.append(contentsOf: viewModel.historicalRows.map(DisplayTableEntry.display))
        }
    }

    private func selectDefaultRowIfNeeded() {
        if let selectedRowID, viewModel.row(id: selectedRowID) != nil { return }
        selectedRowID = viewModel.currentRows.first?.id ?? viewModel.rows.first?.id
    }

    private func rebuildDetails() {
        clearArrangedSubviews(detailStack)
        guard let selectedRowID, let row = viewModel.row(id: selectedRowID) else {
            detailStack.addArrangedSubview(makeLabel("选择一台显示器", style: .title))
            return
        }

        func addFullWidth(_ view: NSView) {
            detailStack.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: detailStack.widthAnchor, constant: -InterfaceMetrics.space5 * 2).isActive = true
        }

        let header = NSStackView()
        header.orientation = .horizontal
        header.alignment = .centerY
        header.spacing = InterfaceMetrics.space3
        header.addArrangedSubview(makeDisplayIcon(for: row, size: 28))
        let titleColumn = NSStackView()
        titleColumn.orientation = .vertical
        titleColumn.alignment = .leading
        titleColumn.spacing = InterfaceMetrics.space1
        let titleRow = NSStackView()
        titleRow.orientation = .horizontal
        titleRow.alignment = .centerY
        titleRow.spacing = InterfaceMetrics.space2
        titleRow.addArrangedSubview(makeLabel(row.title, style: .title))
        if row.isMain {
            titleRow.addArrangedSubview(TagView(text: "主", color: .controlAccentColor, fontSize: 10))
        }
        titleColumn.addArrangedSubview(titleRow)
        titleColumn.addArrangedSubview(makeStatusTag(row.stateSummary, tone: row.statusTone))
        header.addArrangedSubview(titleColumn)
        header.addArrangedSubview(makeSpacerView())
        if !row.isHistorical {
            header.addArrangedSubview(makeConnectionControl(for: row))
        }
        header.toolTip = detailSummary(for: row)
        addFullWidth(header)

        if let hint = connectionHint(for: row), row.recoveryEvidence != nil || row.manualAction == nil {
            let hintLabel = makeLabel(hint, style: .secondary)
            hintLabel.maximumNumberOfLines = 2
            addFullWidth(hintLabel)
        }

        if let display = row.geometryTarget {
            addFullWidth(makeGeometryCard(for: display))
        }

        if let display = row.colorModeTarget {
            let (colorCard, colorContent) = makeDetailCard(title: "色彩模式", systemImage: "paintpalette")
            let picker = NSPopUpButton(frame: .zero, pullsDown: false)
            let menu = DisplayColorMenu(runtime: viewModel.runtime, display: display, picker: picker)
            picker.toolTip = "只改信号格式，切换会暂停自动化。"
            let pickerRow = NSStackView()
            pickerRow.orientation = .horizontal
            pickerRow.alignment = .centerY
            pickerRow.spacing = InterfaceMetrics.space3
            pickerRow.addArrangedSubview(picker)
            pickerRow.addArrangedSubview(makeSpacerView())
            colorContent.addArrangedSubview(pickerRow)
            pickerRow.widthAnchor.constraint(equalTo: colorContent.widthAnchor).isActive = true
            let controls = menu.protectionControls()
            colorContent.addArrangedSubview(controls)
            controls.widthAnchor.constraint(equalTo: colorContent.widthAnchor).isActive = true
            addFullWidth(colorCard)
        }

        let (nameCard, nameContent) = makeDetailCard(title: "名称", systemImage: "tag")
        let alias = AliasTextField(string: row.alias ?? "")
        alias.placeholderString = "别名"
        alias.rowID = row.id
        alias.delegate = self
        alias.isEnabled = row.target != nil
        alias.toolTip = row.target == nil ? "缺少可靠厂商与型号标识，不能保存别名。" : "显示器别名"
        alias.widthAnchor.constraint(equalToConstant: InterfaceMetrics.controlWidth * 2).isActive = true
        nameContent.addArrangedSubview(alias)
        addFullWidth(nameCard)

        if row.isHistorical {
            let forget = DisplayActionButton(title: "遗忘…", target: self, action: #selector(forgetClicked(_:)))
            forget.image = makeSymbolImage("trash", pointSize: 12, weight: .medium)
            forget.imagePosition = .imageLeading
            forget.bezelStyle = .rounded
            forget.contentTintColor = InterfaceColors.destructive
            forget.toolTip = "\(row.forgetExplanation)\n遗忘此历史显示器…"
            forget.setAccessibilityLabel("遗忘此历史显示器")
            forget.rowID = row.id
            forget.isEnabled = row.canForget
            detailStack.addArrangedSubview(forget)
        }
    }

    private func makeGeometryCard(for display: EvaluatedDisplayKey) -> NSBox {
        let status = viewModel.runtime.status
        let modePreference = status.displayModePreference(for: display)
        let refreshPreference = status.refreshRatePreference(for: display)
        let rotationPreference = status.rotationPreference(for: display)
        let geometry: DisplayGeometry?
        let geometryError: Error?
        do {
            geometry = try viewModel.runtime.displayGeometry(for: display)
            geometryError = nil
        } catch {
            geometry = nil
            geometryError = error
        }

        let (card, content) = makeDetailCard(title: "显示模式", systemImage: "aspectratio")

        let modePicker = GeometryModePicker(frame: .zero, pullsDown: false)
        modePicker.display = display
        modePicker.target = self
        modePicker.action = #selector(geometryModeChanged(_:))
        modePicker.setAccessibilityLabel("显示模式")
        configureGeometryPickerWidth(modePicker, width: 240)
        if let geometry {
            let options = geometry.resolutionOptions
            for option in options {
                modePicker.addItem(withTitle: option.title)
                modePicker.item(at: modePicker.numberOfItems - 1)?.representedObject = option
            }
            if let index = options.firstIndex(of: geometry.current.preference) {
                modePicker.selectItem(at: index)
            }
            modePicker.isEnabled = modePreference == nil && !options.isEmpty
        } else {
            modePicker.addItem(withTitle: geometryError?.localizedDescription ?? DisplayGeometryError.unavailable.localizedDescription)
            modePicker.selectItem(at: 0)
            modePicker.isEnabled = false
        }
        let modeLock = makeGeometryLockButton(
            display: display,
            property: .displayMode,
            locked: modePreference != nil,
            enabled: modePreference != nil || (geometry != nil && status.inventory.hasUniqueActiveDisplay(display)),
            label: "显示模式"
        )
        content.addArrangedSubview(geometryRow(title: "模式", picker: modePicker, lock: modeLock))

        let refreshPicker = GeometryRefreshPicker(frame: .zero, pullsDown: false)
        refreshPicker.display = display
        refreshPicker.target = self
        refreshPicker.action = #selector(geometryRefreshChanged(_:))
        refreshPicker.setAccessibilityLabel("刷新率")
        configureGeometryPickerWidth(refreshPicker, width: 180)
        if let geometry {
            let rates = geometry.refreshRateOptions(for: geometry.current.preference)
            for rate in rates {
                refreshPicker.addItem(withTitle: DisplayGeometryText.refreshRate(rate))
                refreshPicker.item(at: refreshPicker.numberOfItems - 1)?.representedObject = NSNumber(value: rate)
            }
            if let index = rates.firstIndex(where: { abs($0 - geometry.current.refreshRate) < 0.01 }) {
                refreshPicker.selectItem(at: index)
            } else if rates.isEmpty {
                refreshPicker.addItem(withTitle: "当前模式没有可选刷新率")
                refreshPicker.selectItem(at: 0)
                refreshPicker.isEnabled = false
            } else {
                refreshPicker.selectItem(at: 0)
            }
            refreshPicker.isEnabled = refreshPreference == nil && !rates.isEmpty
        } else {
            refreshPicker.addItem(withTitle: "当前不可用")
            refreshPicker.selectItem(at: 0)
            refreshPicker.isEnabled = false
        }
        let refreshLock = makeGeometryLockButton(
            display: display,
            property: .refreshRate,
            locked: refreshPreference != nil,
            enabled: refreshPreference != nil || (geometry != nil && status.inventory.hasUniqueActiveDisplay(display)),
            label: "刷新率"
        )
        content.addArrangedSubview(geometryRow(title: "刷新率", picker: refreshPicker, lock: refreshLock))

        let rotationPicker = GeometryRotationPicker(frame: .zero, pullsDown: false)
        rotationPicker.display = display
        rotationPicker.target = self
        rotationPicker.action = #selector(geometryRotationChanged(_:))
        rotationPicker.setAccessibilityLabel("旋转")
        configureGeometryPickerWidth(rotationPicker, width: 120)
        if let geometry, geometry.supportsRotation {
            for degrees in DisplayGeometryText.rotations {
                rotationPicker.addItem(withTitle: DisplayGeometryText.rotation(degrees))
                rotationPicker.item(at: rotationPicker.numberOfItems - 1)?.representedObject = NSNumber(value: degrees)
            }
            if let index = DisplayGeometryText.rotations.firstIndex(where: { abs($0 - geometry.rotationDegrees) < 0.5 }) {
                rotationPicker.selectItem(at: index)
            } else {
                rotationPicker.selectItem(at: 0)
            }
            rotationPicker.isEnabled = rotationPreference == nil
        } else {
            rotationPicker.addItem(withTitle: geometry?.supportsRotation == false ? "旋转控制不可用" : "当前不可用")
            rotationPicker.selectItem(at: 0)
            rotationPicker.isEnabled = false
        }
        let rotationLock = makeGeometryLockButton(
            display: display,
            property: .rotation,
            locked: rotationPreference != nil,
            enabled: rotationPreference != nil || (geometry?.supportsRotation == true && status.inventory.hasUniqueActiveDisplay(display)),
            label: "旋转"
        )
        content.addArrangedSubview(geometryRow(title: "旋转", picker: rotationPicker, lock: rotationLock))

        if let identity = display.stableIdentity, let warning = status.geometryWarnings[identity] {
            let warningLabel = makeLabel(warning, style: .secondary)
            warningLabel.textColor = InterfaceColors.warning
            warningLabel.maximumNumberOfLines = 2
            content.addArrangedSubview(warningLabel)
        }
        return card
    }

    private func configureGeometryPickerWidth(_ picker: NSPopUpButton, width: CGFloat) {
        picker.translatesAutoresizingMaskIntoConstraints = false
        picker.widthAnchor.constraint(equalToConstant: width).isActive = true
    }

    private func geometryRow(title: String, picker: NSPopUpButton, lock: GeometryLockButton) -> NSView {
        let caption = makeLabel(title, style: .secondary)
        caption.alignment = .right
        caption.translatesAutoresizingMaskIntoConstraints = false
        caption.widthAnchor.constraint(equalToConstant: 56).isActive = true
        let row = NSStackView(views: [caption, picker, lock, makeSpacerView()])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = InterfaceMetrics.space2
        row.translatesAutoresizingMaskIntoConstraints = false
        return row
    }

    private func makeGeometryLockButton(
        display: EvaluatedDisplayKey,
        property: GeometryControlProperty,
        locked: Bool,
        enabled: Bool,
        label: String
    ) -> GeometryLockButton {
        let button = GeometryLockButton(
            image: makeSymbolImage(locked ? "lock.fill" : "lock.open", pointSize: 12, weight: .medium),
            target: self,
            action: #selector(geometryLockToggled(_:))
        )
        button.display = display
        button.property = property
        button.isBordered = false
        button.contentTintColor = locked ? .controlAccentColor : InterfaceColors.secondaryText
        button.toolTip = locked ? "取消\(label)锁定" : "锁定当前\(label)"
        button.setAccessibilityLabel(button.toolTip ?? "")
        button.isEnabled = enabled
        button.translatesAutoresizingMaskIntoConstraints = false
        button.widthAnchor.constraint(equalToConstant: 24).isActive = true
        button.heightAnchor.constraint(equalToConstant: 24).isActive = true
        return button
    }

    @objc private func geometryModeChanged(_ sender: GeometryModePicker) {
        guard let display = sender.display,
              let preference = sender.selectedItem?.representedObject as? DisplayModePreference else { return }
        sender.isEnabled = false
        Task { @MainActor in
            do {
                let geometry = try viewModel.runtime.displayGeometry(for: display)
                guard let target = geometry.mode(
                    for: preference,
                    refreshRate: viewModel.runtime.status.refreshRatePreference(for: display),
                    preferredRefreshRate: geometry.current.refreshRate
                ) else { throw DisplayGeometryError.stale }
                try await viewModel.runtime.setDisplayMode(target, for: display)
            } catch {
                showPresentationError(error, message: "显示模式切换未完成", in: view.window)
            }
            refreshFromRuntime()
        }
    }

    @objc private func geometryRefreshChanged(_ sender: GeometryRefreshPicker) {
        guard let display = sender.display,
              let rate = (sender.selectedItem?.representedObject as? NSNumber)?.doubleValue else { return }
        sender.isEnabled = false
        Task { @MainActor in
            do {
                try await viewModel.runtime.setRefreshRate(rate, for: display)
            } catch {
                showPresentationError(error, message: "刷新率切换未完成", in: view.window)
            }
            refreshFromRuntime()
        }
    }

    @objc private func geometryRotationChanged(_ sender: GeometryRotationPicker) {
        guard let display = sender.display,
              let degrees = (sender.selectedItem?.representedObject as? NSNumber)?.doubleValue else { return }
        sender.isEnabled = false
        Task { @MainActor in
            do {
                try await viewModel.runtime.setRotation(degrees, for: display)
            } catch {
                showPresentationError(error, message: "旋转变更未完成", in: view.window)
            }
            refreshFromRuntime()
        }
    }

    @objc private func geometryLockToggled(_ sender: GeometryLockButton) {
        guard let display = sender.display else { return }
        let status = viewModel.runtime.status
        do {
            switch sender.property {
            case .displayMode:
                if status.displayModePreference(for: display) != nil {
                    try viewModel.runtime.setDisplayModePreference(nil, for: display)
                } else {
                    let geometry = try viewModel.runtime.displayGeometry(for: display)
                    try viewModel.runtime.setDisplayModePreference(geometry.current.preference, for: display)
                }
            case .refreshRate:
                if status.refreshRatePreference(for: display) != nil {
                    try viewModel.runtime.setRefreshRatePreference(nil, for: display)
                } else {
                    let geometry = try viewModel.runtime.displayGeometry(for: display)
                    guard geometry.current.refreshRate > 0 else { throw DisplayGeometryError.stale }
                    try viewModel.runtime.setRefreshRatePreference(geometry.current.refreshRate, for: display)
                }
            case .rotation:
                if status.rotationPreference(for: display) != nil {
                    try viewModel.runtime.setRotationPreference(nil, for: display)
                } else {
                    let geometry = try viewModel.runtime.displayGeometry(for: display)
                    guard geometry.supportsRotation else { throw DisplayGeometryError.rotationUnavailable }
                    try viewModel.runtime.setRotationPreference(geometry.rotationDegrees, for: display)
                }
            }
        } catch {
            showPresentationError(error, message: "无法更新显示锁定", in: view.window)
        }
        refreshFromRuntime()
    }

    private func makeConnectionControl(for row: DisplayPresentationRow) -> NSView {
        guard !row.isHistorical else {
            return makeLabel("未观察到", style: .secondary)
        }
        guard row.runtimeID != nil else {
            return makeLabel("无运行标识", style: .secondary)
        }
        if row.recoveryEvidence == .pendingConfirmation {
            let toggle = ColoredSwitch()
            toggle.controlSize = .small
            toggle.state = .on
            toggle.isEnabled = false
            toggle.setAccessibilityLabel("恢复待确认：\(row.title)")
            let confirm = DisplayActionButton(title: "确认恢复", target: self, action: #selector(manualActionClicked(_:)))
            confirm.rowID = row.id
            let stack = NSStackView(views: [toggle, confirm])
            stack.orientation = .vertical
            stack.alignment = .trailing
            stack.spacing = InterfaceMetrics.space1
            return stack
        }
        guard let action = row.manualAction else {
            let toggle = ColoredSwitch()
            toggle.controlSize = .small
            toggle.state = .off
            toggle.isEnabled = false
            toggle.setAccessibilityLabel("缺少可靠标识，无法操作")
            toggle.toolTip = connectionHint(for: row)
            return toggle
        }
        let toggle = DisplayConnectionSwitch()
        toggle.controlSize = .small
        toggle.state = action == .disable ? .on : .off
        toggle.rowID = row.id
        toggle.target = self
        toggle.action = #selector(connectionSwitchChanged(_:))
        toggle.setAccessibilityLabel("\(action == .disable ? "关闭" : "开启")：\(row.title)")
        toggle.toolTip = connectionHint(for: row)
        return toggle
    }

    private func connectionHint(for row: DisplayPresentationRow) -> String? {
        if row.isHistorical {
            return "历史记录不代表物理连接。"
        }
        if row.recoveryEvidence == .pendingConfirmation {
            return "上次关闭结果待确认，确认恢复后更新证据。"
        }
        if row.recoveryEvidence != nil {
            return "可能仍物理连接，开启会重新确认身份。"
        }
        switch row.state {
        case .active, .online:
            return row.manualAction == nil
                ? "缺少唯一标识，无法安全操作。"
                : "关闭后保留恢复证据，直到确认恢复。"
        case .disabledByThisAppConnectionUnknown:
            return "开启会重新启用此显示器。"
        case .notObserved:
            return nil
        }
    }

    private func detailSummary(for row: DisplayPresentationRow) -> String {
        var lines: [String] = []
        if let secondaryName = row.secondaryName { lines.append(secondaryName) }
        lines.append("\(row.kindName)\(row.isMain ? " · 主显示器" : "")")
        if let value = row.mode {
            lines.append("逻辑 \(value.logicalWidth)×\(value.logicalHeight) · 像素 \(value.pixelWidth)×\(value.pixelHeight) · 旋转 \(String(format: "%.0f°", value.rotationDegrees))")
            lines.append(value.refreshRate > 0 ? String(format: "刷新率 %.2f Hz", value.refreshRate) : "刷新率未知")
        } else {
            lines.append("当前不可观察")
        }
        if let mirror = row.mirrorsRuntimeID { lines.append("镜像到运行 ID \(mirror)") }
        lines.append("厂商 \(row.family.vendorID) · 型号 \(row.family.modelID)")
        if let stable = row.stableIdentity { lines.append("序列号 \(stable.serialNumber)") }
        lines.append("稳定标识 \(row.stableIdentitySummary)")
        if let runtimeID = row.runtimeID { lines.append("运行 ID \(runtimeID)") }
        return lines.joined(separator: "\n")
    }

    func numberOfRows(in tableView: NSTableView) -> Int { entries.count }

    func tableView(_ tableView: NSTableView, isGroupRow row: Int) -> Bool {
        entries.indices.contains(row) && { if case .section = entries[row] { return true }; return false }()
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        entries.indices.contains(row) && { if case .display = entries[row] { return true }; return false }()
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        DisplayTableRowView()
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row index: Int) -> NSView? {
        guard entries.indices.contains(index) else { return nil }
        switch entries[index] {
        case .section(let title):
            let label = makeLabel(title, style: .secondary)
            label.font = .systemFont(ofSize: NSFont.smallSystemFontSize, weight: .semibold)
            return label
        case .display(let row):
            let titleLabel = makeLabel(row.title, style: .body)
            titleLabel.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .medium)
            titleLabel.maximumNumberOfLines = 1
            titleLabel.lineBreakMode = .byTruncatingTail
            titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            let titleRow = NSStackView(views: [titleLabel])
            titleRow.orientation = .horizontal
            titleRow.alignment = .centerY
            titleRow.spacing = InterfaceMetrics.space1
            if row.isMain {
                titleRow.addArrangedSubview(TagView(text: "主", color: .controlAccentColor, fontSize: 9))
            }
            let detailLabel = makeLabel("\(row.kindName) · \(row.stateSummary)", style: .secondary)
            detailLabel.maximumNumberOfLines = 1
            detailLabel.lineBreakMode = .byTruncatingTail
            detailLabel.textColor = InterfaceColors.statusColor(row.statusTone)
            detailLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            let textStack = NSStackView(views: [titleRow, detailLabel])
            textStack.orientation = .vertical
            textStack.alignment = .leading
            textStack.spacing = 2
            textStack.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            let stack = NSStackView(views: [
                StatusDotView(tone: row.statusTone, diameter: 10, accessibilityLabel: row.stateSummary),
                makeDisplayIcon(for: row, size: 17),
                textStack
            ])
            stack.orientation = .horizontal
            stack.alignment = .centerY
            stack.spacing = InterfaceMetrics.space2
            stack.edgeInsets = NSEdgeInsets(top: 4, left: 6, bottom: 4, right: 8)
            return stack
        }
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        let index = tableView.selectedRow
        guard entries.indices.contains(index), case .display(let row) = entries[index] else {
            selectedRowID = nil
            rebuildDetails()
            return
        }
        selectedRowID = row.id
        rebuildDetails()
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        guard let field = obj.object as? AliasTextField, let rowID = field.rowID else { return }
        do {
            _ = try viewModel.setAlias(field.stringValue, for: rowID)
            selectedRowID = rowID
            refreshFromRuntime()
        } catch {
            showPresentationError(error, message: "无法保存显示器别名", in: view.window)
        }
    }

    @objc private func refreshClicked() {
        do {
            CoreGraphicsDisplayAdapter.refreshColorDisplays()
            _ = try viewModel.refresh()
            refreshFromRuntime()
        } catch {
            showPresentationError(error, message: "无法刷新显示器状态", in: view.window)
        }
    }

    @objc private func restoreAllClicked() {
        runDisplayRecoveryFlow(runtime: viewModel.runtime, in: view.window)
        refreshFromRuntime()
    }

    @objc private func connectionSwitchChanged(_ sender: DisplayConnectionSwitch) {
        guard let rowID = sender.rowID, let row = viewModel.row(id: rowID), let action = row.manualAction else {
            refreshFromRuntime()
            return
        }
        let requested: DisplayAction = sender.state == .on ? .enable : .disable
        guard requested == action else {
            refreshFromRuntime()
            return
        }
        executeManualAction(for: rowID, action: action)
    }

    @objc private func manualActionClicked(_ sender: DisplayActionButton) {
        guard let rowID = sender.rowID, let row = viewModel.row(id: rowID), let action = row.manualAction else { return }
        executeManualAction(for: rowID, action: action)
    }

    private func executeManualAction(for rowID: String, action: DisplayAction) {
        guard let row = viewModel.row(id: rowID) else { return }
        if action == .disable {
            let confirmation = PresentationText.manualDisableConfirmation(displayName: row.title, isMain: row.isMain)
            let alert = NSAlert()
            alert.alertStyle = confirmation.isCritical ? .critical : .warning
            alert.messageText = confirmation.title
            alert.informativeText = confirmation.explanation
            alert.addButton(withTitle: confirmation.confirmTitle)
            alert.addButton(withTitle: "取消")
            guard alert.runModal() == .alertFirstButtonReturn else {
                refreshFromRuntime()
                return
            }
        }
        do {
            _ = try viewModel.performManualAction(for: rowID)
            refreshFromRuntime()
        } catch {
            if let coordinatorError = error as? AutomationCoordinatorError,
               case .lastActiveDisplay = coordinatorError {
                onLastActiveSafetyBlock()
            }
            showPresentationError(error, message: "显示器操作未完成", in: view.window)
            refreshFromRuntime()
        }
    }

    @objc private func forgetClicked(_ sender: DisplayActionButton) {
        guard let rowID = sender.rowID, let row = viewModel.row(id: rowID) else { return }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "遗忘“\(row.title)”？"
        alert.informativeText = "这只会删除历史记录和别名，不会尝试连接、开启或关闭显示器。"
        alert.addButton(withTitle: "遗忘")
        alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            _ = try viewModel.forget(rowID: rowID)
            selectedRowID = nil
            refreshFromRuntime()
        } catch {
            showPresentationError(error, message: "无法遗忘历史显示器", in: view.window)
        }
    }

    private func restoreSelection() {
        guard let selectedRowID, let index = entries.firstIndex(where: { if case .display(let row) = $0 { return row.id == selectedRowID }; return false }) else {
            tableView.deselectAll(nil)
            return
        }
        tableView.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
