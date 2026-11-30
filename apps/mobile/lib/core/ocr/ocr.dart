/// On-device receipt OCR. Android/iOS: Google ML Kit text recognition (Latin script, model bundled in the app —
/// works offline, images never leave the phone). Web/desktop: not available; the user can paste the text instead.
library;

import 'ocr_stub.dart' if (dart.library.io) 'ocr_mlkit.dart' as impl;

enum ReceiptImageSource { camera, gallery }

/// Whether photo recognition is available on this platform.
bool get ocrAvailable => impl.ocrAvailable;

/// Lets the user take/choose a photo and returns the recognised receipt rows, or null when cancelled.
Future<List<String>?> recognizeReceipt(ReceiptImageSource source) => impl.recognizeReceipt(source);
