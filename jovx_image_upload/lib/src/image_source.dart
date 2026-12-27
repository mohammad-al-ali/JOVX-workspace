import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// A picked picture as the apps' native pickers answer it: a file path, or a
/// `data:` address holding the bytes. Reading is synchronous and cheap (a file
/// size, or decoding a picture the picker already bounded).
class ImageSource {
  ImageSource(this.value)
    : _bytes = value.startsWith('data:') ? _decode(value) : null;

  final String value;
  final List<int>? _bytes;

  bool get isData => value.startsWith('data:');

  static List<int> _decode(String value) {
    try {
      return base64Decode(value.substring(value.indexOf(',') + 1));
    } on FormatException {
      return const [];
    }
  }

  /// Size in bytes; null when the file cannot be read.
  int? get length {
    final bytes = _bytes;
    if (bytes != null) return bytes.length;
    try {
      return File(value).lengthSync();
    } on FileSystemException {
      return null;
    }
  }

  ImageProvider get provider {
    final bytes = _bytes;
    if (bytes != null) return MemoryImage(Uint8List.fromList(bytes));
    return FileImage(File(value));
  }
}
