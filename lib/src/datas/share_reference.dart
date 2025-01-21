import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> getSharedPreference() async {
  final SharedPreferences instance = await SharedPreferences.getInstance();
  await instance.reload();
  return instance;
}
