import 'package:dio/dio.dart';
import 'package:auto_agent/src/datas/global_data.dart';
import 'logs.dart';
import './shell.dart';

Future<bool> downloadFile(String url, String savePath) async {
  try {
    final dio = Dio();
    int downloadPercent = 0;
    await dio.download(url, savePath, onReceiveProgress: (received, total) {
      if (total != -1) {
        int percent = int.parse((received / total * 100).toStringAsFixed(0));
        setDownloadPercent(percent);
        if (downloadPercent != percent && ((percent % 5) == 0)) {
          downloadPercent = percent;
          Logs().addLog(
              'Downloading file: $url => ${downloadPercent.toString()}%');
        }
      }
    },
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
          receiveTimeout: Duration(minutes: 10),
          sendTimeout: Duration(minutes: 10),
        ));

    Logs().addLog('Downloaded apk: $url');
    return true;
  } catch (e) {
    Logs().addLog('Download failed: $e');
  }

  return false;
}

Future<void> unInstallApk(String packageName) async {
  try {
    Logs().addLog('Uninstall: $packageName');
    await runShellCommands(['pm uninstall $packageName'], true);
  } catch (e) {
    Logs().addLog('unInstallApk Error: $e');
  }
}

Future<void> installApk(String apkPath) async {
  try {
    Logs().addLog('Install Apk: $apkPath');
    await runShellCommand('pm install -r $apkPath', true);
    Logs().addLog('Installed Apk: $apkPath');
  } catch (e) {
    Logs().addLog('installApk Error: $e');
  }
}

bool isUpdate(String currentVersion, String newVersion) {
  List<String> currentParts = currentVersion.split('.');
  List<String> newParts = newVersion.split('.');

  if (newParts.length == 2 && currentParts.length == 2) {
    if (int.tryParse(newParts[0]) == null ||
        int.tryParse(newParts[1]) == null) {
      return false;
    }
    if (int.parse(newParts[0]) <= int.parse(currentParts[0]) &&
        int.parse(newParts[1]) <= int.parse(currentParts[1])) {
      return false;
    }
  } else if (newParts.length == 3 && currentParts.length == 3) {
    if (int.tryParse(newParts[0]) == null ||
        int.tryParse(newParts[1]) == null ||
        int.tryParse(newParts[2]) == null) {
      return false;
    }
    if (int.parse(newParts[0]) <= int.parse(currentParts[0]) &&
        int.parse(newParts[1]) <= int.parse(currentParts[1]) &&
        int.parse(newParts[2]) <= int.parse(currentParts[2])) {
      return false;
    }
  } else {
    return false;
  }

  return true;
}
