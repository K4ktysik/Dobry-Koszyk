/// Receipt OCR. Android/iOS: Google ML Kit on the device (Latin script, model bundled in the app — works offline,
/// images never leave the phone). Telegram Mini App: [remoteOcr] sends the photo to our server (Tesseract).
/// Elsewhere the user can paste the text instead.
library;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'ocr_stub.dart' if (dart.library.io) 'ocr_mlkit.dart' as impl;

enum ReceiptImageSource { camera, gallery }

/// Too many receipts today (Telegram server's anti-abuse limit; receipt scanning itself is free).
class ReceiptLimitException implements Exception {
  const ReceiptLimitException();
}

/// Photo -> receipt text on a server; set in main() inside Telegram.
Future<String> Function(Uint8List image)? remoteOcr;

/// Whether photo recognition is available on this platform.
bool get ocrAvailable => impl.ocrAvailable || remoteOcr != null;

/// Lets the user take/choose a photo and returns the recognised receipt rows, or null when cancelled.
Future<List<String>?> recognizeReceipt(ReceiptImageSource source) async {
  if (impl.ocrAvailable) return impl.recognizeReceipt(source);
  final remote = remoteOcr;
  if (remote == null) return null;
  final file = await ImagePicker().pickImage(
    source: source == ReceiptImageSource.camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 2400,
    maxHeight: 4000,
    imageQuality: 90,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  final text = await remote(await file.readAsBytes());
  return text.split('\n');
}
