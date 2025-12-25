import Foundation

// Bridge class for Swift-to-Swift renderer communication
// (No longer needs @objc since we're using platform channels, not FFI)
class RendererBridge {
    static var renderer: OpenGLRenderer?
    static weak var openGLView: OpenGLView?
    
    static func setOpenGLRenderer(_ renderer: OpenGLRenderer) {
        self.renderer = renderer
    }

    static func clearColor(r: Float, g: Float, b: Float, a: Float) {
        renderer?.setClearColor(r: r, g: g, b: b, a: a)
    }

    static func setCamera(pos: [Float], lookAt: [Float], up: [Float], fov: Float) {
         renderer?.setCamera(pos: pos, lookAt: lookAt, up: up, fov: fov)
    }

    static func setSun(pos: [Float], color: [Float], intensity: Float) {
        renderer?.setSun(pos: pos, color: color, intensity: intensity)
    }
    
    static func setMouseLock(_ locked: Bool) {
        openGLView?.setMouseLock(locked)
    }

    static func drawTriangle(vertices: [NSNumber], normals: [NSNumber], colors: [NSNumber]) {
        let vertexFloats = vertices.map { $0.floatValue }
        let normalFloats = normals.map { $0.floatValue }
        let colorFloats = colors.map { $0.floatValue }
        renderer?.addTriangle(vertices: vertexFloats, normals: normalFloats, colors: colorFloats)
    }

    static func present() {
        renderer?.present()
    }
}
