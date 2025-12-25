import 'dart:async';
import 'dart:io';
import 'package:d3d_engine/d3d_engine.dart';

void main(List<String> arguments) async {
  print('D3D Engine starting...');

  // Connect to the engine (this will retry until connected or timeout)
  try {
     await D3DEngine.connect();
  } catch (e) {
     print('Could not connect to engine. Please ensure the app is running.');
     exit(1);
  }

  // Give the app time to initialize the window
  await Future.delayed(Duration(milliseconds: 500)); 

  print('Dart program running... Press Ctrl+C to exit');

  // Game Loop
  while (true) {
    renderFrame();
    // Cap at ~60 FPS
    await Future.delayed(Duration(milliseconds: 16));
  }
}

void renderFrame() {
  try {
    // Clear to blue background
    // print('Clearing screen to blue...');
    D3DEngine.clearColor(0.0, 01, 1.0, 1.0);

    // Draw a red triangle
    // print('Drawing red triangle...');
    D3DEngine.drawTriangle(
      [
        0.0,
        0.5,
        -0.5,
        -0.5,
        0.5,
        -0.5,
      ], // Triangle vertices (x,y for each point)
      [
        1.0,
        0.0,
        0.0,
        1.0,
        0.0,
        0.0,
        1.0,
        0.0,
        0.0,
      ], // Red color for all vertices
    );

    // Present the frame
    // print('Presenting frame...');
    D3DEngine.present();

    // print('Frame rendered successfully!');
  } catch (e) {
    print('Error rendering: $e');
  }
}
