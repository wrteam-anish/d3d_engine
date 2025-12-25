import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// D3D Engine - Platform Channel API for OpenGL rendering
///
/// Uses JSON messages over TCP Socket to communicate with the native macOS app.
/// The app reads these messages and executes OpenGL rendering commands.
class D3DEngine {
  static Socket? _socket;

  static final _eventController =
      StreamController<Map<String, dynamic>>.broadcast();
  static Stream<Map<String, dynamic>> get onEvent => _eventController.stream;

  /// Connect to the specified host and port (includes automatic retries)
  static Future<void> connect({
    String host = 'localhost',
    int port = 8080,
  }) async {
    const int maxRetries = 20;
    const Duration retryDelay = Duration(milliseconds: 200);

    for (int i = 0; i < maxRetries; i++) {
      try {
        _socket = await Socket.connect(host, port);
        print('Connected to D3D Engine at $host:$port');

        // Listen for events
        _socket!
            .cast<List<int>>()
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(
              (line) {
                if (line.isEmpty) return;
                try {
                  final event = jsonDecode(line);
                  if (event is Map<String, dynamic>) {
                    _eventController.add(event);
                  }
                } catch (e) {
                  print('Error parsing event: $e');
                }
              },
              onDone: () {
                print('Connection closed by server');
                _socket = null;
              },
              onError: (e) {
                print('Connection error: $e');
                _socket = null;
              },
            );

        return;
      } catch (e) {
        if (i == maxRetries - 1) {
          print(
            'Failed to connect to D3D Engine after $maxRetries attempts: $e',
          );
          rethrow;
        }
        await Future.delayed(retryDelay);
      }
    }
  }

  /// Close the connection
  static void close() {
    _socket?.destroy();
    _socket = null;
  }

  static void _sendCommand(String method, Map<String, dynamic> args) {
    if (_socket == null) {
      print('Warning: Not connected to D3D Engine. Call connect() first.');
      return;
    }

    final message = jsonEncode({'method': method, 'args': args});
    _socket!.writeln(message);
    // _socket!.flush(); // Fire and forget to keep performance up and API synchronous
  }

  /// Clear the screen with the specified color
  ///
  /// [r], [g], [b], [a] values should be between 0.0 and 1.0
  static void clearColor(double r, double g, double b, double a) {
    _sendCommand('clearColor', {'r': r, 'g': g, 'b': b, 'a': a});
  }

  /// Set the camera position and orientation
  /// [position], [lookAt], [up] are [x, y, z] vectors
  static void setCamera(
    List<double> position,
    List<double> lookAt,
    List<double> up,
    double fov,
  ) {
    _sendCommand('setCamera', {
      'position': position,
      'lookAt': lookAt,
      'up': up,
      'fov': fov,
    });
  }

  /// Set the sun (light source) properties
  static void setSun(
    List<double> position,
    List<double> color,
    double intensity,
  ) {
    _sendCommand('setSun', {
      'position': position,
      'color': color,
      'intensity': intensity,
    });
  }

  /// Draw a triangle with the specified vertices, normals, and colors
  ///
  /// [vertices]: [x1, y1, z1, x2, y2, z2, x3, y3, z3] - 9 values
  /// [normals]: [nx1, ny1, nz1, ...] - 9 values
  /// [colors]: [r1, g1, b1, a1, ...] - 12 values (RGBA)
  static void drawTriangle(
    List<double> vertices,
    List<double> normals,
    List<double> colors,
  ) {
    // Basic validation (optional)
    if (vertices.length < 9)
      throw ArgumentError('vertices must contain at least 9 values (3x3)');

    _sendCommand('drawTriangle', {
      'vertices': vertices,
      'normals': normals,
      'colors': colors,
    });
  }

  /// Present the current frame to the screen
  ///
  /// Call this after all drawing commands to display the rendered frame.
  /// Present the current frame to the screen
  ///
  /// Call this after all drawing commands to display the rendered frame.
  static void present() {
    _sendCommand('present', {});
  }

  /// Lock or unlock the mouse cursor
  ///
  /// When locked, the cursor is hidden and infinite movement is enabled.
  static void setMouseLock(bool locked) {
    _sendCommand('setMouseLock', {'locked': locked});
  }
}
