import Cocoa
import ApplicationServices
import CoreGraphics

final class EdgeAgent: NSObject, NSApplicationDelegate {
    private var pollTimer: Timer?
    private var previousLeftButtonDown = false
    private var permissionPrompted = false
    private let edge: CGFloat = 25

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        requestAccessibilityOnce()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.025, repeats: true) { [weak self] _ in
            self?.pollMouse()
        }
        if let timer = pollTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        pollTimer?.invalidate()
    }

    private func requestAccessibilityOnce() {
        guard !AXIsProcessTrusted(), !permissionPrompted else { return }
        permissionPrompted = true
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    private func pollMouse() {
        let isDown = CGEventSource.buttonState(.combinedSessionState, button: .left)
        if previousLeftButtonDown && !isDown {
            snapIfAtEdge()
        }
        previousLeftButtonDown = isDown
    }

    private func snapIfAtEdge() {
        guard AXIsProcessTrusted(),
              let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier,
              let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }),
              let layout = layoutForMouse(NSEvent.mouseLocation, on: screen) else { return }

        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var value: CFTypeRef?
        var window: AXUIElement?

        if AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &value) == .success,
           let raw = value, CFGetTypeID(raw) == AXUIElementGetTypeID() {
            window = (raw as! AXUIElement)
        } else {
            value = nil
            if AXUIElementCopyAttributeValue(appElement, kAXMainWindowAttribute as CFString, &value) == .success,
               let raw = value, CFGetTypeID(raw) == AXUIElementGetTypeID() {
                window = (raw as! AXUIElement)
            }
        }

        guard let target = window else { return }
        setFrame(of: target, on: screen, layout: layout)
    }

    private enum Layout {
        case left, right, bottom, maximize
        case topLeft, topRight, bottomLeft, bottomRight
    }

    private func layoutForMouse(_ point: CGPoint, on screen: NSScreen) -> Layout? {
        let frame = screen.frame
        let nearLeft = point.x <= frame.minX + edge
        let nearRight = point.x >= frame.maxX - edge
        let nearBottom = point.y <= frame.minY + edge
        let nearTop = point.y >= frame.maxY - edge

        if nearLeft && nearTop { return .topLeft }
        if nearRight && nearTop { return .topRight }
        if nearLeft && nearBottom { return .bottomLeft }
        if nearRight && nearBottom { return .bottomRight }
        if nearLeft { return .left }
        if nearRight { return .right }
        if nearTop { return .maximize }
        if nearBottom { return .bottom }
        return nil
    }

    private func setFrame(of window: AXUIElement, on screen: NSScreen, layout: Layout) {
        let full = screen.visibleFrame
        let halfW = floor(full.width / 2)
        let halfH = floor(full.height / 2)
        let rect: CGRect

        switch layout {
        case .left:
            rect = CGRect(x: full.minX, y: full.minY, width: halfW, height: full.height)
        case .right:
            rect = CGRect(x: full.minX + halfW, y: full.minY, width: full.width - halfW, height: full.height)
        case .bottom:
            rect = CGRect(x: full.minX, y: full.minY, width: full.width, height: halfH)
        case .maximize:
            rect = full
        case .topLeft:
            rect = CGRect(x: full.minX, y: full.minY + halfH, width: halfW, height: full.height - halfH)
        case .topRight:
            rect = CGRect(x: full.minX + halfW, y: full.minY + halfH, width: full.width - halfW, height: full.height - halfH)
        case .bottomLeft:
            rect = CGRect(x: full.minX, y: full.minY, width: halfW, height: halfH)
        case .bottomRight:
            rect = CGRect(x: full.minX + halfW, y: full.minY, width: full.width - halfW, height: halfH)
        }

        let primaryTop = NSScreen.screens.first(where: { $0.frame.origin == .zero })?.frame.maxY
            ?? NSScreen.main?.frame.maxY ?? 0
        var position = CGPoint(x: rect.minX, y: primaryTop - rect.maxY)
        var size = CGSize(width: rect.width, height: rect.height)
        guard let positionValue = AXValueCreate(.cgPoint, &position),
              let sizeValue = AXValueCreate(.cgSize, &size) else { return }

        _ = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        _ = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
    }
}

let app = NSApplication.shared
let delegate = EdgeAgent()
app.delegate = delegate
app.run()
