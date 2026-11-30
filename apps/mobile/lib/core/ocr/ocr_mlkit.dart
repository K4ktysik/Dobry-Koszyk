import 'dart:io' show Platform;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../engine/receipt.dart';
import 'ocr.dart';

bool get ocrAvailable => Platform.isAndroid || Platform.isIOS;

Future<List<String>?> recognizeReceipt(ReceiptImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source == ReceiptImageSource.camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 2400,
    maxHeight: 4000,
    imageQuality: 95,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(InputImage.fromFilePath(file.path));
    return rowsFromBoxes([
      for (final b in result.blocks)
        for (final l in b.lines)
          OcrBox(l.text, l.boundingBox.left, l.boundingBox.top, l.boundingBox.right, l.boundingBox.bottom),
    ]);
  } finally {
    await recognizer.close();
  }
}
