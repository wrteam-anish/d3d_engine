import 'dart:convert';
import 'dart:io';
import 'package:args/args.dart';
import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

void main(List<String> arguments) async {
  final parser = ArgParser();
  parser.addCommand('run');
  
  ArgResults results;
  try {
    results = parser.parse(arguments);
  } catch (e) {
    print('Error: $e');
    print('Usage: dart bin/velvet.dart run [target.dart]');
    exit(1);
  }

  if (results.command?.name != 'run') {
    print('Usage: dart bin/velvet.dart run [target.dart]');
    exit(1);
  }

  final targetFile = results.command!.rest.isNotEmpty 
      ? results.command!.rest.first 
      : 'bin/d3d_engine.dart';

  print('Velvet CLI');
  print('==========');
  
  // 1. Launch the macOS App (Host)
  print('Launching Host App...');
  final appPath = 'macos/build/Build/Products/Debug/Runner.app';
  if (await Directory(appPath).exists()) {
    await Process.run('open', [appPath]);
  } else {
    print('Error: Could not find Host App at $appPath');
    print('Please build the app first.');
    exit(1);
  }

  // 2. Run the Dart code with VM Service enabled
  print('Running $targetFile with Hot Reload support...');
  final process = await Process.start(
    'dart',
    ['run', '--enable-vm-service=0', targetFile],
    mode: ProcessStartMode.detachedWithStdio,
  );

  // Capture stdout/stderr
  process.stdout.transform(utf8.decoder).listen((data) {
    stdout.write(data); // Forward to CLI stdout
    
    // Detect VM Service URI
    if (data.contains('The Dart VM service is listening on')) {
      final uri = _extractVmServiceUri(data);
      if (uri != null) {
        _connectAndMonitor(uri);
      }
    }
  });
  
  process.stderr.transform(utf8.decoder).listen(stderr.write);

  print('Press "r" to Hot Reload, "R" to Hot Restart, "q" to quit.');
  
  // 3. Handle Input
  if (stdin.hasTerminal) {
    stdin.echoMode = false;
    stdin.lineMode = false;
  }
  
  stdin.listen((data) async {
    final char = String.fromCharCodes(data);
    if (char == 'r') {
      print('Performing Hot Reload...');
      await _hotReload();
    } else if (char == 'R') {
      print('Performing Hot Restart (not fully implemented)...');
      await _hotReload(); // Just reload for now
    } else if (char == 'q') {
      print('Quitting...');
      process.kill();
      exit(0);
    }
  });
}

String? _extractVmServiceUri(String output) {
  // Capture the URI (http or ws, localhost or 127.0.0.1)
  final regex = RegExp(r'((http|ws)://(127\.0\.0\.1|localhost):\d+/\S+/?)');
  final match = regex.firstMatch(output);
  if (match != null) {
      var uri = match.group(1)!;
      // Ensure we use ws scheme for the connection
      if (uri.startsWith('http')) {
          uri = uri.replaceFirst('http', 'ws');
          if (!uri.endsWith('/ws')) {
             if (uri.endsWith('/')) {
               uri = '${uri}ws';
             } else {
               uri = '$uri/ws';
             }
          }
      }
      return uri;
  }
  return null;
}

VmService? _serviceClient;
String? _isolateId;

Future<void> _connectAndMonitor(String uri) async {
  try {
    _serviceClient = await vmServiceConnectUri(uri);
    print('Connected to VM Service at $uri');
    
    final vm = await _serviceClient!.getVM();
    final isolateRef = vm.isolates!.first;
    _isolateId = isolateRef.id;
    
    print('Ready for Hot Reload.');
  } catch (e) {
    print('Failed to connect to VM Service: $e');
  }
}

Future<void> _hotReload() async {
  if (_serviceClient == null || _isolateId == null) {
    print('VM Service not connected yet.');
    return;
  }
  
  try {
    final report = await _serviceClient!.reloadSources(_isolateId!);
    if (report.success ?? false) {
      print('Reload successful!');
    } else {
      print('Reload failed.');
    }
  } catch (e) {
    print('Error during reload: $e');
  }
}
