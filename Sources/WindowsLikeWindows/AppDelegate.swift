import AppKit
import Carbon.HIToolbox
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let hotKeys = HotKeys()
    private let mover = WindowMover()
    private var statusItem: NSStatusItem?
    private let accessibilityItem = NSMenuItem(title: "", action: #selector(openAccessibilitySettings), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
    private var failedHotKeys: [String] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let modifiers = cmdKey | optionKey
        if !hotKeys.register(keyCode: kVK_LeftArrow, modifiers: modifiers, handler: { [mover] in mover.move(.left) }) {
            failedHotKeys.append("⌥⌘←")
        }
        if !hotKeys.register(keyCode: kVK_RightArrow, modifiers: modifiers, handler: { [mover] in mover.move(.right) }) {
            failedHotKeys.append("⌥⌘→")
        }

        installStatusItem()

        if !AccessibilityAccess.isGranted {
            AccessibilityAccess.prompt()
        }
    }

    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = "WindowsLikeWindows"
        item.button?.image = StatusIcon.image()

        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(disabled("⌥⌘←   Move left, then ½ → ⅓ → ⅔"))
        menu.addItem(disabled("⌥⌘→   Move right, then ½ → ⅓ → ⅔"))
        if !failedHotKeys.isEmpty {
            menu.addItem(disabled("Could not register \(failedHotKeys.joined(separator: " and "))"))
        }
        menu.addItem(.separator())
        accessibilityItem.target = self
        menu.addItem(accessibilityItem)
        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Windows Like Windows", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let granted = AccessibilityAccess.isGranted
        accessibilityItem.title = granted ? "Accessibility Access Granted" : "Grant Accessibility Access…"
        accessibilityItem.isEnabled = !granted
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    @objc private func openAccessibilitySettings() {
        AccessibilityAccess.prompt()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Could not change Launch at Login"
            alert.informativeText = error.localizedDescription
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }
}
