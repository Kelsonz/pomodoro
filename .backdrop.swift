import Cocoa
final class BackdropView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSGradient(colors: [
            NSColor(srgbRed: 0.05, green: 0.06, blue: 0.11, alpha: 1),
            NSColor(srgbRed: 0.10, green: 0.09, blue: 0.20, alpha: 1),
            NSColor(srgbRed: 0.24, green: 0.11, blue: 0.15, alpha: 1),
        ])?.draw(in: bounds, angle: -50)
        NSGradient(colors: [
            NSColor(srgbRed: 0.95, green: 0.35, blue: 0.30, alpha: 0.18),
            NSColor.clear,
        ])?.draw(in: NSBezierPath(ovalIn: bounds.insetBy(dx: bounds.width * 0.18, dy: bounds.height * 0.30)),
                  relativeCenterPosition: NSPoint(x: 0.2, y: 0.2))
    }
}
final class Delegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let screen = NSScreen.main else { return }
        window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.level = .normal
        window.backgroundColor = .black
        window.contentView = BackdropView(frame: screen.frame)
        window.orderFrontRegardless()
    }
}
let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.run()
