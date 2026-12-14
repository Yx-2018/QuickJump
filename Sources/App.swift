import SwiftUI
import Carbon.HIToolbox

@main
struct QuickJumpApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

private final class JumpPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate {
    private let launcher = Launcher()
    private let panel = JumpPanel(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
    private lazy var status: NSStatusItem = {
        let name = "QuickJump"
        // New items can land behind the notch. Suggest a position from the right edge
        // only until AppKit saves a position chosen by the user with Command-drag.
        UserDefaults.standard.register(defaults: ["NSStatusItem Preferred Position \(name)": 325])
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = name
        return item
    }()
    private let statusMenu = NSMenu()
    private var hotKey: EventHotKeyRef?
    private var mouseMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        installMenus()
        installHotKey()
        launcher.dismiss = { [weak self] in self?.hidePanel() }
        launcher.resize = { [weak self] in self?.resize() }
        panel.title = "QuickJump"
        panel.isReleasedWhenClosed = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        // The clipboard picker can take focus without dismissing the launcher.
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        let host = NSHostingView(rootView: LauncherView(model: launcher))
        host.sizingOptions = []
        panel.contentView = host
        showPanel()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPanel()
        return true
    }

    private func resize(recenter: Bool = false) {
        // Clearing the search after orderOut must not lay out a hidden panel. showPanel sizes it again.
        guard recenter || panel.isVisible else { return }
        let size = NSSize(width: Layout.width, height: Layout.height(for: launcher))
        let mouseScreen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) }
        guard let screen = (recenter ? mouseScreen : panel.screen) ?? NSScreen.main else { return }
        let bounds = screen.visibleFrame
        var top = NSPoint(x: panel.frame.minX, y: panel.frame.maxY)
        if recenter {
            top.x = (bounds.midX - size.width / 2).rounded()
            top.y = (bounds.maxY - bounds.height * 0.24).rounded()
        }
        let y = max(bounds.minY, top.y - size.height)
        let frame = NSRect(origin: NSPoint(x: top.x, y: y), size: size)
        if frame != panel.frame { panel.setFrame(frame, display: true) }
    }

    @objc private func showPanel() {
        resize(recenter: true)
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        if mouseMonitor == nil {
            mouseMonitor = NSEvent.addGlobalMonitorForEvents(
                matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
            ) { [weak self] event in
                if let pid = event.cgEvent?.getIntegerValueField(.eventTargetUnixProcessID), pid > 0,
                   NSRunningApplication(processIdentifier: pid_t(pid))?.bundleIdentifier == "org.p0deje.Maccy" {
                    return
                }
                self?.hidePanel()
            }
        }
        // Reusing a live field editor preserves its insertion point and selection on reactivation.
        if launcher.editor == nil, launcher.settings == nil, let field = panel.initialFirstResponder as? NSTextField,
           field.currentEditor() == nil {
            panel.makeFirstResponder(field)
        }
    }

    @objc private func hidePanel() {
        if let mouseMonitor { NSEvent.removeMonitor(mouseMonitor); self.mouseMonitor = nil }
        panel.orderOut(nil)
        if launcher.settings != nil { launcher.settings = nil }
        if launcher.editor == nil && !launcher.input.isEmpty { launcher.input = "" }
    }

    @objc private func newLink() {
        if launcher.settings != nil { launcher.settings = nil }
        if launcher.editor == nil { launcher.edit() }
        if !panel.isKeyWindow { showPanel() }
    }

    @objc private func editLink() {
        if launcher.editor == nil, launcher.settings == nil, let link = launcher.selection { launcher.edit(link) }
    }

    @objc private func settings() {
        launcher.showSettings()
        if !panel.isKeyWindow { showPanel() }
    }

    @objc private func statusClick() {
        if NSApp.currentEvent?.type == .rightMouseUp, let button = status.button {
            if panel.isVisible { hidePanel() }
            statusMenu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY + 4), in: button)
        } else { togglePanel() }
    }

    private func togglePanel() {
        if panel.isKeyWindow { hidePanel() } else { showPanel() }
    }

    private func installMenus() {
        let button = status.button
        button?.image = NSImage(systemSymbolName: "arrow.up.right.square.fill", accessibilityDescription: "QuickJump")?
            .withSymbolConfiguration(.init(pointSize: 15, weight: .medium))
        button?.toolTip = "QuickJump"
        button?.target = self
        button?.action = #selector(statusClick)
        button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusMenu.addItem(withTitle: L("show"), action: #selector(showPanel), keyEquivalent: "").target = self
        statusMenu.addItem(withTitle: L("new.link"), action: #selector(newLink), keyEquivalent: "n").target = self
        statusMenu.addItem(.separator())
        statusMenu.addItem(withTitle: L("quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        // Accessory apps have no visible main menu; the responder chain still needs these key equivalents.
        let menu = NSMenu()
        let appMenu = NSMenu(title: "QuickJump")
        menu.addItem(withTitle: "QuickJump", action: nil, keyEquivalent: "").submenu = appMenu
        appMenu.addItem(withTitle: L("settings"), action: #selector(settings), keyEquivalent: ",").target = self
        appMenu.addItem(withTitle: L("new.link"), action: #selector(newLink), keyEquivalent: "n").target = self
        appMenu.addItem(withTitle: L("edit.link"), action: #selector(editLink), keyEquivalent: "e").target = self
        appMenu.addItem(withTitle: L("close"), action: #selector(hidePanel), keyEquivalent: "w").target = self
        appMenu.addItem(withTitle: L("quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = NSMenu(title: L("edit.menu"))
        menu.addItem(withTitle: edit.title, action: nil, keyEquivalent: "").submenu = edit
        edit.addItem(withTitle: L("undo"), action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: L("redo"), action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: L("cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: L("copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: L("paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: L("select.all"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        NSApp.mainMenu = menu
    }

    private func installHotKey() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let target = GetApplicationEventTarget()
        let result = InstallEventHandler(target, { _, _, _ in
            DispatchQueue.main.async { (NSApp.delegate as? AppDelegate)?.hotKeyPressed() }
            return noErr
        }, 1, &type, nil, nil)
        guard result == noErr else { launcher.message = L("shortcut.none"); return }
        launcher.applyHotKey = { [weak self] key in self?.register(key) == true }
        let preference = HotKey.preferred
        let choices = [preference] + [HotKey.standard, .backup].filter { $0 != preference }
        for key in choices {
            guard key.conflict == nil, register(key) else { continue }
            if key != preference { launcher.message = L("shortcut.fallback", preference.title, key.title) }
            return
        }
        launcher.message = L("shortcut.none")
    }

    private func hotKeyPressed() {
        if let draft = launcher.settings, draft.recording, let key = launcher.hotKey {
            draft.select(key)
        } else { togglePanel() }
    }

    private func register(_ key: HotKey) -> Bool {
        if key == launcher.hotKey { return true }
        // Keep the old shortcut working until the system accepts its replacement.
        var replacement: EventHotKeyRef?
        let id = EventHotKeyID(signature: 0x514A4D50, id: 1) // QJMP
        let result = RegisterEventHotKey(UInt32(key.code), UInt32(key.modifiers), id, GetApplicationEventTarget(),
                                         UInt32(kEventHotKeyExclusive), &replacement)
        guard result == noErr else { return false }
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = replacement
        launcher.hotKey = key
        status.button?.toolTip = "QuickJump  " + key.title
        statusMenu.item(at: 0)?.title = L("show") + "   " + key.title
        return true
    }
}
