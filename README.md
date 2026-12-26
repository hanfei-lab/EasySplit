# EasySplit

A lightweight menu-bar window tiling utility for Intel Macs, targeting macOS 10.15 Catalina and later.

## Features
- Half-screen left/right/top/bottom layouts
- Four corner quarter-screen layouts
- Center window
- Global shortcuts: Control + Option + Arrow keys; Control + Option + U/I/J/K
- Drag-to-edge snapping (requires Input Monitoring permission)
- Multiple display support (best-effort)
- Remembers the last layout and display name per app in preferences

## Permissions
Grant **Accessibility** permission to EasySplit in System Preferences → Security & Privacy → Privacy → Accessibility.
For drag-to-edge detection, also grant **Input Monitoring** permission if macOS requests it.

## Build
GitHub Actions builds an Intel x86_64 app with deployment target macOS 10.15. The app is ad-hoc signed (not Developer ID signed or notarized). On first launch, macOS may require right-click → Open.

## Limitations
- Window placement depends on each target app exposing standard Accessibility window attributes.
- "Remember last layout" stores the last layout/display per app; automatic restoration is not implemented yet.
- Drag snapping is triggered when the mouse is released close to a screen edge. It may not detect every application's custom title bar or fullscreen window.
