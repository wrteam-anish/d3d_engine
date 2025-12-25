import Cocoa
import OpenGL.GL
import GLKit

struct GLVertex {
    var position: (Float, Float, Float)
    var normal: (Float, Float, Float)
    var color: (Float, Float, Float, Float)
}

class OpenGLRenderer {
    private var clearColor: (Float, Float, Float, Float) = (0.0, 0.0, 0.0, 1.0)
    private var vertices: [GLVertex] = []
    
    // Camera properties
    private var cameraPosition: (Float, Float, Float) = (0, 0, 5)
    private var cameraLookAt: (Float, Float, Float) = (0, 0, 0)
    private var cameraUp: (Float, Float, Float) = (0, 1, 0)
    private var fov: Float = 45.0
    
    // Light properties
    private var sunPosition: (Float, Float, Float) = (0, 0, 5)
    private var sunColor: (Float, Float, Float, Float) = (1, 1, 1, 1)
    private var sunIntensity: Float = 1.0
    
    weak var glView: OpenGLView?

    func setClearColor(r: Float, g: Float, b: Float, a: Float) {
        clearColor = (r, g, b, a)
    }
    
    func setCamera(pos: [Float], lookAt: [Float], up: [Float], fov: Float) {
        guard pos.count >= 3, lookAt.count >= 3, up.count >= 3 else { return }
        cameraPosition = (pos[0], pos[1], pos[2])
        cameraLookAt = (lookAt[0], lookAt[1], lookAt[2])
        cameraUp = (up[0], up[1], up[2])
        self.fov = fov
    }
    
    func setSun(pos: [Float], color: [Float], intensity: Float) {
        guard pos.count >= 3, color.count >= 4 else { return }
        sunPosition = (pos[0], pos[1], pos[2])
        sunColor = (color[0], color[1], color[2], color[3])
        sunIntensity = intensity
    }

    func addTriangle(vertices vertexData: [Float], normals normalData: [Float], colors colorData: [Float]) {
        guard vertexData.count >= 9 && colorData.count >= 12 else {
            return
        }

        // Create 3 vertices for the triangle
        for i in 0..<3 {
            let position = (
                vertexData[i * 3],
                vertexData[i * 3 + 1],
                vertexData[i * 3 + 2]
            )
            
            // Use provided normal or default to Z-axis
            var normal: (Float, Float, Float) = (0, 0, 1)
            if normalData.count >= 9 {
                 normal = (
                    normalData[i * 3],
                    normalData[i * 3 + 1],
                    normalData[i * 3 + 2]
                )
            }
            
            let color = (
                colorData[i * 4],
                colorData[i * 4 + 1],
                colorData[i * 4 + 2],
                colorData[i * 4 + 3]
            )
            vertices.append(GLVertex(position: position, normal: normal, color: color))
        }
    }

    func present() {
        DispatchQueue.main.async {
            self.glView?.needsDisplay = true
        }
    }

    func render() {
        // Setup OpenGL State
        OpenGL.glEnable(GLenum(GL_DEPTH_TEST))
        OpenGL.glEnable(GLenum(GL_LIGHTING))
        OpenGL.glEnable(GLenum(GL_LIGHT0))
        OpenGL.glEnable(GLenum(GL_COLOR_MATERIAL))
        OpenGL.glEnable(GLenum(GL_NORMALIZE))

        // Clear buffers
        OpenGL.glClearColor(clearColor.0, clearColor.1, clearColor.2, clearColor.3)
        // Explicitly cast the bitwise OR result to GLbitfield (UInt32)
        OpenGL.glClear(GLbitfield(GL_COLOR_BUFFER_BIT) | GLbitfield(GL_DEPTH_BUFFER_BIT))

        // Setup Projection Matrix
        OpenGL.glMatrixMode(GLenum(GL_PROJECTION))
        OpenGL.glLoadIdentity()
        let aspect = Float(glView?.bounds.width ?? 600) / Float(glView?.bounds.height ?? 500)
        applyPerspective(fov: fov, aspect: aspect, zNear: 0.1, zFar: 100.0)

        // Setup ModelView Matrix (Camera)
        OpenGL.glMatrixMode(GLenum(GL_MODELVIEW))
        OpenGL.glLoadIdentity()
        applyLookAt(eye: cameraPosition, center: cameraLookAt, up: cameraUp)
        
        // Setup Lighting
        let lightPos: [Float] = [sunPosition.0, sunPosition.1, sunPosition.2, 1.0]
        let lightColor: [Float] = [
            sunColor.0 * sunIntensity,
            sunColor.1 * sunIntensity,
            sunColor.2 * sunIntensity,
            1.0
        ]
        OpenGL.glLightfv(GLenum(GL_LIGHT0), GLenum(GL_POSITION), lightPos)
        OpenGL.glLightfv(GLenum(GL_LIGHT0), GLenum(GL_DIFFUSE), lightColor)

        // Draw Geometry
        if !vertices.isEmpty {
            OpenGL.glBegin(GLenum(GL_TRIANGLES))
            for vertex in vertices {
                OpenGL.glColor4f(vertex.color.0, vertex.color.1, vertex.color.2, vertex.color.3)
                OpenGL.glNormal3f(vertex.normal.0, vertex.normal.1, vertex.normal.2)
                OpenGL.glVertex3f(vertex.position.0, vertex.position.1, vertex.position.2)
            }
            OpenGL.glEnd()
            vertices.removeAll()
        }

        OpenGL.glFlush()
    }
    
    // Helper: gluPerspective implementation
    private func applyPerspective(fov: Float, aspect: Float, zNear: Float, zFar: Float) {
        let ymax = zNear * tan(fov * Float.pi / 360.0)
        let xmax = ymax * aspect
        OpenGL.glFrustum(Double(-xmax), Double(xmax), Double(-ymax), Double(ymax), Double(zNear), Double(zFar))
    }
    
    // Helper: gluLookAt implementation
    private func applyLookAt(eye: (Float, Float, Float), center: (Float, Float, Float), up: (Float, Float, Float)) {
        var f = (center.0 - eye.0, center.1 - eye.1, center.2 - eye.2)
        var fMag = sqrt(f.0*f.0 + f.1*f.1 + f.2*f.2)
        f = (f.0/fMag, f.1/fMag, f.2/fMag)
        
        var u = (up.0, up.1, up.2)
        var upMag = sqrt(u.0*u.0 + u.1*u.1 + u.2*u.2)
        u = (u.0/upMag, u.1/upMag, u.2/upMag)
        
        var s = (f.1*u.2 - f.2*u.1, f.2*u.0 - f.0*u.2, f.0*u.1 - f.1*u.0)
        var sMag = sqrt(s.0*s.0 + s.1*s.1 + s.2*s.2)
        if sMag == 0 { s = (1, 0, 0) } else { s = (s.0/sMag, s.1/sMag, s.2/sMag) }
        
        u = (s.1*f.2 - s.2*f.1, s.2*f.0 - s.0*f.2, s.0*f.1 - s.1*f.0)
        
        // OpenGL uses column-major order
        var m: [Float] = [
            s.0, u.0, -f.0, 0,
            s.1, u.1, -f.1, 0,
            s.2, u.2, -f.2, 0,
            0,   0,    0,   1
        ]
        
        OpenGL.glMultMatrixf(&m)
        OpenGL.glTranslatef(-eye.0, -eye.1, -eye.2)
    }
}
