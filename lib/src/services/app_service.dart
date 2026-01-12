import 'dart:isolate';
import 'dart:async';
import 'dart:convert';
import 'package:flutter_background_service/flutter_background_service.dart';
// import 'package:intl/intl.dart';

import '../datas/global_data.dart';
import '../commons/requests.dart';
import '../commons/ultis.dart';
import '../commons/logs.dart';
import '../commons/update.dart';
import '../applications/fhub_tv.dart';
import '../applications/auto_agent.dart';
// import './noti_service.dart';

String hostUrl = 'http://172.27.4.63';
String urlAlive = '$hostUrl/api/client/agent/alive';
String urlCheckUpdate = '$hostUrl/api/client/agent/check-update';

String serial = '';
String localIp = '';
String publicIp = '';
String fhubTvVersion = '';
String autoAgentVersion = '';
int displayOrientation = -1;
int displayOrientationReponse = -1;
bool isClientEnabled = false;
DateTime startUpTime = DateTime.now();
String uptime = '';
String videoFiles = '';
bool isAutoCheckUpdated = false;

int requireRestartAppTime = 0;
String aliveTimeRange = '';

Future<void> startBackgroundService() async {
  final service = FlutterBackgroundService();

  if (!await service.isRunning()) {
    service.startService();
  }
}

Future<void> stopBackgroundService() async {
  final service = FlutterBackgroundService();

  if (await service.isRunning()) {
    service.invoke("stop");
  }
}

Future<void> restartBackgroundService() async {
  Logs().addLog('Service restarting...');

  final service = FlutterBackgroundService();
  // Stop the service
  await stopBackgroundService();

  // Delay to allow cleanup
  await Future.delayed(Duration(seconds: 2));

  // Restart the service
  await startBackgroundService();
}

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  if (await service.isRunning()) {
    if (await isRestartService()) {
      await restartBackgroundService();
    } else {
      Logs().addLog('Service is already running');
    }

    return;
  } else {
    Logs().addLog('Service is not running, starting now...');
  }

  await service.configure(
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
    androidConfiguration: AndroidConfiguration(
      autoStart: true,
      onStart: onStart,
      isForegroundMode: true,
      autoStartOnBoot: true,
    ),
  );

  await startBackgroundService();
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}
// ----------------------------- Live service ----------------------------------

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  service.on("stop").listen((event) {
    service.stopSelf();
  });

  service.on("start").listen((event) {
    return;
  });

  await runStartupCommands();

  isClientEnabled = await isClientEnabledGlobal();
  await clearProcessingCache();
  await getDeviceInfo(true);
  await validateGlobalDatetime();

  // Live Processing
  startLiveProcessing();

  // Update Processing
  // startCheckUpdateProcessing();

  // Update when start service
  Timer.periodic(const Duration(seconds: 60), (timer) async {
    if (localIp != '') {
      if (!isAutoCheckUpdated) {
        await checkUpdate();
        isAutoCheckUpdated = true;
      }

      await getVideoFilesInfo();
    }
  });

  // Check time for shutdown
  Timer.periodic(const Duration(minutes: 5), (timer) async {
    await checkTimeForShutdown();
    timer.cancel();
  });
}

// ----------------------------- Timer Processing ----------------------------------

void startLiveProcessing() {
  Future.microtask(() {
    Timer.periodic(const Duration(seconds: 3), (timer) {
      live();
    });
  });
}

void startCheckUpdateProcessing() {
  Future.microtask(() {
    Timer.periodic(const Duration(minutes: 60), (timer) {
      checkUpdate();
    });
  });
}

// ----------------------------- GET INFO ----------------------------------

Future<void> getDeviceInfo(bool isReload) async {
  if (!await isPassProcessing(ProcessType.deviceInfo)) return;

  try {
    await getUrlInfo();
    serial = await getSerial();
    localIp = await getLocalIp();
    aliveTimeRange = await getAliveTimeRange();
    await calcUpTime();

    if (videoFiles == '' || isReload) {
      await getVideoFilesInfo();
    }

    if (publicIp == '' || isReload) {
      publicIp = await getPublicIp();
    }
  } catch (e) {
    Logs().addLog('Error getting device info: $e');
  }

  await setProcessing(ProcessType.deviceInfo, false);
}

