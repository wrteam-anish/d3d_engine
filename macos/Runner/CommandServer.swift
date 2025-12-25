import Foundation
import Network

class CommandServer {
    private var listener: NWListener?
    private var connections: [NWConnection] = []
    
    // Delegate to handle partial commands
    private var buffer = ""
    
    init(port: UInt16 = 8080) {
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
                
                // Logger.log("Command: \(method)")
                
                switch method {
                case "clearColor":
                    if let r = args["r"] as? Double,
                       let g = args["g"] as? Double,
                       let b = args["b"] as? Double,
                       let a = args["a"] as? Double {
                        RendererBridge.clearColor(r: Float(r), g: Float(g), b: Float(b), a: Float(a))
                    }
                    
                case "drawTriangle":
                    if let vertices = args["vertices"] as? [Double],
                       let colors = args["colors"] as? [Double] {
                        let vertexNums = vertices.map { NSNumber(value: $0) }
                        let colorNums = colors.map { NSNumber(value: $0) }
                        RendererBridge.drawTriangle(vertices: vertexNums, colors: colorNums)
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
