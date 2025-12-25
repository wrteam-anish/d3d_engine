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
        RendererBridge.setOpenGLRenderer(renderer)

        // Make context current
        self.openGLContext?.makeCurrentContext()

        print("OpenGL Version: \(String(cString: glGetString(GLenum(GL_VERSION))))")
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ dirtyRect: NSRect) {
        print("OpenGLView: draw() called")

        openGLContext?.makeCurrentContext()

        // Set viewport
        let bounds = self.bounds
        glViewport(0, 0, GLsizei(bounds.width), GLsizei(bounds.height))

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
}