Future<void> getFhubTVInfo(bool isReload) async {
  if (!await isPassProcessing(ProcessType.FhubTvInfo)) return;

  try {
    if (displayOrientation == -1 || isReload) {
      displayOrientation = await getDisplayOrientation();
    }

    if (fhubTvVersion == '' || isReload) {
      fhubTvVersion = await getAppFhubTvVersion();
    }

    if (autoAgentVersion == '' || isReload) {
      autoAgentVersion = await getAppAutoAgentVersion();
    }
  } catch (e) {
    Logs().addLog('Error getting FhubTv info: $e');
  }

  await setProcessing(ProcessType.FhubTvInfo, false);
}

// --------------------------- REQUEST API ----------------------------------

Future<void> live() async {
  if (!await isPassProcessing(ProcessType.live)) return;

  try {
    await getDeviceInfo(false);

    if (!await validateLiveInfo()) {
      await setProcessing(ProcessType.live, false);
      return;
    }

    await getFhubTVInfo(false);

    String status = await getStatus();
    if (status != '') status = '\n=>$status';

    String info =
        "version: $fhubTvVersion\nagent_version: $autoAgentVersion\nip_add: $localIp\nip_wan: $publicIp $status";
    var response = await post(urlAlive, {
      "serial": serial,
      "uptime": uptime,
      "videoFiles": videoFiles,
      "info": info
    });

    if (response != null) {
      if (response.statusCode == 200) {
        var responseBody = jsonDecode(response.body);

        if (responseBody['success']) {
          if (responseBody['result'] != null) {
            var result = responseBody['result'];

            displayOrientationReponse =
                (result['isHorizontal'] ?? false) ? 1 : 2;
            if (displayOrientation >= 0 &&
                displayOrientation != displayOrientationReponse) {
              changeDisplayOrientation();
            }

            if (result['enabled'] != isClientEnabled) {
              isClientEnabled = result['enabled'];
              setIsClientEnabledGlobal(isClientEnabled);
              Logs().addLog("setIsClientEnabled: $isClientEnabled");
            }

            if (result['aliveTimeRange'] != null &&
                validateTimeRange(result['aliveTimeRange'])) {
              if (result['aliveTimeRange'] != aliveTimeRange) {
                aliveTimeRange = result['aliveTimeRange'];
                setAliveTimeRange(aliveTimeRange);
                Logs().addLog("setAliveTimeRange: $aliveTimeRange");
              }
              await checkTimeForShutdown();
            } else if (aliveTimeRange != '-') {
              aliveTimeRange = '-';
              setAliveTimeRange('-');
              Logs().addLog("remove aliveTimeRange.");
            }

            processActionRequest(result['action']);
          }

          requireRestartAppTime = 0;
          Logs().addLog('[Success][$hostUrl][$serial][$uptime] $info');
        }
      } else {
        Logs().addLog('[Error][$hostUrl][$serial][$uptime] $info');
        Logs().addLog('Failed with status ${response.statusCode}');
        Logs().addLog('Body: ${response.body}');
      }
    } else {
      Logs().addLog('[Error][$hostUrl][$serial][$uptime] $info');
      Logs().addLog('--> response is null');

      if (requireRestartAppTime > 5) {
        validateGlobalDatetime();
        requireRestartAppTime = 0;
      }

      requireRestartAppTime++;
    }
  } catch (err) {
    Logs().addLog('--> live error: $err');
  }

  await setProcessing(ProcessType.live, false);
}

Future<void> checkUpdate() async {
  // wait for first live
  if (fhubTvVersion == '' && await isProcessing(ProcessType.live)) {
    return;
  }

  if (!await isPassProcessing(ProcessType.checkUpdate)) return;
  Logs().addLog('[Info] Check update');

  await getDeviceInfo(true);

  if (!await validateCheckUpdateInfo()) {
    await setProcessing(ProcessType.checkUpdate, false);
    return;
  }

  await getFhubTVInfo(true);
  try {
    var response = await post(urlCheckUpdate, {});

    if (response?.statusCode == 200) {
      var responseBody = jsonDecode(response.body);

      if (responseBody['success']) {
        await updateApp(responseBody['result']);
      }
    } else {
      Logs()
          .addLog('--> API request failed with status: ${response.statusCode}');
    }
  } catch (err) {
    Logs().addLog('--> checkUpdate error: $err');
  }

  await setProcessing(ProcessType.checkUpdate, false);
}

