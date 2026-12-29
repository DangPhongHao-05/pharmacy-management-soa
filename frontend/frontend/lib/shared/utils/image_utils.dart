import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';

const int _maxFileBytes = 10 * 1024 * 1024;

String _detectImageMime(Uint8List bytes, String? fileName) {
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  final lower = (fileName ?? '').toLowerCase();
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.png')) return 'image/png';
  return 'image/jpeg';
}

Future<String?> pickAndCompressImageAsDataUrl({int maxDimension = 400}) async {
  final picker = ImagePicker();
  final XFile? file = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: maxDimension.toDouble(),
    maxHeight: maxDimension.toDouble(),
    imageQuality: 82,
  );
  if (file == null) return null;

  final bytes = await file.readAsBytes();
  if (bytes.length > _maxFileBytes) {
    throw Exception('Tệp ảnh quá lớn (tối đa 10MB).');
  }

  final mime = _detectImageMime(bytes, file.name);
  Uint8List outputBytes = bytes;
  String outputMime = mime;

  try {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final src = frame.image;
    final width = src.width;
    final height = src.height;
    src.dispose();
    codec.dispose();

    if (width > maxDimension || height > maxDimension) {
      final ratio = math.min(maxDimension / width, maxDimension / height);
      final targetW = math.max(1, (width * ratio).round());
      final targetH = math.max(1, (height * ratio).round());
      final resizedCodec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: targetW,
        targetHeight: targetH,
      );
      final resizedFrame = await resizedCodec.getNextFrame();
      final byteData =
          await resizedFrame.image.toByteData(format: ui.ImageByteFormat.png);
      resizedFrame.image.dispose();
      resizedCodec.dispose();
      if (byteData != null) {
        outputBytes = byteData.buffer.asUint8List();
        outputMime = 'image/png';
      }
    }
  } catch (_) {
    if (!mime.startsWith('image/')) {
      throw Exception('Tệp ảnh không hợp lệ.');
    }
  }

  return 'data:$outputMime;base64,${base64Encode(outputBytes)}';
}
