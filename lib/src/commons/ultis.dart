import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:dart_ipify/dart_ipify.dart';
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
