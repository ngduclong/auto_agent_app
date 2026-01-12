import 'dart:isolate';

import 'package:path_provider/path_provider.dart';
import 'package:auto_agent/src/datas/global_data.dart';
import '../commons/shell.dart';
import '../commons/logs.dart';
import '../commons/update.dart';
import '../commons/ultis.dart';

import '../datas/fhub_tv_data.dart';

final appName = 'com.example.exoplayer';
final appPath = '/data/data/$appName';
final sharePath = '$appPath/shared_prefs';
final shareFile = '$sharePath/Settings.xml';

final storesPath = '$appPath/stores';
final HorizontalFile = '$storesPath/Horizontal.xml';
final VerticalFile = '$storesPath/Vertical.xml';

Future<bool> isAppFhubTvInstalled() async {
  try {
    var result =
        await runShellCommand('ls -d /data/data/com.example.exop*', true);
    return result.contains(appName);
  } catch (e) {
    print("Error: $e");
  }
  return false;
}

Future<String> getAppFhubTvVersion() async {
  try {
    var result = await runShellCommand(
        'dumpsys package $appName | grep versionName', true);

    if (result.contains("versionName=")) {
      return result.split("versionName=").last.trim();
    }
  } catch (e) {
    print("Error: $e");
  }
  return '';
}

Future<int> getDisplayOrientation() async {
  try {
    String settings = await runShellCommand('cat $shareFile', true);
    if (settings != '') {
      if (settings
          .split('boolean name="isHorizontal" value=')
          .last
          .trim()
          .startsWith('"true"')) return 1;

      if (settings
          .split('boolean name="isVertical" value=')
          .last
          .trim()
          .startsWith('"true"')) return 2;
    }
  } catch (e) {
    print("Error: $e");
  }

  return 0;
}

Future<void> setDisplayOrientation(bool isHorizontal) async {
  Logs().addLog('setDisplayOrientation isHorizontal: $isHorizontal');

  await Isolate.spawn((_) async {
    await validateShareFolder();
    if (isHorizontal) {
      // await runShellCommand('cp -f $HorizontalFile $shareFile', false);
      await runShellCommand(
          'echo "${escapeSpecialCharacters(Horizontal_Setting)}" > $shareFile',
          false);
    } else {
      // await runShellCommand('cp -f $VerticalFile $shareFile', false);
      await runShellCommand(
          'echo "${escapeSpecialCharacters(Vertical_Setting)}" > $shareFile',
          false);
    }
    await restartFhubTv();
  }, null);
}

Future<bool> intallAppFhubTv(String url) async {
  setProcessing(ProcessType.FhubTvInstalling, true);

  try {
    String fileName = url.split('/').last.trim();

    final directory = await getDownloadsDirectory();
    if (directory == null) throw Exception('Could not find storage directory');

    final savePath = '${directory.path}/$fileName';

    if (await downloadFile(url, savePath)) {
      await installApk(savePath);

      setProcessing(ProcessType.FhubTvInstalling, false);
      return true;
    }
  } catch (e) {
    print("Error intallAppFhubTv: $e");
  }

  setProcessing(ProcessType.FhubTvInstalling, false);
  return false;
}

Future<bool> updateAppFhubTv(String url) async {
  setProcessing(ProcessType.FhubTvUpdating, true);

  try {
    String fileName = url.split('/').last.trim();

    final directory = await getDownloadsDirectory();
    if (directory == null) throw Exception('Could not find storage directory');

    final savePath = '${directory.path}/$fileName';

    if (await downloadFile(url, savePath)) {
      await unInstallApk(appName);
      await installApk(savePath);

      setProcessing(ProcessType.FhubTvUpdating, false);
      return true;
    }
  } catch (e) {
    print("Error updateFhubTv: $e");
  }

  setProcessing(ProcessType.FhubTvUpdating, false);
  return false;
}

Future<void> validateShareFolder() async {
  String rs = await runShellCommand('ls $appPath', false);

  if (!rs.contains('shared_prefs')) {
    await runShellCommand('mkdir "$sharePath"', false);
  }

  // if (!rs.contains('stores')) {
  //   await runShellCommand('mkdir "$storesPath"', false);
  //   await runShellCommand(
  //       'echo "${escapeSpecialCharacters(Horizontal_Setting)}" > $HorizontalFile',
  //       false);
  //   await runShellCommand(
  //       'echo "${escapeSpecialCharacters(Vertical_Setting)}" > $VerticalFile',
  //       false);
  // }
}

Future<void> restart() async {
  await runShellCommand('reboot', false);
}

Future<void> shutdown() async {
  await runShellCommand('reboot -p', false);
}

Future<void> restartFhubTv() async {
  await runShellCommand('am force-stop $appName', true);
  await runShellCommand('am start -n $appName/$appName.MainActivity', true);
}

Future<String> getVideoFiles() async {
  try {
    String videoFiles = await runShellCommand(
        "ls -1 /sdcard/Android/data/com.example.exoplayer/files/Download/",
        true);

    if (videoFiles.isEmpty) return '';

    return videoFiles;
  } catch (e) {
    print("Error: $e");
  }
  return '';
}
