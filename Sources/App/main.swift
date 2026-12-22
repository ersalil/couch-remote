// Couch Remote.app: menu bar version. Same engine as the Terminal tool (Core.swift).
import AppKit
import ApplicationServices
import ServiceManagement

let GITHUB = "https://github.com/ersalil/couch-remote"

func phoneURL() -> String? {
    guard Server.port != 0, let ip = lanIP() else { return nil }
    return "http://\(ip):\(Server.port)/?k=\(TOKEN)"
}

func qrImage(_ s: String, size: CGFloat) -> NSImage {
    let m = qrMatrix(s), n = m.count
    return NSImage(size: NSSize(width: size, height: size), flipped: true) { r in
        NSColor.white.setFill(); r.fill()
        guard n > 0 else { return true }
        let cell = r.width / CGFloat(n)
        NSColor(white: 0.04, alpha: 1).setFill()
        for (y, row) in m.enumerated() { for (x, on) in row.enumerated() where on {
            NSRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell, width: cell + 0.3, height: cell + 0.3).fill()
        } }
        return true
    }
}

func label(_ s: String, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor = .labelColor) -> NSTextField {
    let l = NSTextField(labelWithString: s)
    l.font = .systemFont(ofSize: size, weight: weight)
    l.textColor = color
    l.alignment = .center
    l.lineBreakMode = .byWordWrapping
    l.maximumNumberOfLines = 0
    return l
}

// MARK: - Login item

enum LoginItem {
    static var available: Bool { if #available(macOS 13, *) { return true } else { return false } }
    static var enabled: Bool {
        if #available(macOS 13, *) { return SMAppService.mainApp.status == .enabled }
        return false
    }
    static func set(_ on: Bool) {
        if #available(macOS 13, *) {
            do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
            catch { NSLog("Login item: \(error)") }
        }
    }
}

// MARK: - QR window

final class QRWindow: NSWindowController {
    let qr = NSImageView()
    let status = label("Waiting for your phone…", size: 13, weight: .medium, color: .secondaryLabelColor)
    let dot = NSView()
    let link = NSTextField(labelWithString: "")
    let accessRow = NSStackView()
    let accessOK = label("✓  Mouse & keyboard allowed", size: 12.5, color: .secondaryLabelColor)
    let steps = label("", size: 11.5, color: .secondaryLabelColor)
    let allow = NSButton(title: "Allow…", target: nil, action: nil)
    let srRow = NSStackView()
    let srOK = label("✓  Screen sharing allowed", size: 12.5, color: .secondaryLabelColor)
    let srSteps = label("", size: 11.5, color: .secondaryLabelColor)
    let srAllow = NSButton(title: "Allow…", target: nil, action: nil)
    let srReopen = NSButton(title: "Quit & Reopen", target: nil, action: nil)
    let loginBox = NSButton(checkboxWithTitle: "Open Couch Remote at login", target: nil, action: nil)
    var lastURL = ""

