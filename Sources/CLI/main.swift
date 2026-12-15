import Foundation
import AppKit
import CoreImage
import ApplicationServices

// MARK: - Terminal output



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
    let app = PERMISSION_APP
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
PERMISSION_APP = ProcessInfo.processInfo.environment["TERM_PROGRAM"].map {
    ["Apple_Terminal": "Terminal", "iTerm.app": "iTerm", "vscode": "Visual Studio Code", "WarpTerminal": "Warp", "ghostty": "Ghostty"][$0] ?? $0 } ?? "Terminal"
Server.onReady = { banner($0) }
Server.onPhones = { n in print(n > 0 ? "  📱 Phone connected (\(n))" : "  📴 Phone disconnected") }
Server.onFail = { print("Could not open a port. Is another copy running?"); exit(1) }
Server.start(BASE_PORT)
RunLoop.main.run()
