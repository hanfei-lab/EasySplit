import Cocoa
import Carbon
import CoreGraphics

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var hotKeyHandler: EventHandlerRef?
    private var hotKeys: [EventHotKeyRef] = []
    private let defaults = UserDefaults.standard
    private let edgeTriggerDistance: CGFloat = 30.0
    private var edgeTimer: Timer?
    private var wasLeftMouseDown = false
    private var mouseDownLocation: CGPoint?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildMenu()
        installHotKeys()
        startEdgeDetection()
    }

    func applicationWillTerminate(_ notification: Notification) {
        for hotKey in hotKeys { UnregisterEventHotKey(hotKey) }
        if let handler = hotKeyHandler { RemoveEventHandler(handler) }
    }

    private func buildMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let icon = NSImage(size: NSSize(width: 18, height: 18))
        icon.lockFocus()
        NSColor.black.setFill()
        let cells = [
            NSRect(x: 1, y: 10, width: 7, height: 7),
            NSRect(x: 10, y: 10, width: 7, height: 7),
            NSRect(x: 1, y: 1, width: 7, height: 7),
            NSRect(x: 10, y: 1, width: 7, height: 7)
        ]
        for rect in cells {
            NSBezierPath(roundedRect: rect, xRadius: 1.2, yRadius: 1.2).fill()
        }
        icon.unlockFocus()
        icon.isTemplate = true
        statusItem.button?.image = icon
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "左半屏  ⌃⌥←", action: #selector(left), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "右半屏  ⌃⌥→", action: #selector(right), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "上半屏  ⌃⌥↑", action: #selector(top), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "下半屏  ⌃⌥↓", action: #selector(bottom), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "左上四分屏  ⌃⌥U", action: #selector(topLeft), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "右上四分屏  ⌃⌥I", action: #selector(topRight), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "左下四分屏  ⌃⌥J", action: #selector(bottomLeft), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "右下四分屏  ⌃⌥K", action: #selector(bottomRight), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "居中窗口", action: #selector(center), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "开启辅助功能权限…", action: #selector(openAccessibilitySettings), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出 EasySplit", action: #selector(quit), keyEquivalent: "q"))
        for item in menu.items { item.target = self }
        statusItem.menu = menu
    }

    // Detect a completed window drag and apply the layout when the mouse is released
    // within 30 points of a display edge. This does not require Input Monitoring.
    private func startEdgeDetection() {
        edgeTimer?.invalidate()
        edgeTimer = Timer.scheduledTimer(withTimeInterval: 0.025, repeats: true) { [weak self] _ in
            self?.pollMouseForEdgeRelease()
        }
    }

    private func pollMouseForEdgeRelease() {
        let isDown = CGEventSource.buttonState(.combinedSessionState, button: .left)
        if isDown && !wasLeftMouseDown {
            wasLeftMouseDown = true
            mouseDownLocation = NSEvent.mouseLocation
            return
        }
        if !isDown && wasLeftMouseDown {
            wasLeftMouseDown = false
            let start = mouseDownLocation
            mouseDownLocation = nil
            let end = NSEvent.mouseLocation
            guard let start = start,
                  hypot(end.x - start.x, end.y - start.y) >= 8,
                  let layout = edgeLayout(at: end) else { return }
            apply(layout)
        }
    }

    private func edgeLayout(at point: CGPoint) -> Layout? {
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) else { return nil }
        let frame = screen.frame
        let nearLeft = point.x - frame.minX <= edgeTriggerDistance
        let nearRight = frame.maxX - point.x <= edgeTriggerDistance
        let nearBottom = point.y - frame.minY <= edgeTriggerDistance
        let nearTop = frame.maxY - point.y <= edgeTriggerDistance

        if nearTop && nearLeft { return .topLeft }
        if nearTop && nearRight { return .topRight }
        if nearBottom && nearLeft { return .bottomLeft }
        if nearBottom && nearRight { return .bottomRight }
        if nearLeft { return .left }
        if nearRight { return .right }
        if nearTop { return .top }
        if nearBottom { return .bottom }
        return nil
    }

    private func requestAccessibilityIfNeeded() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    @objc private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func left() { apply(.left) }
    @objc private func right() { apply(.right) }
    @objc private func top() { apply(.top) }
    @objc private func bottom() { apply(.bottom) }
    @objc private func topLeft() { apply(.topLeft) }
    @objc private func topRight() { apply(.topRight) }
    @objc private func bottomLeft() { apply(.bottomLeft) }
    @objc private func bottomRight() { apply(.bottomRight) }
    @objc private func center() { apply(.center) }

    private enum Layout: String {
        case left, right, top, bottom, topLeft, topRight, bottomLeft, bottomRight, center
    }

    private func installHotKeys() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let callback: EventHandlerProcPtr = { _, event, userData in
            guard let event = event, let userData = userData else { return noErr }
            var hotKeyID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            let delegate = Unmanaged<AppDelegate>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async { delegate.handleHotKey(hotKeyID.id) }
            return noErr
        }
        InstallEventHandler(GetApplicationEventTarget(), callback, 1, &spec, UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()), &hotKeyHandler)
        let keys: [(UInt32, UInt32)] = [(123, 1), (124, 2), (126, 3), (125, 4), (32, 5), (34, 6), (38, 7), (40, 8)]
        for (keyCode, identifier) in keys {
            var ref: EventHotKeyRef?
            var hotKeyID = EventHotKeyID(signature: OSType(0x4553504C), id: identifier)
            if RegisterEventHotKey(keyCode, UInt32(controlKey | optionKey), hotKeyID, GetApplicationEventTarget(), 0, &ref) == noErr, let ref = ref {
                hotKeys.append(ref)
            }
        }
    }

    private func handleHotKey(_ id: UInt32) {
        let layouts: [UInt32: Layout] = [1:.left, 2:.right, 3:.top, 4:.bottom, 5:.topLeft, 6:.topRight, 7:.bottomLeft, 8:.bottomRight]
        if let layout = layouts[id] { apply(layout) }
    }

    private func apply(_ layout: Layout) {
        guard AXIsProcessTrusted() else { requestAccessibilityIfNeeded(); return }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &value) == .success,
              let rawWindow = value, CFGetTypeID(rawWindow) == AXUIElementGetTypeID() else { return }
        setFrame(of: rawWindow as! AXUIElement, on: screenForWindow(rawWindow as! AXUIElement), layout: layout, pid: app.processIdentifier)
    }

    private func screenForWindow(_ window: AXUIElement) -> NSScreen {
        var pValue: CFTypeRef?
        var sValue: CFTypeRef?
        if AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &pValue) == .success,
           AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sValue) == .success,
           let p = pValue, let s = sValue {
            var point = CGPoint.zero
            var size = CGSize.zero
            AXValueGetValue(p as! AXValue, .cgPoint, &point)
            AXValueGetValue(s as! AXValue, .cgSize, &size)
            let primaryTop = NSScreen.screens.first(where: { $0.frame.origin == .zero })?.frame.maxY ?? NSScreen.main?.frame.maxY ?? 0
            let cocoaRect = CGRect(x: point.x, y: primaryTop - point.y - size.height, width: size.width, height: size.height)
            if let screen = NSScreen.screens.first(where: { $0.frame.intersects(cocoaRect) }) { return screen }
        }
        return NSScreen.main ?? NSScreen.screens[0]
    }

    private func setFrame(of window: AXUIElement, on screen: NSScreen, layout: Layout, pid: pid_t) {
        let full = screen.visibleFrame
        let halfW = floor(full.width / 2)
        let halfH = floor(full.height / 2)
        let rect: CGRect
        switch layout {
        case .left: rect = CGRect(x: full.minX, y: full.minY, width: halfW, height: full.height)
        case .right: rect = CGRect(x: full.minX + halfW, y: full.minY, width: full.width - halfW, height: full.height)
        case .top: rect = CGRect(x: full.minX, y: full.minY + halfH, width: full.width, height: full.height - halfH)
        case .bottom: rect = CGRect(x: full.minX, y: full.minY, width: full.width, height: halfH)
        case .topLeft: rect = CGRect(x: full.minX, y: full.minY + halfH, width: halfW, height: full.height - halfH)
        case .topRight: rect = CGRect(x: full.minX + halfW, y: full.minY + halfH, width: full.width - halfW, height: full.height - halfH)
        case .bottomLeft: rect = CGRect(x: full.minX, y: full.minY, width: halfW, height: halfH)
        case .bottomRight: rect = CGRect(x: full.minX + halfW, y: full.minY, width: full.width - halfW, height: halfH)
        case .center:
            let w = full.width * 0.7, h = full.height * 0.7
            rect = CGRect(x: full.midX - w/2, y: full.midY - h/2, width: w, height: h)
        }
        let primaryTop = NSScreen.screens.first(where: { $0.frame.origin == .zero })?.frame.maxY ?? NSScreen.main?.frame.maxY ?? 0
        var point = CGPoint(x: rect.minX, y: primaryTop - rect.maxY)
        var size = CGSize(width: rect.width, height: rect.height)
        guard let p = AXValueCreate(.cgPoint, &point), let s = AXValueCreate(.cgSize, &size) else { return }
        let positionResult = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, p)
        let sizeResult = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, s)
        if positionResult == .success || sizeResult == .success {
            if let bundle = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier {
                defaults.set(layout.rawValue, forKey: "lastLayout." + bundle)
                defaults.set(screen.localizedName, forKey: "lastScreen." + bundle)
            }
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
