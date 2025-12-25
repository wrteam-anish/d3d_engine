import Metal
import MetalKit
import Foundation

struct Vertex {
    var position: SIMD3<Float>
    var color: SIMD4<Float>
}

class MetalRenderer: NSObject {
    private var device: MTLDevice
    private var commandQueue: MTLCommandQueue
    private var pipelineState: MTLRenderPipelineState?

    private var clearColor: MTLClearColor = MTLClearColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0)
    private var vertices: [Vertex] = []

    weak var metalView: MTKView?

    init(device: MTLDevice) {
        self.device = device
        self.commandQueue = device.makeCommandQueue()!

        super.init()

        setupPipeline()
    }

    private func setupPipeline() {
        let library = device.makeDefaultLibrary()
        let vertexFunction = library?.makeFunction(name: "vertex_main")
        let fragmentFunction = library?.makeFunction(name: "fragment_main")

        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = vertexFunction
        pipelineDescriptor.fragmentFunction = fragmentFunction
        pipelineDescriptor.colorAttachments[0].pixelFormat = .bgra8Unorm

        do {
            pipelineState = try device.makeRenderPipelineState(descriptor: pipelineDescriptor)
        } catch {
            print("Failed to create pipeline state: \(error)")
        }
    }

    func setClearColor(r: Float, g: Float, b: Float, a: Float) {
        clearColor = MTLClearColor(red: Double(r), green: Double(g), blue: Double(b), alpha: Double(a))
    }

    func addTriangle(vertices vertexData: [Float], colors colorData: [Float]) {
        guard vertexData.count >= 6 && colorData.count >= 9 else {
            print("Invalid vertex or color data")
            return
        }

        // Create 3 vertices for the triangle
        for i in 0..<3 {
            let position = SIMD3<Float>(
                vertexData[i * 2],
                vertexData[i * 2 + 1],
                0.0
            )
            let color = SIMD4<Float>(
                colorData[i * 3],
                colorData[i * 3 + 1],
                colorData[i * 3 + 2],
                1.0
            )
            vertices.append(Vertex(position: position, color: color))
        }
    }

    func present() {
        metalView?.setNeedsDisplay(metalView!.bounds)
    }

    func render(to view: MTKView) {
        guard let drawable = view.currentDrawable,
              let pipelineState = pipelineState,
              let commandBuffer = commandQueue.makeCommandBuffer() else {
            return
        }

        let renderPassDescriptor = MTLRenderPassDescriptor()
        renderPassDescriptor.colorAttachments[0].texture = drawable.texture
        renderPassDescriptor.colorAttachments[0].loadAction = .clear
        renderPassDescriptor.colorAttachments[0].clearColor = clearColor
        renderPassDescriptor.colorAttachments[0].storeAction = .store

        guard let renderEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            return
        }

        renderEncoder.setRenderPipelineState(pipelineState)

        // Draw vertices if any
        if !vertices.isEmpty {
            let vertexBuffer = device.makeBuffer(
                bytes: vertices,
                length: vertices.count * MemoryLayout<Vertex>.stride,
                options: []
            )

            renderEncoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
            renderEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: vertices.count)
        }

        renderEncoder.endEncoding()

        commandBuffer.present(drawable)
        commandBuffer.commit()

        // Clear vertices after rendering
        vertices.removeAll()
    }
}
