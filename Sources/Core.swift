// Couch Remote — control a Mac from any phone browser. No app on the phone.
// Build: ./build.sh   Run: ./couch
import Foundation
import AppKit
import Network
import CryptoKit
import CoreImage
import ApplicationServices
import IOKit.pwr_mgt
import ScreenCaptureKit
import CoreMedia

let VERSION = "0.4.1"
let BASE_PORT: UInt16 = 8777

// MARK: - Token (kept so a saved phone bookmark keeps working)

func loadToken() -> String {
    let dir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/CouchRemote")
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let f = dir.appendingPathComponent("token")
    if let t = try? String(contentsOf: f, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
       t.count >= 8 { return t }
    let chars = Array("abcdefghjkmnpqrstuvwxyz23456789")
    let t = String((0..<10).map { _ in chars.randomElement()! })
    try? t.write(to: f, atomically: true, encoding: .utf8)
    return t
}
let TOKEN = loadToken()

// MARK: - Mac control

enum Mac {
    static func post(_ e: CGEvent?) { e?.post(tap: .cghidEventTap) }
    static var cursor: CGPoint { CGEvent(source: nil)?.location ?? .zero }
    static var dragging = false
    static var lastClick = (time: 0.0, count: 0)

    static func displays() -> [CGDirectDisplayID] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16); var n: UInt32 = 0
        CGGetActiveDisplayList(16, &ids, &n)
        return Array(ids.prefix(Int(n)))
    }

    static func move(_ dx: Double, _ dy: Double) {
        var p = cursor
        p.x += dx; p.y += dy
        // keep the pointer on some screen
        let ds = displays().map { CGDisplayBounds($0) }
        if !ds.contains(where: { $0.contains(p) }), let b = ds.min(by: { dist($0, p) < dist($1, p) }) {
            p.x = min(max(p.x, b.minX), b.maxX - 1); p.y = min(max(p.y, b.minY), b.maxY - 1)
        }
        post(CGEvent(mouseEventSource: nil, mouseType: dragging ? .leftMouseDragged : .mouseMoved,
                     mouseCursorPosition: p, mouseButton: .left))
    }
    static func dist(_ r: CGRect, _ p: CGPoint) -> CGFloat {
        let x = min(max(p.x, r.minX), r.maxX), y = min(max(p.y, r.minY), r.maxY)
        return hypot(p.x - x, p.y - y)
    }

    static func click(_ which: String) {
        let p = cursor
        let right = which == "r"
        let now = Date().timeIntervalSince1970
        var count = 1
        if !right { count = (now - lastClick.time < 0.4) ? min(lastClick.count + 1, 3) : 1; lastClick = (now, count) }
        if which == "d" { count = 2 }
        let (dn, up, btn): (CGEventType, CGEventType, CGMouseButton) =
            right ? (.rightMouseDown, .rightMouseUp, .right) : (.leftMouseDown, .leftMouseUp, .left)
        for e in [CGEvent(mouseEventSource: nil, mouseType: dn, mouseCursorPosition: p, mouseButton: btn),
                  CGEvent(mouseEventSource: nil, mouseType: up, mouseCursorPosition: p, mouseButton: btn)] {
            e?.setIntegerValueField(.mouseEventClickState, value: Int64(count)); post(e)
        }
    }

    /// Normalized (0…1) point on the mirrored display → global screen point.
    static func point(_ x: Double, _ y: Double) -> CGPoint {
        let b = Mirror.displayBounds
        return CGPoint(x: b.minX + CGFloat(min(max(x, 0), 1)) * b.width, y: b.minY + CGFloat(min(max(y, 0), 1)) * b.height)
    }
    static func moveTo(_ p: CGPoint) {
        post(CGEvent(mouseEventSource: nil, mouseType: dragging ? .leftMouseDragged : .mouseMoved, mouseCursorPosition: p, mouseButton: .left))
    }

    static func setDrag(_ on: Bool) {
        guard on != dragging else { return }
        dragging = on
        post(CGEvent(mouseEventSource: nil, mouseType: on ? .leftMouseDown : .leftMouseUp,
                     mouseCursorPosition: cursor, mouseButton: .left))
    }

    static func scroll(_ dy: Double, _ dx: Double) {
        post(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
                     wheel1: Int32(dy), wheel2: Int32(dx), wheel3: 0))
    }

    static let keys: [String: CGKeyCode] = [
        "left": 123, "right": 124, "down": 125, "up": 126, "space": 49, "enter": 36, "esc": 53,
        "back": 51, "tab": 48, "f": 3, "j": 38, "k": 40, "l": 37, "m": 46, "c": 8, "n": 45, "p": 35,
        "pagedown": 121, "pageup": 116, "home": 115, "end": 119, "b": 11, "w": 13, "t": 17, "r": 15, "a": 0,
        "lbracket": 33, "rbracket": 30, "equal": 24, "minus": 27, "zero": 29,
    ]
    static func key(_ name: String, _ mods: String = "") {
        guard let code = keys[name] else { return }
        var flags: CGEventFlags = []
        if mods.contains("cmd") { flags.insert(.maskCommand) }
        if mods.contains("shift") { flags.insert(.maskShift) }
        if mods.contains("ctrl") { flags.insert(.maskControl) }
        if mods.contains("alt") { flags.insert(.maskAlternate) }
        for down in [true, false] {
            let e = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)
            if !flags.isEmpty { e?.flags = flags }
            post(e)
        }
    }

    static func type(_ s: String) {
        for ch in s {
            var u = Array(String(ch).utf16)
            for down in [true, false] {
                let e = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: down)
                e?.keyboardSetUnicodeString(stringLength: u.count, unicodeString: &u)
                post(e)
            }
        }
    }

    // Hardware-style keys: 0 vol up, 1 vol down, 7 mute, 2/3 brightness, 16 play, 17 next, 18 prev
    static func special(_ k: Int) {
        for down in [true, false] {
            let flag = down ? 0xa00 : 0xb00
            let ev = NSEvent.otherEvent(with: .systemDefined, location: .zero,
                                        modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(flag)),
                                        timestamp: 0, windowNumber: 0, context: nil, subtype: 8,
                                        data1: (k << 16) | flag, data2: -1)
            ev?.cgEvent?.post(tap: .cghidEventTap)
        }
    }

    // Volume (AppleScript needs no permission)
    static func osa(_ s: String) -> NSAppleEventDescriptor? {
        var err: NSDictionary?
        return NSAppleScript(source: s)?.executeAndReturnError(&err)
    }
    static func volume() -> (Int?, Bool) {
        let vol = Int(osa("output volume of (get volume settings)")?.stringValue ?? "")  // nil for "missing value"
        let m = osa("output muted of (get volume settings)")?.booleanValue ?? false
        return (vol, m)
    }
    static func setVolume(_ v: Int) { _ = osa("set volume output volume \(max(0, min(100, v))) without output muted") }

    // Brightness of the built-in screen (private DisplayServices; falls back to brightness keys)
    typealias GetB = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
    typealias SetB = @convention(c) (UInt32, Float) -> Int32
    static let ds = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
    static let getB: GetB? = { guard let ds, let s = dlsym(ds, "DisplayServicesGetBrightness") else { return nil }
        return unsafeBitCast(s, to: GetB.self) }()
    static let setB: SetB? = { guard let ds, let s = dlsym(ds, "DisplayServicesSetBrightness") else { return nil }
        return unsafeBitCast(s, to: SetB.self) }()
    static var screen: CGDirectDisplayID { displays().first(where: { CGDisplayIsBuiltin($0) != 0 }) ?? CGMainDisplayID() }
    static func brightness() -> Float? {
        var f: Float = -1
        guard let g = getB, g(screen, &f) == 0, f >= 0 else { return nil }
        return f
    }
    static func setBrightness(_ v: Float) {
        if let s = setB, brightness() != nil { _ = s(screen, max(0, min(1, v))) }
        else { special(v > 0.5 ? 2 : 3) }
    }
}

