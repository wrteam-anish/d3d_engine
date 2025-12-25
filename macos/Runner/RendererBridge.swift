import Foundation

// Bridge class for Swift-to-Swift renderer communication
// (No longer needs @objc since we're using platform channels, not FFI)
class RendererBridge {
    private static var openGLRenderer: OpenGLRenderer?

    static func setOpenGLRenderer(_ renderer: OpenGLRenderer?) {
        self.openGLRenderer = renderer
    }

    static func clearColor(r: Float, g: Float, b: Float, a: Float) {
        openGLRenderer?.setClearColor(r: r, g: g, b: b, a: a)
    }

    static func drawTriangle(vertices: [NSNumber], colors: [NSNumber]) {
        let vertexFloats = vertices.map { $0.floatValue }
        let colorFloats = colors.map { $0.floatValue }
        openGLRenderer?.addTriangle(vertices: vertexFloats, colors: colorFloats)
    }

    static func present() {
        openGLRenderer?.present()
    }
}
