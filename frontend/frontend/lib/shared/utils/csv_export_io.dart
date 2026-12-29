import 'dart:io';

import 'package:flutter/services.dart';

Future<String> saveCsvFile(String filename, String content) async {
  await Clipboard.setData(ClipboardData(text: content));
  try {
    final file = File('${Directory.systemTemp.path}${Platform.pathSeparator}$filename');
    await file.writeAsString(content);
    return 'Đã sao chép CSV vào clipboard và lưu tại ${file.path}';
  } catch (_) {
    return 'Đã sao chép dữ liệu CSV ($filename) vào clipboard';
  }
}
