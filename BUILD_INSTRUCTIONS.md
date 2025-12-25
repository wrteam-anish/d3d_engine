# D3D Engine - Build Instructions

## Overview
This is a macOS application that embeds the Dart runtime and provides Metal rendering capabilities for Dart programs. It's similar to Flutter but uses a custom Metal rendering layer instead of Flutter's UI framework.

## Architecture
```
┌─────────────────────────────────────┐
│   macOS App (Swift + Metal)         │
│   - MetalView & MetalRenderer        │
│   - Native C bindings for Dart FFI  │
└─────────────────────────────────────┘
              ↕ FFI
┌─────────────────────────────────────┐
│   Dart Runtime (subprocess)          │
│   - Runs bin/d3d_engine.dart        │
│   - Calls native functions via FFI  │
└─────────────────────────────────────┘
```

## Prerequisites
- macOS 11.0 or later
- Xcode 14 or later
- Dart SDK 3.10.1 or later installed at `/usr/local/bin/dart`

## Project Structure
```
d3d_engine/
├── bin/
│   └── d3d_engine.dart          # Dart entry point
├── lib/
│   └── d3d_engine.dart          # Dart FFI API
├── macos/
│   ├── Runner/
│   │   ├── AppDelegate.swift    # App lifecycle
│   │   ├── AppWindow.swift      # Window management
│   │   ├── DartVM.swift         # Dart runtime launcher
│   │   ├── MetalRenderer.swift  # Metal rendering logic
│   │   ├── MetalView.swift      # Metal view (MTKView)
│   │   ├── Shaders.metal        # GPU shaders
│   │   ├── native_bindings.h    # C API for Dart FFI
│   │   ├── native_bindings.m    # C implementation
│   │   ├── Runner-Bridging-Header.h # Swift-ObjC bridge
│   │   ├── Info.plist           # App metadata
│   │   ├── DebugProfile.entitlements
│   │   └── Release.entitlements
│   └── Runner.xcodeproj/        # Xcode project (to be created)
└── pubspec.yaml                 # Dart dependencies
```

## Step 1: Create Xcode Project

Since the Xcode project file is complex, you'll need to create it manually:

1. Open Xcode
2. Select "Create a new Xcode project"
3. Choose "macOS" → "App"
4. Fill in:
   - Product Name: `Runner`
   - Organization Identifier: `com.d3dengine`
   - Interface: `Storyboard`
   - Language: `Swift`
   - Save location: `d3d_engine/macos/`

5. **Important**: When prompted, select the `d3d_engine/macos/` folder (NOT create a new Runner folder)

## Step 2: Configure Xcode Project

### A. Add Existing Files to Project

1. In Xcode, right-click on "Runner" folder in the sidebar
2. Select "Add Files to Runner..."
3. Navigate to `macos/Runner/` and add ALL the files:
   - `AppDelegate.swift` (replace the generated one)
   - `AppWindow.swift`
   - `DartVM.swift`
   - `MetalRenderer.swift`
   - `MetalView.swift`
   - `Shaders.metal`
   - `native_bindings.h`
   - `native_bindings.m`
   - `Runner-Bridging-Header.h`
4. Make sure "Copy items if needed" is **unchecked**
5. Make sure "Runner" target is **checked**

### B. Configure Build Settings

1. Select the "Runner" project in the navigator
2. Select "Runner" target
3. Go to "Build Settings" tab
4. Search for "Bridging Header" and set:
   - **Objective-C Bridging Header**: `Runner/Runner-Bridging-Header.h`

5. Search for "Swift Compiler - Language" and set:
   - **Swift Language Version**: Swift 5

6. Go to "Signing & Capabilities" tab:
   - Select your development team
   - Ensure "Automatically manage signing" is checked

7. Go to "Info" tab:
   - Set **Bundle Identifier**: `com.d3dengine.app`
   - Set **Deployment Target**: macOS 11.0

### C. Remove Generated Files

