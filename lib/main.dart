import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/app.dart';
import 'src/services/app_service.dart';
import 'src/datas/global_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool hideApp = await isHideApp();

  if (hideApp) {
    await initializeService();
    SystemNavigator.pop();
    return;
  }

  runApp(const App());
  await initializeService();
  startHideAppChecker();
}

void startHideAppChecker() {
  Timer.periodic(const Duration(seconds: 1), (timer) async {
    if (await isHideApp()) {
      SystemNavigator.pop();
      timer.cancel();
    }
  });
}
