import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class SmartProductImage extends StatelessWidget {
  final String value;
  final double width;
  final double height;
  final double radius;

  const SmartProductImage({
    super.key,
    required this.value,
    this.width = 92,
    this.height = 92,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = value.trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: _buildImage(trimmed),
      ),
    );
  }

  Widget _buildImage(String value) {
    if (value.isEmpty) {
      return _placeholder();
    }

    if (value.startsWith('http://') || value.startsWith('https://')) {
      return Image.network(
        value,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    try {
      final Uint8List bytes = base64Decode(value);
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } catch (_) {
      return _placeholder();
    }
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFEFF3FB),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: Color(0xFF98A3B8)),
    );
  }
}
