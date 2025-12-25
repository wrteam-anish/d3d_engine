import 'dart:convert';
import 'dart:io';

/// D3D Engine - Platform Channel API for OpenGL rendering
///
/// Uses JSON messages over TCP Socket to communicate with the native macOS app.
/// The app reads these messages and executes OpenGL rendering commands.
class D3DEngine {
  static Socket? _socket;

  /// Connect to the specified host and port (includes automatic retries)
  static Future<void> connect({String host = 'localhost', int port = 8080}) async {
    const int maxRetries = 20;
    const Duration retryDelay = Duration(milliseconds: 200);

    for (int i = 0; i < maxRetries; i++) {
        try {
          _socket = await Socket.connect(host, port);
          print('Connected to D3D Engine at $host:$port');
          return;
        } catch (e) {
          if (i == maxRetries - 1) {
             print('Failed to connect to D3D Engine after $maxRetries attempts: $e');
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
    
    final message = jsonEncode({
      'method': method,
      'args': args
    });
    _socket!.writeln(message);
    // _socket!.flush(); // Fire and forget to keep performance up and API synchronous
  }

  /// Clear the screen with the specified color
  ///
  /// [r], [g], [b], [a] values should be between 0.0 and 1.0
  static void clearColor(double r, double g, double b, double a) {
    _sendCommand('clearColor', {'r': r, 'g': g, 'b': b, 'a': a});
  }

  /// Draw a triangle with the specified vertices and colors
  ///
  /// [vertices]: [x1, y1, x2, y2, x3, y3] - 6 values for 3 vertices (2D coords)
  /// Coordinates range from -1.0 to 1.0 (OpenGL normalized device coordinates)
  ///
  /// [colors]: [r1, g1, b1, r2, g2, b2, r3, g3, b3] - 9 values for RGB colors
  /// Color values should be between 0.0 and 1.0
  static void drawTriangle(List<double> vertices, List<double> colors) {
    if (vertices.length < 6) {
      throw ArgumentError('vertices must contain at least 6 values');
    }
    if (colors.length < 9) {
      throw ArgumentError('colors must contain at least 9 values');
    }

    _sendCommand('drawTriangle', {'vertices': vertices, 'colors': colors});
  }

  /// Present the current frame to the screen
  ///
  /// Call this after all drawing commands to display the rendered frame.
  static void present() {
    _sendCommand('present', {});
  }
}