    init() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 380, height: 600),
                         styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.level = .floating
        super.init(window: w)
        build()
    }
    required init?(coder: NSCoder) { fatalError() }

    func build() {
        let bg = NSVisualEffectView()
        bg.material = .windowBackground; bg.blendingMode = .behindWindow; bg.state = .active
        window!.contentView = bg

        let icon = NSImageView(image: NSApp.applicationIconImage ?? NSImage())
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 56).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 56).isActive = true

        let title = label("Scan with your phone", size: 20, weight: .semibold)
        let sub = label("Use your phone camera. Phone and Mac need to be on the same Wi-Fi.", size: 13, color: .secondaryLabelColor)
        sub.preferredMaxLayoutWidth = 290

        // QR on a white card
        let card = NSView()
        card.wantsLayer = true
        card.layer?.backgroundColor = NSColor.white.cgColor
        card.layer?.cornerRadius = 22
        card.layer?.shadowOpacity = 0.18; card.layer?.shadowRadius = 18; card.layer?.shadowOffset = CGSize(width: 0, height: -6)
        card.translatesAutoresizingMaskIntoConstraints = false
        qr.translatesAutoresizingMaskIntoConstraints = false
        qr.imageScaling = .scaleProportionallyUpOrDown
        card.addSubview(qr)
        NSLayoutConstraint.activate([
            card.widthAnchor.constraint(equalToConstant: 244), card.heightAnchor.constraint(equalToConstant: 244),
            qr.centerXAnchor.constraint(equalTo: card.centerXAnchor), qr.centerYAnchor.constraint(equalTo: card.centerYAnchor),
            qr.widthAnchor.constraint(equalToConstant: 212), qr.heightAnchor.constraint(equalToConstant: 212),
        ])

        dot.wantsLayer = true; dot.layer?.cornerRadius = 4
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.widthAnchor.constraint(equalToConstant: 8).isActive = true
        dot.heightAnchor.constraint(equalToConstant: 8).isActive = true
        let statusRow = NSStackView(views: [dot, status]); statusRow.spacing = 8; statusRow.alignment = .centerY

        link.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        link.textColor = .tertiaryLabelColor
        link.isSelectable = true
        link.lineBreakMode = .byTruncatingMiddle
        link.alignment = .center
        let copy = NSButton(title: "Copy link", target: self, action: #selector(copyLink))
        copy.bezelStyle = .rounded; copy.controlSize = .small
        let linkRow = NSStackView(views: [link, copy]); linkRow.spacing = 8
        link.widthAnchor.constraint(lessThanOrEqualToConstant: 230).isActive = true

        // Accessibility
        let warn = label("Allow mouse & keyboard control", size: 13, weight: .medium)
        let warnSub = label("Needed for the trackpad, keys and play/pause. Volume and brightness already work.", size: 11.5, color: .secondaryLabelColor)
        warnSub.preferredMaxLayoutWidth = 300
        allow.target = self; allow.action = #selector(allowAccess)
        steps.preferredMaxLayoutWidth = 300
        steps.isHidden = true
        let openSettings = NSButton(title: "Open Accessibility settings", target: self, action: #selector(openAXSettings))
        openSettings.isBordered = false; openSettings.controlSize = .small
        openSettings.contentTintColor = .linkColor
        allow.bezelStyle = .rounded; allow.keyEquivalent = "\r"
        accessRow.orientation = .vertical; accessRow.spacing = 6; accessRow.alignment = .centerX
        [warn, warnSub, allow, steps, openSettings].forEach { accessRow.addArrangedSubview($0) }

        // Screen Recording (only for the phone's Screen tab)
        let srTitle = label("Allow screen sharing (optional)", size: 13, weight: .medium)
        let srSub = label("Lets the Screen tab show your Mac's screen on the phone. Nothing is recorded or stored.", size: 11.5, color: .secondaryLabelColor)
        srSub.preferredMaxLayoutWidth = 300
        srSteps.preferredMaxLayoutWidth = 300; srSteps.isHidden = true
        srAllow.target = self; srAllow.action = #selector(allowScreen); srAllow.bezelStyle = .rounded
        srReopen.target = self; srReopen.action = #selector(reopen); srReopen.bezelStyle = .rounded; srReopen.isHidden = true
        let srButtons = NSStackView(views: [srAllow, srReopen]); srButtons.spacing = 8
        let srSettings = NSButton(title: "Open Screen Recording settings", target: self, action: #selector(openSRSettings))
        srSettings.isBordered = false; srSettings.controlSize = .small; srSettings.contentTintColor = .linkColor
        srRow.orientation = .vertical; srRow.spacing = 6; srRow.alignment = .centerX
        [srTitle, srSub, srButtons, srSteps, srSettings].forEach { srRow.addArrangedSubview($0) }

        loginBox.target = self; loginBox.action = #selector(toggleLogin)
        loginBox.isHidden = !LoginItem.available

        let sep = NSBox(); sep.boxType = .separator
        sep.translatesAutoresizingMaskIntoConstraints = false
        sep.widthAnchor.constraint(equalToConstant: 300).isActive = true

        let stack = NSStackView(views: [icon, title, sub, card, statusRow, linkRow, sep, accessRow, accessOK, srRow, srOK, loginBox])
        stack.orientation = .vertical; stack.alignment = .centerX; stack.spacing = 12
        stack.setCustomSpacing(6, after: icon); stack.setCustomSpacing(4, after: title)
        stack.setCustomSpacing(22, after: sub); stack.setCustomSpacing(20, after: card)
        stack.setCustomSpacing(6, after: statusRow); stack.setCustomSpacing(16, after: linkRow); stack.setCustomSpacing(16, after: sep)
        stack.setCustomSpacing(18, after: accessRow)
        stack.translatesAutoresizingMaskIntoConstraints = false
        bg.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: bg.centerXAnchor),
            stack.topAnchor.constraint(equalTo: bg.topAnchor, constant: 40),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: bg.bottomAnchor, constant: -24),
            stack.widthAnchor.constraint(equalToConstant: 320),
        ])
        refresh()
    }

    func refresh() {
        let url = phoneURL() ?? ""
        if url != lastURL {
            lastURL = url
            qr.image = url.isEmpty ? nil : qrImage(url, size: 424)
            link.stringValue = url.isEmpty ? "Connect this Mac to Wi-Fi" : url
        }
        let n = Server.phoneCount
        status.stringValue = url.isEmpty ? "This Mac isn't on a network" :
            n == 0 ? "Waiting for your phone…" : n == 1 ? "Phone connected" : "\(n) phones connected"
        status.textColor = n > 0 ? .labelColor : .secondaryLabelColor
        dot.layer?.backgroundColor = (n > 0 ? NSColor.systemGreen : NSColor.tertiaryLabelColor).cgColor
        let ok = AXIsProcessTrusted()
        accessRow.isHidden = ok; accessOK.isHidden = !ok
        if ok { steps.isHidden = true; allow.title = "Allow…" }
        accessOK.textColor = ok && App.shared.justGranted ? .systemGreen : .secondaryLabelColor
        let sr = CGPreflightScreenCaptureAccess()
        srRow.isHidden = sr; srOK.isHidden = !sr
        loginBox.state = LoginItem.enabled ? .on : .off
    }

    @objc func copyLink() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lastURL, forType: .string)
    }
    @objc func allowAccess() {
        App.shared.allowAccess()
        steps.stringValue = "In the box that appears, click Open System Settings, then switch on Couch Remote. This window updates by itself."
        steps.isHidden = false
        allow.title = "Ask again"
    }
    @objc func openAXSettings() { App.shared.openAXSettings() }
    @objc func allowScreen() {
        // First time macOS shows its own box; after that it only answers "no", so open the settings pane.
        if !CGRequestScreenCaptureAccess() { openSRSettings() }
        srSteps.stringValue = "Switch on Couch Remote under Screen & System Audio Recording, then click Quit & Reopen. macOS only applies this after a restart."
        srSteps.isHidden = false; srReopen.isHidden = false; srReopen.keyEquivalent = "\r"
    }
    @objc func openSRSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
    }
    @objc func reopen() {
        let path = Bundle.main.bundlePath
        let t = Process(); t.launchPath = "/bin/sh"
        t.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", path]
        try? t.run()
        NSApp.terminate(nil)
    }
    @objc func toggleLogin() { LoginItem.set(loginBox.state == .on); refresh() }

    func present() {
        refresh()
        if !(window?.isVisible ?? false) { window?.center() }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

// MARK: - App

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static let shared = App()
    var item: NSStatusItem!
    lazy var win = QRWindow()
    var wasTrusted = AXIsProcessTrusted()
    var awake: NSObjectProtocol?

    func applicationDidFinishLaunching(_ n: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let img = NSImage(systemSymbolName: "sofa.fill", accessibilityDescription: "Couch Remote")
        img?.isTemplate = true
        item.button?.image = img
        if img == nil { item.button?.title = "🛋" }
        item.button?.toolTip = "Couch Remote"
        let menu = NSMenu(); menu.delegate = self; item.menu = menu

        awake = ProcessInfo.processInfo.beginActivity(options: [.idleSystemSleepDisabled], reason: "Couch Remote is running")

        Server.onReady = { [weak self] _ in
            guard let self else { return }
            let d = UserDefaults.standard
            if !d.bool(forKey: "shownOnce") { d.set(true, forKey: "shownOnce"); self.win.present() }
            if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
                self.win.present()          // dev aid: render the QR window to a PNG and quit
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    guard let v = self.win.window?.contentView?.superview, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { exit(1) }
                    v.cacheDisplay(in: v.bounds, to: rep)
                    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1]))
                    exit(0)
                }
            }
        }
        Server.onPhones = { [weak self] _ in self?.updateIcon(); self?.win.refresh() }
        Server.onFail = {
            let a = NSAlert(); a.messageText = "Couch Remote couldn't start"
            a.informativeText = "Another copy may already be running. Check the menu bar."
            a.runModal(); NSApp.terminate(nil)
        }
        Server.start(BASE_PORT)

        // Keep the window and phones up to date (Wi-Fi changes, permission granted)
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self else { return }
            let t = AXIsProcessTrusted()
            if t != self.wasTrusted {
                self.wasTrusted = t
                if t { self.justGranted = true; if self.win.window?.isVisible == true { NSApp.activate(ignoringOtherApps: true) } }
                Server.clients.values.forEach { $0.sendText(stateJSON()) }
            }
            if self.win.window?.isVisible == true { self.win.refresh() }
        }
    }

    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool {
        win.present(); return true   // opening the app again from Finder shows the QR
    }

    func updateIcon() {
        item.button?.appearsDisabled = false
        item.button?.toolTip = Server.phoneCount > 0 ? "Couch Remote · phone connected" : "Couch Remote"
    }

    // Menu is rebuilt each time it opens so it's always current
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let head = NSMenuItem(title: "Couch Remote", action: nil, keyEquivalent: "")
        head.attributedTitle = NSAttributedString(string: "Couch Remote", attributes: [.font: NSFont.boldSystemFont(ofSize: 13)])
        menu.addItem(head)
        let n = Server.phoneCount
        let st = NSMenuItem(title: n == 0 ? "No phone connected" : n == 1 ? "Phone connected" : "\(n) phones connected", action: nil, keyEquivalent: "")
        st.image = NSImage(systemSymbolName: n > 0 ? "iphone.radiowaves.left.and.right" : "iphone", accessibilityDescription: nil)
        menu.addItem(st)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Show QR Code…", action: #selector(showQR), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Copy Phone Link", action: #selector(copyLink), keyEquivalent: "").target = self
        if !AXIsProcessTrusted() {
            menu.addItem(.separator())
            let a = menu.addItem(withTitle: "Allow Mouse & Keyboard…", action: #selector(allowFromMenu), keyEquivalent: "")
            a.target = self
            a.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil)
        }
        menu.addItem(.separator())
        if LoginItem.available {
            let l = menu.addItem(withTitle: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
            l.target = self; l.state = LoginItem.enabled ? .on : .off
        }
        menu.addItem(withTitle: "Help & Source Code", action: #selector(openGitHub), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Couch Remote", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc func showQR() { win.present() }
    @objc func allowFromMenu() { win.present(); win.allowAccess() }
    @objc func copyLink() {
        guard let u = phoneURL() else { return }
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(u, forType: .string)
    }
    @objc func toggleLogin() { LoginItem.set(!LoginItem.enabled) }
    @objc func openGitHub() { NSWorkspace.shared.open(URL(string: GITHUB)!) }
    var justGranted = false
    /// Clear any stale entry (an old build's switch looks ON but doesn't apply), then ask macOS fresh.
    @objc func allowAccess() {
        if AXIsProcessTrusted() { return }
        let t = Process(); t.launchPath = "/usr/bin/tccutil"
        t.arguments = ["reset", "Accessibility", Bundle.main.bundleIdentifier ?? "io.github.ersalil.couchremote"]
        t.standardOutput = FileHandle.nullDevice; t.standardError = FileHandle.nullDevice
        try? t.run(); t.waitUntilExit()
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
    }
    @objc func openAXSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}

let app = NSApplication.shared
PERMISSION_APP = "Couch Remote"
app.setActivationPolicy(.accessory)
app.delegate = App.shared
app.run()
