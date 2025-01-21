import 'dart:collection';
import 'dart:convert';
import '../datas/global_data.dart';
import 'ultis.dart';

class Logs {
  Queue<String> _logs = Queue<String>();
  final int maxLogs = 100;
  final String CLEANING = '--> CLEANED LOG';

  static final Logs _instance = Logs._internal();

  factory Logs() => _instance;

  Logs._internal();

  void addLog(String log) async {
    await loadLog();

    final timestamp = dateToString(DateTime.now());
    _logs.add("[$timestamp] $log");

    print("[$timestamp] $log");

    await saveLogs(_logs);
  }

  Future<List<String>> getLogs() async {
    try {
      String logsJson = await getGlobalLogs();

      if (logsJson == null) {
        return [];
      }

      List<String> logsList = List<String>.from(jsonDecode(logsJson));

      return logsList.toList();
    } catch (e) {
      print('Error loading logs: $e');
    }

    return [];
  }

  Future<void> loadLog() async {
    List<String> logs = await getLogs();

    if (logs.isNotEmpty) {
      if (logs.length == 1 && logs[0] == CLEANING) {
        _logs.clear();
      }
      _logs = Queue<String>.from(logs);
    }

    if (_logs.length >= maxLogs) {
      _logs..removeFirst();
    }
  }

  Future<void> clearLogs() async {
    _logs.clear();
    _logs.add(CLEANING);
    await saveLogs(_logs);
  }

  Future<void> saveLogs(Queue<String> logs) async {
    try {
      List<String> logsList = logs.toList();
      String logsJson = jsonEncode(logsList);
      await setGlobalLogs(logsJson);
    } catch (e) {}
  }
}
