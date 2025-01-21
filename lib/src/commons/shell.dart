import 'dart:isolate';

import 'package:flutter_adb/flutter_adb.dart';

Future<String> runShellCommand(String command, bool isolate) async {
  String rs = '';
  try {
    print('runShellCommand: $command');
    rs = await commandShell('127.0.0.1', command, isolate);
    print('runShellCommand response: $rs');
  } catch (e) {
    print('Error runShellCommand: $e');
  }
  return rs;
}

Future<bool> runShellCommands(List<String> commands, isolate) async {
  commands.add('echo "Success"');
  String command = 'su -c \'${commands.join(' && ')}\'';

  bool rs = false;
  try {
    print('runShellCommands: $command');
    String reponse = await commandShell('127.0.0.1', command, isolate);
    print('runShellCommands responses: $reponse');
    rs = reponse.contains('Success');
  } catch (e) {
    print('Error runShellCommands: $e');
  }

  return rs;
}

Future<String> commandShell(
    String ipAddress, String command, bool isolate) async {
  if (!isolate) {
    return await Adb.sendSingleCommand(command, ip: ipAddress);
  }

  final receivePort = ReceivePort();
  await Isolate.spawn(
      _executeCommand, [receivePort.sendPort, ipAddress, command]);
  final result = await receivePort.first as String;
  receivePort.close();
  return result;
}

@pragma('vm:entry-point')
Future<void> _executeCommand(List<dynamic> args) async {
  final sendPort = args[0] as SendPort;
  final ipAddress = args[1] as String;
  final command = args[2] as String;

  try {
    final result = await Adb.sendSingleCommand(command, ip: ipAddress);
    sendPort.send(result); // Send result back to the main isolate
  } catch (e) {
    sendPort.send('Error: $e'); // Send error message
  }
}
