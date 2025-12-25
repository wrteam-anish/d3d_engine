import 'dart:math';

import 'package:d3d_engine/src/velvet.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  var app = Velvet(
    window: Window(600, 500, 'Title'),
    mode: VelvetMode.perspective,
  );

  app.createCamera(
    position: Vector3(0, 0, 5),
    lookAt: Vector3(0, 0, 0),
    up: Vector3(0, 1, 0),
    fieldOfView: 45.0,
  );

  app.createSun(
    position: Vector3(0, 0, 5),
    color: Color(1, 1, 1, 1),
    intensity: 1,
    radius: 10,
  );

  var cube = app.cube(
    position: Vector3(0, 0, 0),
    color: Color(1, 0, 0, 1),
    size: 1.0,
  );

  app.run(
    loop: (dt) {
      // var r = Random().nextDouble();
      // var g = Random().nextDouble();
      // var b = Random().nextDouble();
      // cube.color = Color(r, g, b, 1);
      cube.rotation += Vector3(0.3 * dt, 0.3 * dt, 0.3 * dt);
    },
  );

  bool isLocked = false;

  app.input((input) {
    // Standard Movement
    if (input == Key.arrowUp) cube.position += Vector3(0, 0, 1);
    if (input == Key.arrowDown) cube.position -= Vector3(0, 0, 1);
    if (input == Key.arrowLeft) cube.position -= Vector3(1, 0, 0);
    if (input == Key.arrowRight) cube.position += Vector3(1, 0, 0);

    // Toggle Lock
    if (input == Key.escape) {
      isLocked = false;
      app.setMouseLock(false);
      print("Mouse Unlocked");
    }

    if (input is MouseAction) {
      if (input.button == MouseButton.left && !isLocked) {
        isLocked = true;
        app.setMouseLock(true);
        print("Mouse Locked");
      }

      // Use Mouse Input (only when locked or dragging?)
      // For this demo, let's just always apply if it's a drag/move event
      cube.position += Vector3(input.x * 0.1, -input.y * 0.1, input.z);
    }
  });
}