// ------------------------- CHECK AND ACTION --------------------------------

Future<void> updateApp(var data) async {
  if (data == null) return;

  // Fhub Tv
  final appFhubTvInfo = data['FhubTv'];

  final FhubTvVersionCached = await getFhubTvVersion();

  // cache lại version vừa update, nếu tự động update lại sẽ bị chặn
  setFhubTvVersion(appFhubTvInfo['version']);

  await setDownloadPercent(0);

  // kiểm tra xem App TV Box đã được cài chưa?
  bool _isAppFhubTvInstalled = await isAppFhubTvInstalled();

  if (isUpdate(fhubTvVersion, appFhubTvInfo['version']) ||
      !_isAppFhubTvInstalled) {
    if (!_isAppFhubTvInstalled) {
      if (await intallAppFhubTv('$hostUrl${appFhubTvInfo['url']}')) {
        await changeDisplayOrientation(true);
        await restart();
      }
    } else if (FhubTvVersionCached != appFhubTvInfo['version']) {
      // Nếu đã update rồi thì không update lại
      if (await updateAppFhubTv('$hostUrl${appFhubTvInfo['url']}')) {
        autoAgentVersion = await getAppAutoAgentVersion();
        fhubTvVersion = await getAppFhubTvVersion();
        changeDisplayOrientation(true);
      }
    }
  }

  // Fhub Tv Agent
  final appAutoAgentInfo = data['AutoAgent'];

  // cache lại version vừa update, nếu tự động update lại sẽ bị chặn
  final AutoAgentVersionCached = await getAutoAgentVersion();

  setAutoAgentVersion(appAutoAgentInfo['version']);

  if (isUpdate(autoAgentVersion, appAutoAgentInfo['version'])) {
    // Nếu đã update rồi thì không update lại
    if (AutoAgentVersionCached != appAutoAgentInfo['version']) {
      await updateAppAutoAgent('$hostUrl${appAutoAgentInfo['url']}');
    }
  }
}

Future<void> changeDisplayOrientation([bool reload = false]) async {
  if (displayOrientation <= 0 && displayOrientationReponse <= 0) return;
  if (displayOrientation == displayOrientationReponse && reload == false) {
    return;
  }

  if (displayOrientationReponse > 0) {
    displayOrientation = displayOrientationReponse;
  }

  if (displayOrientation < 0) return;
  bool isHorizontal = (displayOrientation == 1);
  // ------------------------------------------------------
  if (!await isPassProcessing(ProcessType.changeDisplay)) return;

  if (isHorizontal) {
    Logs().addLog('set displayOrientation: Horizontal');
    displayOrientation = 1;
    await setDisplayOrientation(true);
  } else {
    Logs().addLog('set displayOrientation: Vertical');
    displayOrientation = 2;
    await setDisplayOrientation(false);
  }

  await setProcessing(ProcessType.changeDisplay, false);
}

void processActionRequest(String action) {
  if (action == '') return;

  Future.microtask(() async {
    switch (action) {
      case 'check_update':
        await resetUpdateVersionCache();
        await checkUpdate();
        break;
      case 'restart':
        await restart();
        break;
      case 'restartFhubTv':
        await restartFhubTv();
        break;
      case 'restartAutoAgent':
        await restartAutoAgent();
        break;
    }
  });
}

Future<void> getUrlInfo() async {
  String _hostUrl = await getHostUrl();
  if (hostUrl != _hostUrl) {
    hostUrl = _hostUrl;
    urlAlive = '$hostUrl/api/client/agent/alive';
    urlCheckUpdate = '$hostUrl/api/client/agent/check-update';
  }
}

Future<bool> validateLiveInfo() async {
  if (localIp == '') {
    Logs().addLog('[Warning] Network not found!');
    return false;
  }

  if (serial == '') {
    Logs().addLog("[Warning] Serial is not found!");
    return false;
  }

  if (hostUrl == '') {
    Logs().addLog("[Warning] hostUrl is not found!");
    return false;
  }

  return true;
}

