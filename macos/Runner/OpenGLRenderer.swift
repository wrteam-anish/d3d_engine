import Cocoa
import OpenGL.GL

struct GLVertex {
    var position: (Float, Float, Float)
    var color: (Float, Float, Float, Float)
}

class OpenGLRenderer {
    private var clearColor: (Float, Float, Float, Float) = (0.0, 0.0, 0.0, 1.0)
    private var vertices: [GLVertex] = []

    weak var glView: OpenGLView?

    func setClearColor(r: Float, g: Float, b: Float, a: Float) {
        clearColor = (r, g, b, a)
        print("OpenGL: Set clear color to (\(r), \(g), \(b), \(a))")
    }

    func addTriangle(vertices vertexData: [Float], colors colorData: [Float]) {
        guard vertexData.count >= 6 && colorData.count >= 9 else {
            print("OpenGL: Invalid vertex or color data")
            return
        }

        // Create 3 vertices for the triangle
        for i in 0..<3 {
            let position = (
                vertexData[i * 2],
                vertexData[i * 2 + 1],
                Float(0.0)
            )
            let color = (
                colorData[i * 3],
                colorData[i * 3 + 1],
                colorData[i * 3 + 2],
                Float(1.0)
            )
            vertices.append(GLVertex(position: position, color: color))
        }

        print("OpenGL: Added triangle with \(vertices.count) vertices total")
    }

    func present() {
        print("OpenGL: Present called, requesting redraw")
        glView?.needsDisplay = true
    }

    func render() {
        print("OpenGL: Rendering frame...")

        // Clear the screen
        OpenGL.glClearColor(clearColor.0, clearColor.1, clearColor.2, clearColor.3)
        OpenGL.glClear(GLbitfield(GL_COLOR_BUFFER_BIT))

        // Draw vertices if any
        if !vertices.isEmpty {
            print("OpenGL: Drawing \(vertices.count) vertices")

            OpenGL.glBegin(GLenum(GL_TRIANGLES))
            for vertex in vertices {
                OpenGL.glColor4f(vertex.color.0, vertex.color.1, vertex.color.2, vertex.color.3)
                OpenGL.glVertex3f(vertex.position.0, vertex.position.1, vertex.position.2)
            }
            OpenGL.glEnd()

            // Clear vertices after rendering
            vertices.removeAll()
        }

        OpenGL.glFlush()
        print("OpenGL: Frame rendered")
    }
}
