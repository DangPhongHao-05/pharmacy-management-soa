import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../app/theme/lg_tokens.dart';

class LgMedicineImage extends StatelessWidget {
  final String? imageUrl;
  final double size;

  const LgMedicineImage({
    super.key,
    this.imageUrl,
    this.size = 40,
  });

  Uint8List? _tryDecodeDataUrl(String url) {
    final commaIdx = url.indexOf(';base64,');
    if (commaIdx == -1) return null;
    try {
      final raw = url.substring(commaIdx + 8);
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final url = imageUrl?.trim() ?? '';

    Widget fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: lg.canvasSubtle,
        borderRadius: LgRadius.controlAll,
        border: Border.all(color: lg.hairline),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.medication_outlined,
        size: size * 0.5,
        color: lg.ink3,
      ),
    );

    if (url.isEmpty) return fallback;

    Widget content;
    if (url.startsWith('data:image/')) {
      final bytes = _tryDecodeDataUrl(url);
      if (bytes == null) return fallback;
      content = Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      content = Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: lg.surface,
        borderRadius: LgRadius.controlAll,
        border: Border.all(color: lg.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}
