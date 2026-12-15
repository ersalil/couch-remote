// Couch Remote — control a Mac from any phone browser. No app on the phone.
// Build: ./build.sh   Run: ./couch
import Foundation
import AppKit
import Network
import CryptoKit
import CoreImage
import ApplicationServices

let VERSION = "0.2.0"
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

func stateJSON() -> String {
    let (v, m) = Mac.volume()
    let b = Mac.brightness()
    let name = (Host.current().localizedName ?? "Mac").replacingOccurrences(of: "\"", with: "'")
    return "{\"t\":\"state\",\"vol\":\(v.map(String.init) ?? "null"),\"muted\":\(m)," +
        "\"bri\":\(b.map { String(format: "%.3f", $0) } ?? "null"),\"name\":\"\(name)\"," +
        "\"ax\":\(AXIsProcessTrusted()),\"v\":\"\(VERSION)\"}"
}

var stateTimer: DispatchWorkItem?
func pushStateSoon(_ delay: Double = 0.12) {
    stateTimer?.cancel()
    let w = DispatchWorkItem { let s = stateJSON(); Server.clients.values.forEach { $0.sendText(s) } }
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
    case "sleepdisplay":
        let t = Process(); t.launchPath = "/usr/bin/pmset"; t.arguments = ["displaysleepnow"]; try? t.run()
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
    static func logPhones() {
        print(phoneCount > 0 ? "  📱 Phone connected (\(phoneCount))" : "  📴 Phone disconnected")
    }

    static func start(_ port: UInt16) {
        guard port < BASE_PORT + 20, let l = try? NWListener(using: .tcp, on: NWEndpoint.Port(rawValue: port)!) else {
            print("Could not open a port. Is another copy running?"); exit(1)
        }
        listener = l
        l.newConnectionHandler = { c in
            let cl = Client(c); clients[ObjectIdentifier(cl)] = cl; cl.start()
        }
        l.stateUpdateHandler = { s in
            switch s {
            case .ready: banner(port)
            case .failed: l.cancel(); start(port + 1)
            default: break
            }
        }
        l.start(queue: .main)
    }
}

// MARK: - Terminal output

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

func printQR(_ s: String) {
    let m = qrMatrix(s), h = m.count, w = m.first?.count ?? 0, pad = 2
    func dark(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < w && y < h && m[y][x] }
    for y in stride(from: -pad, to: h + pad, by: 2) {
        var line = "  \u{1b}[30;107m"
        for x in -pad..<(w + pad) {
            switch (dark(x, y), dark(x, y + 1)) {
            case (true, true): line += "█"
            case (true, false): line += "▀"
            case (false, true): line += "▄"
            default: line += " "
            }
        }
        print(line + "\u{1b}[0m")
    }
}

func banner(_ port: UInt16) {
    guard let ip = lanIP() else {
        print("\n  ⚠️  This Mac isn't on a Wi-Fi/network. Connect it to the same Wi-Fi as your phone and run again.\n")
        return
    }
    let url = "http://\(ip):\(port)/?k=\(TOKEN)"
    print("\n  \u{1b}[1m🛋  Couch Remote \(VERSION)\u{1b}[0m — control this Mac from your phone\n")
    printQR(url)
    print("\n  1. Phone on the \u{1b}[1msame Wi-Fi\u{1b}[0m as this Mac")
    print("  2. Scan the QR with your phone camera, or open:")
    print("     \u{1b}[36m\(url)\u{1b}[0m")
    print("  3. Keep this window open (Ctrl+C to stop)\n")
    checkAccess(prompt: true)
}

var accessTimer: Timer?
func checkAccess(prompt: Bool) {
    let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
    if AXIsProcessTrustedWithOptions(opts) {
        print("  ✅ Mouse & keyboard control: allowed\n"); return
    }
    let app = ProcessInfo.processInfo.environment["TERM_PROGRAM"].map {
        ["Apple_Terminal": "Terminal", "iTerm.app": "iTerm", "vscode": "Visual Studio Code"][$0] ?? $0 } ?? "Terminal"
    print("  ⚠️  One-time step for mouse, keys and play/pause:")
    print("     System Settings → Privacy & Security → Accessibility → turn ON \u{1b}[1m\(app)\u{1b}[0m")
    print("     (Volume and brightness already work.) Waiting…\n")
    var told = false
    accessTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { t in
        if AXIsProcessTrusted() && !told {
            told = true; t.invalidate()
            print("  ✅ Accessibility allowed — mouse & keys are ready.\n")
            Server.clients.values.forEach { $0.sendText(stateJSON()) }
        }
    }
}

// MARK: - Main

setvbuf(stdout, nil, _IOLBF, 0)
if CommandLine.arguments.contains("--version") { print(VERSION); exit(0) }
if CommandLine.arguments.contains("--selftest") {
    // QR decodes back to the URL?  Brightness readable?  Volume readable?
    let url = "http://192.168.1.5:8777/?k=\(TOKEN)", m = qrMatrix(url), s = 8, n = m.count + 8
    let ctx = CGContext(data: nil, width: n * s, height: n * s, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: n * s, height: n * s))
    ctx.setFillColor(gray: 0, alpha: 1)
    for (y, row) in m.enumerated() { for (x, d) in row.enumerated() where d {
        ctx.fill(CGRect(x: (x + 4) * s, y: (n - 1 - (y + 4)) * s, width: s, height: s)) } }
    let det = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: nil)!
    let got = (det.features(in: CIImage(cgImage: ctx.makeImage()!)).first as? CIQRCodeFeature)?.messageString
    print("qr:", got == url ? "OK" : "FAIL (\(got ?? "nil"))")
    print("state:", stateJSON())
    exit(0)
}

let awake = ProcessInfo.processInfo.beginActivity(options: [.idleSystemSleepDisabled], reason: "Couch Remote is running")
signal(SIGINT) { _ in
    if Mac.dragging { Mac.setDrag(false) }
    print("\n  👋 Couch Remote stopped.\n"); exit(0)
}
Server.start(BASE_PORT)
dispatchMain()
