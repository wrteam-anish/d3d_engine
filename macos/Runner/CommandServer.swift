import Foundation
import Network

class CommandServer {
    private var listener: NWListener?
    private var connections: [NWConnection] = []
    
    // Delegate to handle partial commands
    private var buffer = ""
    
    static let shared = CommandServer()
    
    private init(port: UInt16 = 8080) {
        let params = NWParameters.tcp
        
        do {
            self.listener = try NWListener(using: params, on: NWEndpoint.Port(integerLiteral: port))
            self.listener?.stateUpdateHandler = { state in
                Logger.log("Server state: \(state)")
            }
            self.listener?.newConnectionHandler = { [weak self] connection in
                Logger.log("New connection: \(connection)")
                self?.handleConnection(connection)
            }
            self.listener?.start(queue: .main)
            Logger.log("CommandServer started on port \(port)")
        } catch {
            Logger.log("Failed to start server: \(error)")
        }
    }
    
    private func handleConnection(_ connection: NWConnection) {
        connections.append(connection)
        connection.start(queue: .main)
        receive(on: connection)
    }
    
    func sendEvent(_ data: [String: Any]) {
        guard let jsonData = try? JSONSerialization.data(withJSONObject: data),
              let jsonString = String(data: jsonData, encoding: .utf8) else { return }
        
        let message = jsonString + "\n"
        let content = message.data(using: .utf8)
        
        for connection in connections {
            connection.send(content: content, completion: .contentProcessed { error in
                if let error = error {
                    Logger.log("Send error: \(error)")
                }
            })
        }
    }
    
    private func receive(on connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] (data, context, isComplete, error) in
            if let error = error {
                Logger.log("Connection error: \(error)")
                connection.cancel()
                return
            }
            
            if let data = data, let text = String(data: data, encoding: .utf8) {
                self?.processReceivedCallback(text)
            }
            
            if isComplete {
                connection.cancel()
            } else {
                self?.receive(on: connection)
            }
        }
    }
    
    private func processReceivedCallback(_ text: String) {
        buffer += text
        
        // Split by newline
        var lines = buffer.components(separatedBy: "\n")
        
        // Keep the last part if not complete (doesn't end with newline)
        if buffer.hasSuffix("\n") {
            buffer = ""
        } else {
            buffer = lines.removeLast()
        }
        
        for line in lines where !line.isEmpty {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.starts(with: "{") {
                // Dispatch to main thread just in case, though we are on .main queue
                DispatchQueue.main.async {
                    self.handleRenderCommand(trimmed)
                }
            } else {
                Logger.log("Received non-JSON: \(trimmed)")
            }
        }
    }
    
    private func handleRenderCommand(_ jsonString: String) {
        guard let jsonData = jsonString.data(using: .utf8) else { return }
        
        do {
            if let json = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
               let method = json["method"] as? String,
               let args = json["args"] as? [String: Any] {
                
                switch method {
                case "clearColor":
                    if let r = args["r"] as? Double,
                       let g = args["g"] as? Double,
                       let b = args["b"] as? Double,
                       let a = args["a"] as? Double {
                        RendererBridge.clearColor(r: Float(r), g: Float(g), b: Float(b), a: Float(a))
                    }

                case "setCamera":
                    if let pos = args["position"] as? [Any],
                       let lookAt = args["lookAt"] as? [Any],
                       let up = args["up"] as? [Any],
                       let fov = args["fov"] as? NSNumber {
                        
                        let posFloats = pos.compactMap { ($0 as? NSNumber)?.floatValue }
                        let lookAtFloats = lookAt.compactMap { ($0 as? NSNumber)?.floatValue }
                        let upFloats = up.compactMap { ($0 as? NSNumber)?.floatValue }
                        
                        if posFloats.count >= 3 && lookAtFloats.count >= 3 && upFloats.count >= 3 {
                            RendererBridge.setCamera(
                                pos: posFloats,
                                lookAt: lookAtFloats,
                                up: upFloats,
                                fov: fov.floatValue
                            )
                        }
                    }

                    case "setSun":
                    if let pos = args["position"] as? [Any],
                       let color = args["color"] as? [Any],
                       let intensity = args["intensity"] as? NSNumber {
                        
                        let posFloats = pos.compactMap { ($0 as? NSNumber)?.floatValue }
                        let colorFloats = color.compactMap { ($0 as? NSNumber)?.floatValue }
                        
                        if posFloats.count >= 3 && colorFloats.count >= 4 {
                            RendererBridge.setSun(
                                pos: posFloats,
                                color: colorFloats,
                                intensity: intensity.floatValue
                            )
                        }
                    }
                    
                case "setMouseLock":
                    if let locked = args["locked"] as? Bool {
                        RendererBridge.setMouseLock(locked)
                    }
                    
                case "drawTriangle":
                    // Handle [Any] to support mixed Int/Double in JSON arrays
                    if let vertices = args["vertices"] as? [Any],
                       let colors = args["colors"] as? [Any] {
                        
                        let vertexNums = vertices.compactMap { $0 as? NSNumber }
                        let colorNums = colors.compactMap { $0 as? NSNumber }
                        
                        // Optional normals
                        let normals = args["normals"] as? [Any] ?? []
                        let normalNums = normals.compactMap { $0 as? NSNumber }
                        
                        if vertexNums.count == vertices.count && colorNums.count == colors.count {
                             RendererBridge.drawTriangle(vertices: vertexNums, normals: normalNums, colors: colorNums)
                        }
                    }
                    
                case "present":
                    RendererBridge.present()
                    
                default:
                    Logger.log("Unknown command: \(method)")
                }
            }
        } catch {
            Logger.log("JSON Parse Error: \(error)")
        }
    }
    
    func stop() {
        listener?.cancel()
        for connection in connections {
            connection.cancel()
        }
    }
}
