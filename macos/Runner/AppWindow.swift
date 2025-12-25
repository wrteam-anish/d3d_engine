import Cocoa

class AppWindow: NSWindow {
    var openGLView: OpenGLView?

    init() {
        print("AppWindow.init() called")
        let contentRect = NSRect(x: 0, y: 0, width: 800, height: 600)

        super.init(
            contentRect: contentRect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )

        print("NSWindow initialized")
        self.title = "D3D Engine"
        self.center()
        print("Window centered")

        // Create OpenGL view
        let openGLView = OpenGLView(frame: contentRect, pixelFormat: nil)
        self.contentView = openGLView
        self.openGLView = openGLView
        print("OpenGLView created and set as contentView")

        // Make window visible
        self.makeKeyAndOrderFront(nil)
        print("Window made key and ordered front - isVisible: \(self.isVisible)")
    }
}
