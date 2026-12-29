# EasySplit

EasySplit 是一款轻量级 macOS 菜单栏窗口分屏工具，面向 Intel Mac，支持 macOS 10.15 Catalina 及更高版本。你可以通过快捷键或将窗口拖动到屏幕边缘，快速完成窗口排列。

## 中文介绍

### 功能特点
- **左右、上下半屏布局**：将窗口快速排列到屏幕左侧、右侧、上半屏或下半屏。
- **四角四分屏布局**：将窗口放置在屏幕四个角落之一。
- **窗口居中**：快速将当前窗口移动到屏幕中央。
- **全局快捷键**：支持 Control + Option + 方向键，以及 Control + Option + U/I/J/K。
- **拖动至屏幕边缘分屏**：拖动窗口并在屏幕边缘附近松开鼠标，即可触发对应布局；边缘触发区域为 30 pt。
- **多显示器支持**：支持在多个显示器上进行窗口布局（具体效果取决于应用及系统环境）。
- **记忆布局**：在偏好设置中按应用记录上一次使用的布局和显示器名称。

### 权限说明
请在「系统偏好设置 → 安全性与隐私 → 隐私 → 辅助功能」中，为 EasySplit 授予**辅助功能**权限。

如果 macOS 提示需要「输入监控」权限，请按系统提示授权，以启用拖动边缘检测。

### 下载与使用
前往 [GitHub Releases](https://github.com/hanfei-lab/EasySplit/releases/latest) 下载最新 ZIP 安装包。解压后，打开文件夹并双击 `EasySplit.app` 即可运行，无需将应用移动到「应用程序」文件夹。

首次打开时，如果 macOS 阻止应用启动，可以在 Finder 中按住 Control 键并点击应用，选择「打开」。

### 构建说明
GitHub Actions 会构建 Intel x86_64 架构的应用，最低部署目标为 macOS 10.15。应用采用 ad-hoc 签名，未使用 Developer ID 签名，也未经 Apple 公证。

### 已知限制
- 窗口定位依赖目标应用提供标准的辅助功能窗口属性。
- 「记忆上一次布局」目前只记录每个应用上一次使用的布局和显示器，不会在启动时自动恢复窗口位置。
- 拖动分屏在鼠标于屏幕边缘附近松开时触发；部分应用的自定义标题栏或全屏窗口可能无法被正确识别。

---

## English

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
