import 'dart:convert';

import 'package:web/web.dart' as web;

Future<bool> saveJsonFile({required String name, required String json}) async {
  final url =
      'data:application/json;charset=utf-8;base64,${base64Encode(utf8.encode(json))}';
  final link = web.HTMLAnchorElement()..href = url;
  link.download = name;
  link.click();
  return true;
}
