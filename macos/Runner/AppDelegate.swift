import Cocoa

class Logger {
    static let logFile = URL(fileURLWithPath: "/tmp/d3d_debug.log")

    static func log(_ message: String) {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let logMessage = "[\(timestamp)] \(message)\n"
        
        if let data = logMessage.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: logFile.path) {
                if let fileHandle = try? FileHandle(forWritingTo: logFile) {
                    fileHandle.seekToEndOfFile()
                    fileHandle.write(data)
                    fileHandle.closeFile()
                }
            } else {
                try? data.write(to: logFile)
            }
        }
        print(message) // Also print to stdout
    }
}

// @main - disabled, using main.swift instead
class AppDelegate: NSObject, NSApplicationDelegate {
    var window: AppWindow?
    var server: CommandServer?

    override init() {
        super.init()
        Logger.log("========== AppDelegate initialized ==========")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Logger.log("App launching...")

        // Activate the app to bring it to front
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        Logger.log("Creating window...")
        // Create and show the window
        window = AppWindow()
        Logger.log("Window created: \(window != nil)")

        // Start Command Server
        Logger.log("Starting Command Server...")
        server = CommandServer()
        Logger.log("Server started")
    }

    func applicationWillTerminate(_ notification: Notification) {
        Logger.log("App terminating...")
        server?.stop()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
