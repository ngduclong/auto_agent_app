import 'dart:convert';
import 'dart:isolate';
import 'package:http/http.dart' as http;

post(String url, Map<String, dynamic> body) async {
  final receivePort = ReceivePort();
  await Isolate.spawn(_postIsolateEntry, [receivePort.sendPort, url, body]);
  final result = await receivePort.first as http.Response?;
  receivePort.close();
  return result;
}

@pragma('vm:entry-point')
Future<void> _postIsolateEntry(List<dynamic> args) async {
  final sendPort = args[0] as SendPort;
  final url = args[1] as String;
  final body = args[2] as Map<String, dynamic>;

  try {
    final response = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    sendPort.send(response);
  } catch (e, stack) {
    print('[Isolate] Error during POST: $e');
    print('[Isolate] StackTrace: $stack');

    sendPort.send(null);
  }
}

get(url) async {
  return await http.get(Uri.parse(url));
}
