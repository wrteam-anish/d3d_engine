import 'dart:async';
import 'package:vector_math/vector_math.dart';
import '../d3d_engine.dart';

enum VelvetMode {
  perspective,
  orthographic, // Not implemented yet
}

class Window {
  final int width;
  final int height;
  final String title;

  Window(this.width, this.height, this.title);
}

class Color {
  final double r, g, b, a;

  const Color(this.r, this.g, this.b, this.a);

  List<double> get list => [r, g, b, a];
}

class Cube {
  Vector3 position;
  Color color;
  double size;
  Vector3 rotation = Vector3.zero();

  Cube({required this.position, required this.color, required this.size});
}

class Key {
  final int code;
  const Key(this.code);

  static const arrowLeft = Key(123);
  static const arrowRight = Key(124);
  static const arrowDown = Key(125);
  static const arrowUp = Key(126);
  static const space = Key(49);
  static const escape = Key(53);

  @override
  bool operator ==(Object other) => other is Key && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

enum MouseButton { left, right, other }

class MouseAction {
  final double x;
  final double y;
  final double z; // For scroll wheel or 3D gestures
  final MouseButton button;

  MouseAction(this.x, this.y, this.z, this.button);
}

class Velvet {
  final Window window;
  final VelvetMode mode;
  final List<Cube> _cubes = [];

  // Camera state
  Vector3? _cameraPos;
  Vector3? _cameraLookAt;
  Vector3? _cameraUp;
  double _fov = 45.0;

  // Sun state
  Vector3? _sunPos;
  Color? _sunColor;
  double _sunIntensity = 1.0;

  // Input state
  Function(dynamic)? _inputCallback;

  Velvet({required this.window, required this.mode});

  void createCamera({
    required Vector3 position,
    required Vector3 lookAt,
    required Vector3 up,
    double fieldOfView = 45.0,
  }) {
    _cameraPos = position;
    _cameraLookAt = lookAt;
    _cameraUp = up;
    _fov = fieldOfView;
  }

  void createSun({
    required Vector3 position,
    required Color color,
    double intensity = 1.0,
    double radius = 1.0,
  }) {
    _sunPos = position;
    _sunColor = color;
    _sunIntensity = intensity;
  }

  Cube cube({
    required Vector3 position,
    required Color color,
    double size = 1.0,
  }) {
    final cube = Cube(position: position, color: color, size: size);
    _cubes.add(cube);
    return cube;
  }

  void input(Function(dynamic) callback) {
    _inputCallback = callback;
  }

  void setMouseLock(bool locked) {
    D3DEngine.setMouseLock(locked);
  }

  Future<void> run({required Function(double dt) loop}) async {
    // Initial connection
    await D3DEngine.connect();

    // Listen for inputs
    if (_inputCallback != null) {
      D3DEngine.onEvent.listen((event) {
        final type = event['type'];
        if (type == 'keyDown') {
          _inputCallback!(Key(event['keyCode']));
        } else if (type == 'mouseDown' ||
            type == 'mouseUp' ||
            type == 'mouseDrag') {
          double x, y;
          if (type == 'mouseDrag') {
            // Use deltas for smooth relative movement
            x = (event['deltaX'] as num?)?.toDouble() ?? 0.0;
            y = (event['deltaY'] as num?)?.toDouble() ?? 0.0;
            // Invert Y delta because screen coords are top-down but 3D often wants bottom-up or standard cartesian
            // Actually, let's keep it raw. User can invert.
          } else {
            x = (event['x'] as num?)?.toDouble() ?? 0.0;
            y = (event['y'] as num?)?.toDouble() ?? 0.0;
          }

          _inputCallback!(MouseAction(x, y, 0.0, MouseButton.left));
        } else if (type == 'scroll') {
          // Map scroll to Z
          double z = (event['deltaZ'] as num?)?.toDouble() ?? 0.0;
          _inputCallback!(MouseAction(0, 0, z, MouseButton.other));
        }
      });
    }

    // Game Loop
    // Simple delta time calculation (fixed 16ms for now for simplicity in MVP)
    double dt = 0.016;

    while (true) {
      // 1. Run user logic
      loop(dt);

      // 2. Clear Screen
      // Default dark background
      D3DEngine.clearColor(0.1, 0.1, 0.1, 1.0);

      // 3. Update Camera
      if (_cameraPos != null) {
        D3DEngine.setCamera(
          [_cameraPos!.x, _cameraPos!.y, _cameraPos!.z],
          [_cameraLookAt!.x, _cameraLookAt!.y, _cameraLookAt!.z],
          [_cameraUp!.x, _cameraUp!.y, _cameraUp!.z],
          _fov,
        );
      }

      // 4. Update Sun
      if (_sunPos != null) {
        D3DEngine.setSun(
          [_sunPos!.x, _sunPos!.y, _sunPos!.z],
          _sunColor!.list,
          _sunIntensity,
        );
      }

      // 5. Draw Objects
      for (var cube in _cubes) {
        _drawCube(cube);
      }

      // 6. Present
      D3DEngine.present();

      await Future.delayed(Duration(milliseconds: 16));
    }
  }

