import 'dart:isolate';
import 'dart:async';
import 'dart:convert';
import 'package:flutter_background_service/flutter_background_service.dart';

import '../datas/global_data.dart';
import '../commons/requests.dart';
import '../commons/ultis.dart';
import '../commons/logs.dart';
import '../commons/update.dart';
import '../applications/fhub_tv.dart';
import '../applications/auto_agent.dart';
// import './noti_service.dart';

String host_url = 'http://172.27.4.63';
String url_live = '$host_url/api/client/live-agent';
String url_check_update = '$host_url/api/client/check-update-agent';

String serial = '';
String localIp = '';
String publicIp = '';
String fhubTvVersion = '';
String fhubAgentVersion = '';
int displayOrientation = -1;
int displayOrientationReponse = -1;
bool isClientEnabled = false;

int requireRestartAppTime = 0;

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
      await checkUpdate();
      timer.cancel();
    }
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

    if (fhubAgentVersion == '' || isReload) {
      fhubAgentVersion = await getAppAutoAgentVersion();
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
        "version: $fhubTvVersion\nagent_version: $fhubAgentVersion\nip_add: $localIp\nip_wan: $publicIp $status";
    var response = await post(url_live, {"serial": serial, "info": info});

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

            processActionRequest(result['action']);
          }

          requireRestartAppTime = 0;
          Logs().addLog('[Success] $info');
        }
      } else {
        Logs().addLog('[$host_url][$serial] $info');
        Logs().addLog('Failed with status ${response.statusCode}');
        Logs().addLog('Body: ${response.body}');
      }
    } else {
      Logs().addLog('[$host_url][$serial] $info');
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
    var response = await post(url_check_update, {});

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

  final FhubTvinstalledVersion = await getFhubTvVersion();
  setFhubTvVersion(appFhubTvInfo['version']);
  await setDownloadPercent(0);

  bool _isAppFhubTvInstalled = await isAppFhubTvInstalled();

  if (isUpdate(fhubTvVersion, appFhubTvInfo['version']) ||
      !_isAppFhubTvInstalled) {
    if (!_isAppFhubTvInstalled) {
      if (await intallAppFhubTv('$host_url${appFhubTvInfo['url']}')) {
        await changeDisplayOrientation(true);
        await restart();
      }
    } else if (FhubTvinstalledVersion != appFhubTvInfo['version']) {
      if (await updateAppFhubTv('$host_url${appFhubTvInfo['url']}')) {
        fhubAgentVersion = await getAppAutoAgentVersion();
        fhubTvVersion = await getAppFhubTvVersion();
        changeDisplayOrientation(true);
      }
    }
  }

  // Fhub Tv Agent
  final appAutoAgentInfo = data['AutoAgent'];

  final AutoAgentinstalledVersion = await getAutoAgentVersion();
  setAutoAgentVersion(appAutoAgentInfo['version']);

  if (isUpdate(fhubAgentVersion, appAutoAgentInfo['version'])) {
    if (AutoAgentinstalledVersion != appAutoAgentInfo['version']) {
      await updateAppAutoAgent('$host_url${appAutoAgentInfo['url']}');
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
        await restartFhubTv();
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
  String _host_url = await getHostUrl();
  if (host_url != _host_url) {
    host_url = _host_url;
    url_live = '$host_url/api/client/live-agent';
    url_check_update = '$host_url/api/client/check-update-agent';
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

  if (host_url == '') {
    Logs().addLog("[Warning] host_url is not found!");
    return false;
  }

  return true;
}

Future<bool> validateCheckUpdateInfo() async {
  if (localIp == '') {
    Logs().addLog('[Warning] Network not found!');
    return false;
  }

  if (host_url == '') {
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

  final FhubTvinstalledVersion = await getFhubTvVersion();
  Logs().addLog("[Info] FhubTvinstalledVersion: $FhubTvinstalledVersion");
  Logs().addLog("[Info] fhubTvVersion: $fhubTvVersion");
  if (isUpdate(FhubTvinstalledVersion, fhubTvVersion)) {
    setFhubTvVersion(FhubTvinstalledVersion);
    fhubTvVersion = FhubTvinstalledVersion;
    Logs().addLog("[Info] fhubTvVersion reset to: $fhubTvVersion");
  }

  final AutoAgentinstalledVersion = await getAutoAgentVersion();
  Logs().addLog("[Info] AutoAgentinstalledVersion: $AutoAgentinstalledVersion");
  Logs().addLog("[Info] fhubAgentVersion: $fhubAgentVersion");
  if (isUpdate(AutoAgentinstalledVersion, fhubAgentVersion)) {
    setAutoAgentVersion(AutoAgentinstalledVersion);
    fhubAgentVersion = AutoAgentinstalledVersion;
    Logs().addLog("[Info] fhubAgentVersion reset to: $fhubAgentVersion");
  }

  await setProcessing(ProcessType.checkUpdate, false);
}

// ----------------------------- THE END -------------------------------------
