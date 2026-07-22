import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class ImageHelper {
  /// Converts a File to a Base64 data URL string for cloud persistence
  static Future<String> fileToBase64(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final base64Str = base64Encode(bytes);
      return 'data:image/jpeg;base64,$base64Str';
    } catch (e) {
      print("Error converting image to base64: $e");
      return file.path;
    }
  }

  /// Renders image dynamically based on format:
  /// 1. Base64 data URL ('data:image...')
  /// 2. HTTP/HTTPS URL ('http...')
  /// 3. Local File Path ('/data/user/0...')
  static Widget buildImageWidget(
    String imageUrl, {
    BoxFit fit = BoxFit.cover,
    required Widget Function() placeholderBuilder,
  }) {
    if (imageUrl.isEmpty) {
      return placeholderBuilder();
    }

    // 1. Base64 String
    if (imageUrl.startsWith('data:image')) {
      try {
        final commaIndex = imageUrl.indexOf(',');
        final base64Data = commaIndex != -1 ? imageUrl.substring(commaIndex + 1) : imageUrl;
        final Uint8List bytes = base64Decode(base64Data);
        return Image.memory(
          bytes,
          fit: fit,
          errorBuilder: (_, __, ___) => placeholderBuilder(),
        );
      } catch (e) {
        print("Error decoding base64 image: $e");
        return placeholderBuilder();
      }
    }

    // 2. HTTP / Network URL
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return Image.network(
        imageUrl,
        fit: fit,
        errorBuilder: (_, __, ___) => placeholderBuilder(),
      );
    }

    // 3. Local File Path
    try {
      final file = File(imageUrl);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: fit,
          errorBuilder: (_, __, ___) => placeholderBuilder(),
        );
      } else {
        // File was deleted (e.g. after app uninstallation)
        return placeholderBuilder();
      }
    } catch (e) {
      return placeholderBuilder();
    }
  }
}