Future<bool> validateCheckUpdateInfo() async {
  if (localIp == '') {
    Logs().addLog('[Warning] Network not found!');
    return false;
  }

  if (hostUrl == '') {
    Logs().addLog("[Warning] Host url is not found!");
    return false;
  }

  return true;
}

Future<void> validateGlobalDatetime() async {
  if (await syncDatetime()) {
    // await restartFhubTv();
    // await restartAutoAgent();
  }
}

Future<void> resetUpdateVersionCache() async {
  if (!await isPassProcessing(ProcessType.checkUpdate)) return;

  Logs().addLog("[Info] ---------resetUpdateVersionCache---------- ");

  final FhubTvVersionCached = await getFhubTvVersion();
  Logs().addLog("[Info] FhubTvVersion cached: $FhubTvVersionCached");
  Logs().addLog("[Info] FhubTvVersion: $fhubTvVersion");

  // Nếu version cache khác với version đã install thì set lại cache cho đúng
  if (fhubTvVersion != FhubTvVersionCached) {
    setFhubTvVersion(fhubTvVersion);
    Logs().addLog("[Info] FhubTvVersion cached reset to: $fhubTvVersion");
  }

  final AutoAgentVersionCached = await getAutoAgentVersion();
  Logs().addLog("[Info] AutoAgentVersion cached: $AutoAgentVersionCached");
  Logs().addLog("[Info] AutoAgentVersion: $autoAgentVersion");

  // Nếu version cache khác với version đã install thì set lại cache cho đúng
  if (autoAgentVersion != AutoAgentVersionCached) {
    setAutoAgentVersion(autoAgentVersion);
    Logs().addLog("[Info] AutoAgentVersion cached reset to: $autoAgentVersion");
  }

  await setProcessing(ProcessType.checkUpdate, false);
}

Future<void> checkTimeForShutdown() async {
  if (!validateTimeRange(aliveTimeRange)) return;

  try {
    final parts = aliveTimeRange.split('-');
    DateTime startDatetime = parseCurrentDateWithHourMinute(parts[0]);
    DateTime endDatetime = parseCurrentDateWithHourMinute(parts[1]);
    DateTime now = DateTime.now();

    // final formatter = DateFormat('yyyy-MM-dd HH:mm:ss');
    // Logs().addLog("[Info] startDatetime: ${formatter.format(startDatetime)}");
    // Logs().addLog("[Info] endDatetime: ${formatter.format(endDatetime)}");
    // Logs().addLog("[Info] now: ${formatter.format(now)}");

    if (!isBetween(now, startDatetime, endDatetime)) {
      Logs().addLog("[Info] The device is turning off now.");
      await shutdown();
    }
  } catch (err) {
    Logs().addLog("[Error] checkTimeForShutdown error: $err.");
  }
}

Future<void> calcUpTime() async {
  try {
    if (uptime.isEmpty) {
      String _uptime = await getUpTimeDevice();
      if (_uptime.isNotEmpty) {
        startUpTime =
            DateTime.now().subtract(Duration(minutes: int.parse(_uptime)));
        Logs().addLog("[Info] set startUpTime: $startUpTime");
      }
    }

    // Fix startUp time
    if (uptime.isNotEmpty) await fixStartUpTime();

    DateTime now = DateTime.now();

    Logs().addLog("[Info] uptime: $uptime");
    Logs().addLog("[Info] now: $now");
    Logs().addLog("[Info] startUpTime: $startUpTime");
    Duration diff = now.difference(startUpTime);

    String uptimeNew = diff.inMinutes <= 0 ? '1' : diff.inMinutes.toString();

    if (uptime != uptimeNew) {
      uptime = uptimeNew;
      Logs().addLog("[Info] set uptime: $uptimeNew");
    }
  } catch (e) {}
}

Future<void> fixStartUpTime() async {
  if (startUpTime.year < 2025 && DateTime.now().year >= 2025) {
    String _uptime = await getUpTimeDevice();
    if (_uptime.isNotEmpty) {
      startUpTime =
          DateTime.now().subtract(Duration(minutes: int.parse(_uptime)));
      Logs().addLog("[Info] set startUpTime: $startUpTime");
    }
  }
}

Future<void> getVideoFilesInfo() async {
  if (fhubTvVersion != '') {
    videoFiles = await getVideoFiles();
  }
}

// ----------------------------- THE END -------------------------------------
