import Cocoa
import OpenGL

class OpenGLView: NSOpenGLView {
    var renderer: OpenGLRenderer!

    override init?(frame frameRect: NSRect, pixelFormat format: NSOpenGLPixelFormat?) {
        // Create pixel format for OpenGL with legacy support (allows glBegin/glEnd)
        let attrs: [NSOpenGLPixelFormatAttribute] = [
            UInt32(NSOpenGLPFADoubleBuffer),
            UInt32(NSOpenGLPFADepthSize), UInt32(24),
            UInt32(NSOpenGLPFAAccelerated),
            UInt32(0)
        ]

        let pixelFormat = NSOpenGLPixelFormat(attributes: attrs)

        super.init(frame: frameRect, pixelFormat: pixelFormat)

        print("OpenGLView: Initialized")

        // Create renderer
        renderer = OpenGLRenderer()
        renderer.glView = self

        // Set renderer in bridge for Dart communication
        // Set renderer in bridge for Dart communication
        RendererBridge.setOpenGLRenderer(renderer)
        RendererBridge.openGLView = self

        // Make context current
        self.openGLContext?.makeCurrentContext()
        
        // Enable Mouse Moved events
        self.window?.acceptsMouseMovedEvents = true

        print("OpenGL Version: \(String(cString: glGetString(GLenum(GL_VERSION))))")
    }
    
    func setMouseLock(_ locked: Bool) {
        DispatchQueue.main.async {
            if locked {
                CGDisplayHideCursor(CGMainDisplayID())
                CGAssociateMouseAndMouseCursorPosition(0) // 0 = false, dissociate
            } else {
                CGDisplayShowCursor(CGMainDisplayID())
                CGAssociateMouseAndMouseCursorPosition(1) // 1 = true, associate
            }
        }
    }
    
    override func mouseMoved(with event: NSEvent) {
        CommandServer.shared.sendEvent([
            "type": "mouseMove", // Using mouseMove for non-drag movement
            "deltaX": event.deltaX,
            "deltaY": event.deltaY
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ dirtyRect: NSRect) {
        print("OpenGLView: draw() called")

        openGLContext?.makeCurrentContext()

        // Set viewport
        // Set viewport using backing store coordinates for Retina displays
        let backingBounds = self.convertToBacking(self.bounds)
        glViewport(0, 0, GLsizei(backingBounds.width), GLsizei(backingBounds.height))

        // Render
        renderer.render()

        // Swap buffers
        openGLContext?.flushBuffer()
    }

    override func prepareOpenGL() {
        super.prepareOpenGL()
        print("OpenGLView: prepareOpenGL() called")

        // Enable vsync
        var swapInt: GLint = 1
        openGLContext?.setValues(&swapInt, for: .swapInterval)
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override func keyDown(with event: NSEvent) {
        CommandServer.shared.sendEvent([
            "type": "keyDown",
            "keyCode": event.keyCode
        ])
    }
    
    override func keyUp(with event: NSEvent) {
        CommandServer.shared.sendEvent([
            "type": "keyUp",
            "keyCode": event.keyCode
        ])
    }
    
    override func mouseDown(with event: NSEvent) {
        let loc = self.convert(event.locationInWindow, from: nil)
        // Normalize coordinates (-1 to 1) or just raw pixels? 
        // Let's send raw pixels relative to view for now, let Dart handle normalization if needed
        // But wait, D3D view is often 0,0 at center or bottom-left. Cocoa is bottom-left.
        
        CommandServer.shared.sendEvent([
            "type": "mouseDown",
            "x": loc.x,
            "y": loc.y,
            "button": 0
        ])
    }
    
    override func mouseUp(with event: NSEvent) {
        let loc = self.convert(event.locationInWindow, from: nil)
        CommandServer.shared.sendEvent([
            "type": "mouseUp",
            "x": loc.x,
            "y": loc.y,
            "button": 0
        ])
    }
    
    override func mouseDragged(with event: NSEvent) {
        let loc = self.convert(event.locationInWindow, from: nil)
        CommandServer.shared.sendEvent([
            "type": "mouseDrag",
            "x": loc.x,
            "y": loc.y,
            "deltaX": event.deltaX,
            "deltaY": event.deltaY,
            "button": 0
        ])
    }

    override func scrollWheel(with event: NSEvent) {
        CommandServer.shared.sendEvent([
            "type": "scroll",
            "deltaX": event.scrollingDeltaX,
            "deltaY": event.scrollingDeltaY,
            "deltaZ": event.scrollingDeltaY // Map Y scroll to Z for 3D intuition
        ])
    }
}