// MARK: - Commands from the phone

// MARK: - Screen and fullscreen state

enum Screen {
    static var isOff: Bool { CGDisplayIsAsleep(Mac.screen) != 0 }
    static func off() {
        let t = Process(); t.launchPath = "/usr/bin/pmset"; t.arguments = ["displaysleepnow"]; try? t.run()
    }
    static func on() {
        var id: IOPMAssertionID = 0
        IOPMAssertionDeclareUserActivity("Couch Remote" as CFString, kIOPMUserActiveLocal, &id)
        Mac.move(0, 0)
    }
}

enum Fullscreen {
    /// The frontmost app's window, found from the on-screen window list (works without a run loop).
    static func frontWindow() -> AXUIElement? {
        guard AXIsProcessTrusted(),
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]],
              let top = list.first(where: { ($0[kCGWindowLayer as String] as? Int) == 0 }),
              let pid = top[kCGWindowOwnerPID as String] as? pid_t else { return nil }
        let app = AXUIElementCreateApplication(pid)
        var w: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &w) == .success, let w else { return nil }
        return (w as! AXUIElement)
    }
    static var isOn: Bool? {
        guard let w = frontWindow() else { return nil }
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(w, "AXFullScreen" as CFString, &v) == .success else { return nil }
        return v as? Bool
    }
    /// Fullscreen on: press F (what video players expect). Fullscreen off: leave it the macOS way,
    /// which works for video players and normal apps alike; Esc as a fallback.
    static func toggle() {
        if isOn == true {
            if let w = frontWindow(), AXUIElementSetAttributeValue(w, "AXFullScreen" as CFString, kCFBooleanFalse) == .success { return }
            Mac.key("esc")
        } else {
            Mac.key("f")
        }
    }
}

