import 'dart:async';
import './share_reference.dart';

// Serial
Future<String> getSerial() async {
  var prefs = await getSharedPreference();
  return (prefs.getString("serial") ?? '');
}

Future<void> setSerial(String data) async {
  var prefs = await getSharedPreference();
  prefs.setString("serial", data);
}

// Host url
Future<String> getHostUrl() async {
  var prefs = await getSharedPreference();
  return (prefs.getString("HostUrl") ?? '');
}

Future<void> setHostUrl(String data) async {
  var prefs = await getSharedPreference();
  prefs.setString("HostUrl", data);
}

// Time
Future<String> getAliveTimeRange() async {
  var prefs = await getSharedPreference();
  return (prefs.getString("aliveTimeRange") ?? '');
}

Future<void> setAliveTimeRange(String data) async {
  var prefs = await getSharedPreference();
  prefs.setString("aliveTimeRange", data);
}

// is restart service
Future<bool> isRestartService() async {
  var prefs = await getSharedPreference();
  bool isClientEnabled = (prefs.getBool("isRestartService") ?? false);

  if (isClientEnabled) prefs.setBool("isRestartService", false);

  return isClientEnabled;
}

Future<void> setRestartService() async {
  var prefs = await getSharedPreference();
  prefs.setBool("isRestartService", true);
}

// Download Percent
Future<String> getDownloadPercent() async {
  var prefs = await getSharedPreference();
  int percent = (prefs.getInt("DownloadPercent") ?? 0);
  return (percent > 0) ? '${percent}%' : '';
}

Future<void> setDownloadPercent(int data) async {
  var prefs = await getSharedPreference();
  prefs.setInt("DownloadPercent", data);
}

// getStartupCommands
Future<List<String>> getStartupCommands() async {
  var prefs = await getSharedPreference();
  return (prefs.getStringList("StartupCommands") ?? []);
}

Future<void> setStartupCommands(List<String> data) async {
  var prefs = await getSharedPreference();
  prefs.setStringList("StartupCommands", data);
}

// isHideApp
Future<bool> isHideApp() async {
  var prefs = await getSharedPreference();
  String serial = (prefs.getString("serial") ?? '');
  bool isClientEnabled = (prefs.getBool("isClientEnabled") ?? false);
  return (serial != '' && isClientEnabled == true);
}

Future<bool> isClientEnabledGlobal() async {
  var prefs = await getSharedPreference();
  return (prefs.getBool("isClientEnabled") ?? false);
}

Future<void> setIsClientEnabledGlobal(bool data) async {
  var prefs = await getSharedPreference();
  prefs.setBool("isClientEnabled", data);
}

// Install FhubTv version
Future<String> getFhubTvVersion() async {
  var prefs = await getSharedPreference();
  return (prefs.getString("FhubTvVersion") ?? '');
}

Future<void> setFhubTvVersion(String data) async {
  var prefs = await getSharedPreference();
  prefs.setString("FhubTvVersion", data);
}

// Install FhubTv Agent version
Future<String> getAutoAgentVersion() async {
  var prefs = await getSharedPreference();
  return (prefs.getString("AutoAgentVersion") ?? '');
}

Future<void> setAutoAgentVersion(String data) async {
  var prefs = await getSharedPreference();
  prefs.setString("AutoAgentVersion", data);
}

// get Status App
Future<String> getStatus() async {
  var prefs = await getSharedPreference();

  if (prefs.getBool('keyProcessing:$ProcessType.FhubTvInstalling') == true) {
    String downloadPercent = await getDownloadPercent();
    return 'FhubTv installing $downloadPercent';
  }
  if (prefs.getBool('keyProcessing:$ProcessType.FhubTvUpdating') == true) {
    String downloadPercent = await getDownloadPercent();
    return 'FhubTv updating $downloadPercent';
  }
  if (prefs.getBool('keyProcessing:$ProcessType.AutoAgentUpdating') == true) {
    return 'Agent updating';
  }
  if (prefs.getBool('keyProcessing:$ProcessType.checkUpdate') == true) {
    return 'checking update';
  }

  return '';
}

// Log
Future<String> getGlobalLogs() async {
  var prefs = await getSharedPreference();
  return (prefs.getString("logs") ?? '');
}

Future<void> setGlobalLogs(String data) async {
  var prefs = await getSharedPreference();
  prefs.setString("logs", data);
}

// isProcessing
Future<bool> isPassProcessing(dynamic key) async {
  if (await isProcessing(key)) return false;

  await setProcessing(key, true);
  return true;
}

Future<bool> isProcessing(dynamic key) async {
  var prefs = await getSharedPreference();
  return prefs.getBool('keyProcessing:$key') ?? false;
}

Future<void> setProcessing(dynamic key, bool isProcessing) async {
  var prefs = await getSharedPreference();
  prefs.setBool('keyProcessing:$key', isProcessing);
}

Future<void> clearProcessingCache() async {
  var prefs = await getSharedPreference();
  Set<String> keys = prefs.getKeys();
  for (String key in keys) {
    if (key.startsWith('keyProcessing:')) {
      prefs.remove(key);
    }
    if (key == 'DownloadPercent') {
      prefs.remove(key);
    }
  }
}

enum ProcessType {
  live,
  checkUpdate,
  deviceInfo,
  FhubTvInfo,
  changeDisplay,
  FhubTvInstalling,
  FhubTvUpdating,
  AutoAgentUpdating,
}