1. Delete the generated files from the project (if they exist):
   - `Main.storyboard` (we're creating the window programmatically)
   - `ViewController.swift` (not needed)

2. In `Info.plist`:
   - Remove the key `NSMainStoryboardFile` (or `Main storyboard file base name`)
   - This ensures our programmatic window is used

## Step 3: Build Configuration

### A. Entitlements

1. Select "Runner" target → "Signing & Capabilities"
2. For Debug configuration:
   - Select "Debug" scheme
   - Go to "Signing & Capabilities"
   - Set **Code Signing Entitlements**: `Runner/DebugProfile.entitlements`
3. For Release configuration:
   - Select "Release" scheme
   - Set **Code Signing Entitlements**: `Runner/Release.entitlements`

### B. Assets

The app icon assets are already set up in `Assets.xcassets/AppIcon.appiconset/`. You can add custom icons later if desired.

## Step 4: Build and Run

### Option A: Build from Xcode

1. In Xcode, select "My Mac" as the run destination
2. Press Cmd+B to build
3. Press Cmd+R to run

### Option B: Build from Command Line

```bash
cd macos
xcodebuild -project Runner.xcodeproj -scheme Runner -configuration Debug build
```

To run the built app:
```bash
open build/Debug/Runner.app
```

## How It Works

### 1. App Startup
- `AppDelegate` launches when the app starts
- Creates an `AppWindow` with Metal rendering view
- Starts the `DartVM` which runs `bin/d3d_engine.dart` as a subprocess

### 2. Dart Execution
- Dart code runs in a separate process (via `dart` command)
- Dart loads `lib/d3d_engine.dart` which sets up FFI bindings
- Dart calls native functions like `native_clear_color()`, `native_draw_triangle()`

### 3. Rendering
- Native functions in `native_bindings.m` receive calls from Dart
- Calls are forwarded to `MetalRenderer.swift`
- `MetalRenderer` manages Metal command buffers and GPU rendering
- When `present()` is called, the Metal view refreshes

### 4. Communication Flow
```
Dart Code (bin/d3d_engine.dart)
    ↓ [calls D3DEngine.clearColor()]
FFI Binding (lib/d3d_engine.dart)
    ↓ [looks up native_clear_color symbol]
C Bindings (native_bindings.m)
    ↓ [calls Swift via bridging header]
MetalRenderer.swift
    ↓ [updates Metal state]
GPU (via Metal API)
    → Renders to screen
```

## Expected Behavior

When you run the app:
1. A window opens (800x600 pixels, titled "D3D Engine")
2. After 1 second, the Dart program executes
3. The screen clears to blue
4. A red triangle appears in the center
5. Console output shows:
   ```
   Dart VM started successfully
   D3D Engine starting...
   Clearing screen to blue...
   Drawing red triangle...
   Presenting frame...
   Frame rendered successfully!
   ```

## Troubleshooting

### "Dart not found" error
- Ensure Dart is installed: `which dart`
- If not at `/usr/local/bin/dart`, update the path in `DartVM.swift:8`

### Bridging header not found
- Verify the bridging header path in Build Settings
- Ensure `Runner-Bridging-Header.h` exists in `macos/Runner/`

### "Undefined symbols" or linking errors
- Make sure all Swift and Objective-C files are added to the target
- Check that `native_bindings.m` is in "Compile Sources" build phase

### Metal errors
- Ensure your Mac supports Metal (macOS 10.11+)
- Check that Shaders.metal is in "Compile Sources"

### FFI lookup fails
- The Dart code loads symbols from the executable: `DynamicLibrary.executable()`
- Ensure native_bindings.m functions are marked `extern "C"` (they are)
- Check that the app is built before running Dart code

## Extending the Engine

### Adding More Rendering Primitives

1. Add C function declaration in `native_bindings.h`:
```c
void native_draw_line(float* points, int count);
```

2. Implement in `native_bindings.m`:
```objc
void native_draw_line(float* points, int count) {
    MetalRenderer *renderer = getGlobalRenderer();
    // ...
}
```

3. Add Swift method to `MetalRenderer.swift`:
```swift
func addLine(points: [Float]) {
    // Implement line rendering
}
```

4. Add Dart API in `lib/d3d_engine.dart`:
```dart
typedef NativeDrawLineFunc = ffi.Void Function(
    ffi.Pointer<ffi.Float> points, ffi.Int count);
typedef DartDrawLineFunc = void Function(
    ffi.Pointer<ffi.Float> points, int count);

final DartDrawLineFunc _nativeDrawLine = nativeLib
    .lookup<ffi.NativeFunction<NativeDrawLineFunc>>('native_draw_line')
    .asFunction();

static void drawLine(List<double> points) {
    // Implement FFI call
}
```

## Next Steps

- Add more rendering primitives (lines, rectangles, circles, textures)
- Implement transformation matrices for rotation/scaling
- Add input handling (mouse, keyboard events)
- Support custom shaders
- Add 3D rendering capabilities

## License

Copyright © 2025 d3d_engine. All rights reserved.
