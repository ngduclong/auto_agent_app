import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:dart_ipify/dart_ipify.dart';
import 'package:flutter/material.dart';
import 'package:xml/xml.dart';

Future<String> getLocalIp() async {
  for (var interface in await NetworkInterface.list()) {
    for (var addr in interface.addresses) {
      if (addr.type == InternetAddressType.IPv4) {
        return addr.address;
      }
    }
  }
  return '';
}

Future<String> getPublicIp() async {
  try {
    return await Ipify.ipv4();
  } catch (e) {}

  return '';
}

String dateToString(DateTime date) {
  return '${date.year}'
      '-${date.month.toString().padLeft(2, '0')}'
      '-${date.day.toString().padLeft(2, '0')} '
      '${date.hour.toString().padLeft(2, '0')}'
      ':${date.minute.toString().padLeft(2, '0')}'
      ':${date.second.toString().padLeft(2, '0')}';
}

Map<String, dynamic> parseXmlToMap(String xmlContent) {
  final document = XmlDocument.parse(xmlContent);
  final Map<String, dynamic> result = {};

  for (final element in document.rootElement.children.whereType<XmlElement>()) {
    final key = element.name.local;
    final value = element.innerText;
    result[key] = value;
  }

  return result;
}

String convertMapToXml(Map<String, dynamic> map,
    {String rootElement = 'root'}) {
  final builder = XmlBuilder();
  builder.element(rootElement, nest: () {
    map.forEach((key, value) {
      builder.element(key, nest: value.toString());
    });
  });

  return builder.buildDocument().toString();
}

String escapeSpecialCharacters(String str) {
  return str
      .replaceAll(r'\', r'\\')
      .replaceAll(r'"', r'\"')
      .replaceAll(r'$', r'\$');
}

TimeOfDay? parseTime(String timeStr) {
  if (timeStr.isEmpty) return null;
  final parts = timeStr.split(":");
  if (parts.length != 2) return null;

  final hour = int.tryParse(parts[0]) ?? 0;
  final minute = int.tryParse(parts[1]) ?? 0;
  return TimeOfDay(hour: hour, minute: minute);
}

TimeOfDay parseTime2(String timeStr) {
  final parts = timeStr.split(":");
  final hour = int.tryParse(parts[0]) ?? 0;
  final minute = int.tryParse(parts[1]) ?? 0;
  return TimeOfDay(hour: hour, minute: minute);
}

bool validateTimeRange(String hhmmHhmm) {
  if (hhmmHhmm.isEmpty) return false;

  final parts = hhmmHhmm.split('-');
  if (parts.length == 2) {
    return (validateTime(parts[0]) && validateTime(parts[1]));
  }

  return false;
}

bool validateTime(String hhmm) {
  final regex = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$');
  return regex.hasMatch(hhmm);
}

bool validateTimeRange2(TimeOfDay start, TimeOfDay end) {
  final startMinutes = start.hour * 60 + start.minute;
  final endMinutes = end.hour * 60 + end.minute;
  return endMinutes >= startMinutes;
}

DateTime parseCurrentDateWithHourMinute(String hhmm) {
  List<String> parts = hhmm.split(":");
  int hour = int.parse(parts[0]);
  int minute = int.parse(parts[1]);

  DateTime now = DateTime.now();

  return DateTime(now.year, now.month, now.day, hour, minute, 0);
}

bool isBetween(DateTime now, DateTime start, DateTime end) {
  return (now.isAfter(start) || now.isAtSameMomentAs(start)) &&
      (now.isBefore(end) || now.isAtSameMomentAs(end));
}
