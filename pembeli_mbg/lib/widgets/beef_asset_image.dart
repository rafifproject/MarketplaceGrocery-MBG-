import 'dart:convert';
import 'package:flutter/material.dart';
import '../utils/product_beef_assets.dart';

Widget buildBeefImage(
  String assetPath, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.contain,
  Color? color,
}) {
  final raw = assetPath.trim();
  Widget fallback() => SizedBox(
        width: width,
        height: height,
        child: const Center(
          child: Icon(Icons.image_outlined, size: 36, color: Color(0xFF94A3B8)),
        ),
      );

  if (raw.startsWith('data:image')) {
    final idx = raw.indexOf('base64,');
    if (idx != -1) {
      try {
        return Image.memory(
          base64Decode(raw.substring(idx + 7)),
          width: width,
          height: height,
          fit: fit == BoxFit.contain ? BoxFit.cover : fit,
          color: color,
          errorBuilder: (_, __, ___) => fallback(),
        );
      } catch (_) {}
    }
    return fallback();
  }

  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    return Image.network(
      raw,
      width: width,
      height: height,
      fit: fit == BoxFit.contain ? BoxFit.cover : fit,
      color: color,
      errorBuilder: (_, __, ___) => fallback(),
    );
  }

  return Image.asset(
    raw,
    width: width,
    height: height,
    fit: fit,
    color: color,
    errorBuilder: (context, error, stackTrace) {
      final b64 = beefAssetBase64[raw];
      if (b64 != null) {
        return Image.memory(
          base64Decode(b64),
          width: width,
          height: height,
          fit: fit,
          color: color,
        );
      }
      return fallback();
    },
  );
}