/// The app the user must switch on under Accessibility ("Couch Remote" or the Terminal app's name).
var PERMISSION_APP = "Terminal"

func stateJSON() -> String {
    let (v, m) = Mac.volume()
    let b = Mac.brightness()
    let name = (Host.current().localizedName ?? "Mac").replacingOccurrences(of: "\"", with: "'")
    return "{\"t\":\"state\",\"vol\":\(v.map(String.init) ?? "null"),\"muted\":\(m)," +
        "\"bri\":\(b.map { String(format: "%.3f", $0) } ?? "null"),\"name\":\"\(name)\"," +
        "\"screenOff\":\(Screen.isOff),\"fs\":\(Fullscreen.isOn.map { "\($0)" } ?? "null")," +
        "\"sr\":\(CGPreflightScreenCaptureAccess()),\"ax\":\(AXIsProcessTrusted()),\"who\":\"\(PERMISSION_APP)\",\"v\":\"\(VERSION)\"}"
}

var stateTimer: DispatchWorkItem?
var lastState = ""
var stateLoop: DispatchSourceTimer?

/// Send the Mac's state to every phone (only when something changed, unless forced).
func broadcastState(force: Bool = false) {
    guard Server.phoneCount > 0 else { return }
    let s = stateJSON()
    if !force && s == lastState { return }
    lastState = s
    Server.clients.values.forEach { $0.sendText(s) }
}

/// Every 2 s: keeps phone buttons true to what happened on the Mac itself (Esc, keyboard volume…).
func startStateLoop() {
    let t = DispatchSource.makeTimerSource(queue: .main)
    t.schedule(deadline: .now() + 2, repeating: 2)
    t.setEventHandler { broadcastState() }
    t.resume()
    stateLoop = t
}
func pushStateSoon(_ delay: Double = 0.12) {
    stateTimer?.cancel()
    let w = DispatchWorkItem { broadcastState(force: true) }
    stateTimer = w
    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: w)
}

