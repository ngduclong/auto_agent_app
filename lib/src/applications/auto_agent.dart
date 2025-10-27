import 'package:auto_agent/src/datas/global_data.dart';
import 'package:path_provider/path_provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../commons/shell.dart';
import '../commons/update.dart';

final appName = 'com.fahasa.auto_agent';
final appPath = '/data/data/$appName';
final sharePath = '$appPath/shared_prefs';
final shareFile = '$sharePath/FlutterSharedPreferences.xml';

final storesPath = '$appPath/stores';
final HorizontalFile = '$storesPath/Horizontal.xml';
final VerticalFile = '$storesPath/Vertical.xml';

Future<String> getAppAutoAgentVersion() async {
  final packageInfo = await PackageInfo.fromPlatform();
  return packageInfo.version;
}

Future<bool> updateAppAutoAgent(String url) async {
  setProcessing(ProcessType.AutoAgentUpdating, true);

  try {
    String fileName = url.split('/').last.trim();

    final directory = await getDownloadsDirectory();
    if (directory == null) throw Exception('Could not find storage directory');

    final savePath = '${directory.path}/$fileName';

    if (await downloadFile(url, savePath)) {
      await setStartupCommands(['rm $savePath', 'reboot']);
      await installApk(savePath);

      setProcessing(ProcessType.AutoAgentUpdating, false);
      return true;
    }
  } catch (e) {
    print("Error updateAppAutoAgent: $e");
  }

  setProcessing(ProcessType.AutoAgentUpdating, false);
  return false;
}

Future<void> validateShareFolder() async {
  String rs = await runShellCommand('ls $appPath', true);

  if (!rs.contains('shared_prefs')) {
    await runShellCommand('mkdir "$sharePath"', true);
  }
}

Future<void> runStartupCommands() async {
  List<String> startupCommands = await getStartupCommands();
  if (startupCommands.isNotEmpty) {
    await setStartupCommands([]);
    await runShellCommands(startupCommands, false);
  }
}

Future<void> restartAutoAgent() async {
  await setRestartService();
  await runShellCommand('am start -n $appName/$appName.MainActivity', true);
}

Future<int> getCurrentYear() async {
  try {
    var result = await runShellCommand('date +%Y', true);
    return int.parse(result);
  } catch (e) {
    print("Error: $e");
  }
  return 0;
}

Future<String> getTimeZone() async {
  try {
    return await runShellCommand('getprop persist.sys.timezone', true);
  } catch (e) {
    print("Error: $e");
  }
  return '';
}

Future<bool> syncDatetime() async {
  int year = await getCurrentYear();
  String timezone = await getTimeZone();
  if (year < 2025 || timezone != 'Asia/Ho_Chi_Minh') {
    await runShellCommands([
      'setprop persist.sys.timezone Asia/Ho_Chi_Minh',
      'settings put global auto_time 0',
      'settings put global auto_time 1',
      'busybox rdate -s 128.138.140.44'
    ], true);
    return ((await getCurrentYear() >= 2025) &&
        (await getTimeZone() == 'Asia/Ho_Chi_Minh'));
  }
  return false;
}

Future<String> getUpTimeDevice() async {
  try {
    String uptime = await runShellCommand("cat /proc/uptime", true);

    final parts = uptime.trim().split(' ');
    if (parts.isEmpty) return '';

    final seconds = double.tryParse(parts[0]) ?? 0;
    final minutes = (seconds / 60).floor();

    return minutes.toString();
  } catch (e) {
    print("Error: $e");
  }
  return '';
}