  void _drawCube(Cube cube) {
    double s = cube.size / 2.0;

    // Define vertices relative to center
    // We need 6 faces, 2 triangles each = 12 triangles

    // Helper to rotate point
    Vector3 transform(Vector3 p) {
      // Combine rotations? For now just simple rotation + translation
      // Applying simple Euler rotation manually or via matrix
      Matrix4 m = Matrix4.identity();
      m.translate(cube.position);
      m.rotateX(cube.rotation.x);
      m.rotateY(cube.rotation.y);
      m.rotateZ(cube.rotation.z);

      return m.transform3(p);
    }

    // 8 Corners of a specific face... simpler to just define normals and faces
    // Front Face (Z+)
    _quad(
      transform(Vector3(-s, -s, s)),
      transform(Vector3(s, -s, s)),
      transform(Vector3(s, s, s)),
      transform(Vector3(-s, s, s)),
      Vector3(0, 0, 1),
      cube.color,
    );

    // Back Face (Z-)
    _quad(
      transform(Vector3(s, -s, -s)),
      transform(Vector3(-s, -s, -s)),
      transform(Vector3(-s, s, -s)),
      transform(Vector3(s, s, -s)),
      Vector3(0, 0, -1),
      cube.color,
    );

    // Top Face (Y+)
    _quad(
      transform(Vector3(-s, s, s)),
      transform(Vector3(s, s, s)),
      transform(Vector3(s, s, -s)),
      transform(Vector3(-s, s, -s)),
      Vector3(0, 1, 0),
      cube.color,
    );

    // Bottom Face (Y-)
    _quad(
      transform(Vector3(-s, -s, -s)),
      transform(Vector3(s, -s, -s)),
      transform(Vector3(s, -s, s)),
      transform(Vector3(-s, -s, s)),
      Vector3(0, -1, 0),
      cube.color,
    );

    // Right Face (X+)
    _quad(
      transform(Vector3(s, -s, s)),
      transform(Vector3(s, -s, -s)),
      transform(Vector3(s, s, -s)),
      transform(Vector3(s, s, s)),
      Vector3(1, 0, 0),
      cube.color,
    );

    // Left Face (X-)
    _quad(
      transform(Vector3(-s, -s, -s)),
      transform(Vector3(-s, -s, s)),
      transform(Vector3(-s, s, s)),
      transform(Vector3(-s, s, -s)),
      Vector3(-1, 0, 0),
      cube.color,
    );
  }

  void _quad(
    Vector3 p1,
    Vector3 p2,
    Vector3 p3,
    Vector3 p4,
    Vector3 normal,
    Color color,
  ) {
    // Triangle 1: p1, p2, p3
    D3DEngine.drawTriangle(
      [p1.x, p1.y, p1.z, p2.x, p2.y, p2.z, p3.x, p3.y, p3.z],
      [
        normal.x,
        normal.y,
        normal.z,
        normal.x,
        normal.y,
        normal.z,
        normal.x,
        normal.y,
        normal.z,
      ],
      [...color.list, ...color.list, ...color.list],
    );

    // Triangle 2: p1, p3, p4
    D3DEngine.drawTriangle(
      [p1.x, p1.y, p1.z, p3.x, p3.y, p3.z, p4.x, p4.y, p4.z],
      [
        normal.x,
        normal.y,
        normal.z,
        normal.x,
        normal.y,
        normal.z,
        normal.x,
        normal.y,
        normal.z,
      ],
      [...color.list, ...color.list, ...color.list],
    );
  }
}