func handle(_ msg: String, from c: Client) {
    let p = msg.split(separator: " ", maxSplits: 2).map(String.init)
    guard let cmd = p.first else { return }
    let a = p.count > 1 ? p[1] : "", b = p.count > 2 ? p[2] : ""
    switch cmd {
    case "m": Mac.move(Double(a) ?? 0, Double(b) ?? 0)
    case "c": Mac.click(a)
    case "drag": Mac.setDrag(a == "1")
    case "s": Mac.scroll(Double(a) ?? 0, Double(b) ?? 0)
    case "k": Mac.key(a, b)
    case "t": Mac.type(msg.count > 2 ? String(msg.dropFirst(2)) : "")
    case "media":
        Mac.special(["play": 16, "next": 17, "prev": 18][a] ?? 16)
    case "vol":
        switch a {
        case "set": Mac.setVolume(Int(b) ?? 0)
        case "up": Mac.special(0)
        case "down": Mac.special(1)
        case "mute": Mac.special(7)
        default: break
        }
        pushStateSoon()
    case "bri":
        switch a {
        case "set": Mac.setBrightness((Float(b) ?? 50) / 100)
        case "up": if let x = Mac.brightness(), Mac.setB != nil { Mac.setBrightness(x + 0.0625) } else { Mac.special(2) }
        case "down": if let x = Mac.brightness(), Mac.setB != nil { Mac.setBrightness(x - 0.0625) } else { Mac.special(3) }
        default: break
        }
        pushStateSoon()
    case "sleepdisplay": Screen.off(); pushStateSoon(1.5)          // older pages
    case "screen":
        switch a {
        case "off": Screen.off()
        case "on": Screen.on()
        default: Screen.isOff ? Screen.on() : Screen.off()
        }
        pushStateSoon(1.2)
    case "fs":
        Fullscreen.toggle()
        pushStateSoon(1.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { broadcastState() }
    case "pa": Mac.moveTo(Mac.point(Double(a) ?? 0, Double(b) ?? 0))          // touch screen: hover/move
    case "pc":                                                                  // touch screen: click at a spot
        let q = b.split(separator: " ")
        let pt = Mac.point(Double(a) ?? 0, Double(q.first ?? "0") ?? 0)
        Mac.moveTo(pt); Mac.click(q.count > 1 ? String(q[1]) : "l")
    case "pd":                                                                  // touch screen: press / release
        let q = b.split(separator: " ")
        if q.count == 2 { Mac.moveTo(Mac.point(Double(q[0]) ?? 0, Double(q[1]) ?? 0)) }
        Mac.setDrag(a == "1")
    case "mirror":
        switch a {
        case "on": c.mirror = true; c.frameInFlight = false
        case "off": c.mirror = false
        case "q": Mirror.setQuality(b)
        default: break
        }
        Mirror.update()
        c.sendText(Mirror.infoJSON())
        if c.mirror { c.sendText(Mirror.ptrJSON()) }
        if c.mirror, let f = Mirror.lastFrame { c.sendFrameImage(f) }
    case "sr":                                                                  // ask for Screen Recording
        if !CGRequestScreenCaptureAccess() {
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
        }
    case "state": c.sendText(stateJSON())
    default: break
    }
}

// MARK: - Tiny HTTP + WebSocket server

final class Client {
    let conn: NWConnection
    var buf = Data()
    var isWS = false
    var closed = false
    var mirror = false          // this phone is watching the screen
    var frameInFlight = false   // drop frames while the last one is still on its way
    init(_ c: NWConnection) { conn = c }

    func start() {
        conn.stateUpdateHandler = { [weak self] s in
            if case .failed = s { self?.close() }
            if case .cancelled = s { self?.close() }
        }
        conn.start(queue: .main)
        read()
    }
    func read() {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, done, err in
            guard let self, !self.closed else { return }
            if let data, !data.isEmpty {
                self.buf.append(data)
                if self.isWS { self.parseFrames() } else { self.parseHTTP() }
            }
            if done || err != nil { self.close(); return }
            if !self.closed { self.read() }
        }
    }
    func close() {
        guard !closed else { return }
        closed = true
        if isWS && Mac.dragging { Mac.setDrag(false) }
        conn.cancel()
        Server.clients[ObjectIdentifier(self)] = nil
        if mirror { mirror = false; Mirror.update() }
        if isWS { Server.phoneCount -= 1; Server.logPhones() }
    }

    func respond(_ status: String, _ type: String, _ body: Data) {
        var h = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\n"
        h += "Cache-Control: no-store\r\nConnection: close\r\n\r\n"
        conn.send(content: Data(h.utf8) + body, completion: .contentProcessed { [weak self] _ in self?.close() })
    }

    func parseHTTP() {
        guard let end = buf.range(of: Data("\r\n\r\n".utf8)) else {
            if buf.count > 16384 { close() }
            return
        }
        let head = String(decoding: buf[..<end.lowerBound], as: UTF8.self)
        buf.removeSubrange(..<end.upperBound)
        let lines = head.components(separatedBy: "\r\n")
        let parts = lines.first?.split(separator: " ") ?? []
        guard parts.count >= 2 else { return close() }
        var headers: [String: String] = [:]
        for l in lines.dropFirst() {
            if let i = l.firstIndex(of: ":") {
                headers[l[..<i].lowercased()] = l[l.index(after: i)...].trimmingCharacters(in: .whitespaces)
            }
        }
        let comps = URLComponents(string: String(parts[1]))
        let path = comps?.path ?? "/"
        let key = comps?.queryItems?.first(where: { $0.name == "k" })?.value

        if path == "/ws", headers["upgrade"]?.lowercased() == "websocket", let wsKey = headers["sec-websocket-key"] {
            guard key == TOKEN else { return respond("403 Forbidden", "text/plain", Data("bad key".utf8)) }
            let accept = Data(Insecure.SHA1.hash(data: Data((wsKey + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8)))
                .base64EncodedString()
            let r = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n" +
                "Sec-WebSocket-Accept: \(accept)\r\n\r\n"
            conn.send(content: Data(r.utf8), completion: .contentProcessed { _ in })
            isWS = true
            Server.phoneCount += 1; Server.logPhones()
            sendText(stateJSON())
            if !buf.isEmpty { parseFrames() }
            return
        }
        if path == "/" || path == "/index.html" {
            if key == TOKEN { return respond("200 OK", "text/html; charset=utf-8", Data(PAGE.utf8)) }
            return respond("403 Forbidden", "text/html; charset=utf-8", Data(LOCKED.utf8))
        }
        if path == "/awake.webm" { return respond("200 OK", "video/webm", AWAKE_WEBM) }
        if path == "/awake.mp4" { return respond("200 OK", "video/mp4", AWAKE_MP4) }
        if path == "/manifest.json" {
            let m = "{\"name\":\"Couch Remote\",\"short_name\":\"Remote\",\"start_url\":\"/?k=\(key ?? "")\"," +
                "\"display\":\"standalone\",\"background_color\":\"#0b0b0f\",\"theme_color\":\"#0b0b0f\"}"
            return respond("200 OK", "application/manifest+json", Data(m.utf8))
        }
        respond("404 Not Found", "text/plain", Data("not found".utf8))
    }

    func parseFrames() {
        while !closed {
            let b = [UInt8](buf)
            guard b.count >= 2 else { return }
            let op = b[0] & 0x0f, masked = b[1] & 0x80 != 0
            var len = Int(b[1] & 0x7f), i = 2
            if len == 126 { guard b.count >= 4 else { return }; len = Int(b[2]) << 8 | Int(b[3]); i = 4 }
            else if len == 127 {
                guard b.count >= 10 else { return }
                len = 0; for j in 2..<10 { len = len << 8 | Int(b[j]) }; i = 10
            }
            if len > 1 << 20 { return close() }
            var mask: [UInt8] = [0, 0, 0, 0]
            if masked { guard b.count >= i + 4 else { return }; mask = Array(b[i..<i + 4]); i += 4 }
            guard b.count >= i + len else { return }
            var payload = Array(b[i..<i + len])
            if masked { for j in 0..<payload.count { payload[j] ^= mask[j % 4] } }
            buf = Data(b[(i + len)...])
            switch op {
            case 1: handle(String(decoding: payload, as: UTF8.self), from: self)
            case 8: return close()
            case 9: sendFrame(10, Data(payload))
            default: break
            }
        }
    }

    func sendText(_ s: String) { if isWS { sendFrame(1, Data(s.utf8)) } }
    func sendFrameImage(_ jpeg: Data) {
        guard isWS, !closed, !frameInFlight else { return }
        frameInFlight = true
        var f = Data([0x82])
        let n = jpeg.count
        if n < 126 { f.append(UInt8(n)) }
        else if n < 65536 { f.append(126); f.append(UInt8(n >> 8)); f.append(UInt8(n & 0xff)) }
        else { f.append(127); for sh in stride(from: 56, through: 0, by: -8) { f.append(UInt8((n >> sh) & 0xff)) } }
        f.append(jpeg)
        conn.send(content: f, completion: .contentProcessed { [weak self] _ in DispatchQueue.main.async { self?.frameInFlight = false } })
    }
    func sendFrame(_ op: UInt8, _ payload: Data) {
        guard !closed else { return }
        var f = Data([0x80 | op])
        if payload.count < 126 { f.append(UInt8(payload.count)) }
        else if payload.count < 65536 { f.append(126); f.append(UInt8(payload.count >> 8)); f.append(UInt8(payload.count & 0xff)) }
        else { f.append(127); for s in stride(from: 56, through: 0, by: -8) { f.append(UInt8((payload.count >> s) & 0xff)) } }
        f.append(payload)
        conn.send(content: f, completion: .contentProcessed { _ in })
    }
}

enum Server {
    static var clients: [ObjectIdentifier: Client] = [:]
    static var listener: NWListener?
    static var phoneCount = 0
    static var onReady: ((UInt16) -> Void)?
    static var onPhones: ((Int) -> Void)?
    static var onFail: (() -> Void)?
    static var port: UInt16 = 0
    static func logPhones() { onPhones?(phoneCount) }

    static func start(_ port: UInt16) {
        guard port < BASE_PORT + 20, let l = try? NWListener(using: .tcp, on: NWEndpoint.Port(rawValue: port)!) else {
            onFail?(); return
        }
        listener = l
        l.newConnectionHandler = { c in
            let cl = Client(c); clients[ObjectIdentifier(cl)] = cl; cl.start()
        }
        l.stateUpdateHandler = { s in
            switch s {
            case .ready: Server.port = port; if stateLoop == nil { startStateLoop() }; onReady?(port)
            case .failed: l.cancel(); start(port + 1)
            default: break
            }
        }
        l.start(queue: .main)
    }
}

// MARK: - Shared helpers

func lanIP() -> String? {
    var best: String?
    var ifap: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&ifap) == 0 else { return nil }
    defer { freeifaddrs(ifap) }
    var p = ifap
    while let i = p {
        let a = i.pointee
        if a.ifa_addr.pointee.sa_family == UInt8(AF_INET), (a.ifa_flags & UInt32(IFF_LOOPBACK)) == 0,
           (a.ifa_flags & UInt32(IFF_UP)) != 0 {
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(a.ifa_addr, socklen_t(a.ifa_addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
            let ip = String(cString: host), name = String(cString: a.ifa_name)
            if !ip.hasPrefix("169.254") {
                if name == "en0" { return ip }
                if best == nil, name.hasPrefix("en") || name.hasPrefix("bridge") { best = ip }
            }
        }
        p = a.ifa_next
    }
    return best
}

func qrMatrix(_ s: String) -> [[Bool]] {
    guard let f = CIFilter(name: "CIQRCodeGenerator") else { return [] }
    f.setValue(Data(s.utf8), forKey: "inputMessage")
    f.setValue("L", forKey: "inputCorrectionLevel")
    guard let img = f.outputImage, let cg = CIContext().createCGImage(img, from: img.extent) else { return [] }
    let w = cg.width, h = cg.height
    var px = [UInt8](repeating: 255, count: w * h)
    px.withUnsafeMutableBytes { raw in
        let ctx = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        ctx?.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    return (0..<h).map { y in (0..<w).map { x in px[y * w + x] < 128 } }
}


// MARK: - Screen mirror (ScreenCaptureKit → JPEG frames over the WebSocket)

enum Mirror {
    static var displayBounds: CGRect = CGDisplayBounds(CGMainDisplayID())
    static var lastFrame: Data?
    static var maxSide = 1280, quality: CGFloat = 0.55, fps: Int32 = 15
    static var running = false
    static var status = "idle"          // idle | starting | live | denied | unsupported | error
    static var impl: AnyObject?
    static var ptrTimer: Timer?
    static var lastPtr = CGPoint(x: -1, y: -1)

    /// Pointer position on the mirrored display, 0…1 (the phone draws its own big cursor there).
    static func ptrJSON() -> String {
        let b = displayBounds, c = Mac.cursor
        let x = b.width > 0 ? (c.x - b.minX) / b.width : 0, y = b.height > 0 ? (c.y - b.minY) / b.height : 0
        return String(format: "{\"t\":\"ptr\",\"x\":%.4f,\"y\":%.4f}", x, y)
    }
    static func startPtr() {
        ptrTimer?.invalidate(); lastPtr = CGPoint(x: -1, y: -1)
        ptrTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
            let c = Mac.cursor
            guard hypot(c.x - lastPtr.x, c.y - lastPtr.y) >= 1 else { return }
            lastPtr = c
            let j = ptrJSON()
            Server.clients.values.filter { $0.mirror }.forEach { $0.sendText(j) }
        }
    }

    static func setQuality(_ q: String) {
        switch q {
        case "fast": maxSide = 960; quality = 0.45; fps = 20
        case "sharp": maxSide = 1800; quality = 0.65; fps = 12
        default: maxSide = 1280; quality = 0.55; fps = 15
        }
        if running { stop(); update() }
    }

    static func infoJSON() -> String {
        let b = displayBounds
        return "{\"t\":\"mirror\",\"status\":\"\(status)\",\"w\":\(Int(b.width)),\"h\":\(Int(b.height))}"
    }
    static func tellWatchers() { let j = infoJSON(); Server.clients.values.filter { $0.mirror }.forEach { $0.sendText(j) } }

    static func update() {
        let want = Server.clients.values.contains { $0.mirror }
        if want && !running { start() } else if !want && running { stop() }
    }

    static func start() {
        guard #available(macOS 12.3, *) else { status = "unsupported"; tellWatchers(); return }
        guard CGPreflightScreenCaptureAccess() else { status = "denied"; tellWatchers(); return }
        running = true; status = "starting"
        startPtr()
        let m = MirrorStream(); impl = m
        m.start()
    }
    static func stop() {
        running = false; status = "idle"
        ptrTimer?.invalidate(); ptrTimer = nil
        if #available(macOS 12.3, *) { (impl as? MirrorStream)?.stop() }
        impl = nil; lastFrame = nil
    }

    /// Called on the main queue with each new JPEG.
    static func deliver(_ jpeg: Data) {
        lastFrame = jpeg
        for c in Server.clients.values where c.mirror { c.sendFrameImage(jpeg) }
    }
    static var anyoneReady: Bool { Server.clients.values.contains { $0.mirror && !$0.frameInFlight } }
}

@available(macOS 12.3, *)
final class MirrorStream: NSObject, SCStreamOutput, SCStreamDelegate {
    var stream: SCStream?
    let queue = DispatchQueue(label: "couch.mirror")
    let ctx = CIContext()
    let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
    var ready = true    // mirrors Mirror.anyoneReady, read off-main

    func start() {
        SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) { content, err in
            DispatchQueue.main.async {
                guard Mirror.running, Mirror.impl === self else { return }
                let main = CGMainDisplayID()
                guard let content, let d = content.displays.first(where: { $0.displayID == main }) ?? content.displays.first else {
                    Mirror.status = err == nil ? "error" : "denied"; Mirror.running = false; Mirror.tellWatchers(); return
                }
                Mirror.displayBounds = CGDisplayBounds(d.displayID)
                let cfg = SCStreamConfiguration()
                let w = Double(d.width), h = Double(d.height)
                let scale = min(2.0, Double(Mirror.maxSide) / max(w, h))
                cfg.width = Int(w * scale) & ~1
                cfg.height = Int(h * scale) & ~1
                cfg.minimumFrameInterval = CMTime(value: 1, timescale: Mirror.fps)
                cfg.pixelFormat = kCVPixelFormatType_32BGRA
                cfg.showsCursor = false        // the phone draws a big, lag-free cursor instead
                cfg.queueDepth = 3
                let s = SCStream(filter: SCContentFilter(display: d, excludingWindows: []), configuration: cfg, delegate: self)
                do { try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: self.queue) } catch {
                    Mirror.status = "error"; Mirror.running = false; Mirror.tellWatchers(); return
                }
                self.stream = s
                s.startCapture { err in
                    DispatchQueue.main.async {
                        Mirror.status = err == nil ? "live" : "error"
                        if err != nil { Mirror.running = false }
                        Mirror.tellWatchers()
                    }
                }
            }
        }
    }
    func stop() { stream?.stopCapture { _ in }; stream = nil }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        DispatchQueue.main.async { Mirror.status = "error"; Mirror.running = false; Mirror.tellWatchers() }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sb: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, sb.isValid,
              let att = CMSampleBufferGetSampleAttachmentsArray(sb, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let raw = att.first?[.status] as? Int, SCFrameStatus(rawValue: raw) == .complete,
              let pb = CMSampleBufferGetImageBuffer(sb) else { return }
        DispatchQueue.main.sync { ready = Mirror.anyoneReady }
        guard ready else { return }   // phone still busy with the last frame: skip this one
        let opts = [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): Mirror.quality]
        guard let jpeg = ctx.jpegRepresentation(of: CIImage(cvPixelBuffer: pb), colorSpace: srgb, options: opts) else { return }
        DispatchQueue.main.async { Mirror.deliver(jpeg) }
    }
}
