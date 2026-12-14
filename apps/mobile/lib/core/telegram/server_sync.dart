/// In the Telegram Mini App the user's data is kept on our server, tied to the Telegram account (instead of the
/// Google Drive copy the Android app uses). Same document, same merge rules (data/sync.dart).
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../google_drive.dart';
import '../ocr/ocr.dart';
import 'telegram.dart';

/// "Signed in" = opened from Telegram; nothing to ask the user.
class TelegramAccountApi implements AccountApi {
  TelegramAccountApi(this.app);
  final TelegramWebApp app;
  String get _name => 'Telegram${app.firstName == null ? '' : ': ${app.firstName}'}';
  @override
  Future<String> signIn() async => _name;
  @override
  Future<String?> restore() async => _name;
  @override
  Future<void> signOut() async {}
}

class ServerSnapshotStore implements CloudStore {
  ServerSnapshotStore(this.dio, this.initData);
  final Dio dio;
  final String initData;

  Options get _auth => Options(headers: {'Authorization': 'tma $initData'});

  @override
  Future<Map<String, dynamic>?> download() async {
    final r = await dio.get<Object?>('/tg/snapshot', options: _auth);
    return r.statusCode == 204 || r.data is! Map ? null : (r.data as Map).cast<String, dynamic>();
  }

  @override
  Future<void> upload(Map<String, dynamic> data) => dio.put<Object?>('/tg/snapshot', data: data, options: _auth);

  /// RODO: deletes everything the server keeps about this Telegram user.
  Future<void> deleteAll() => dio.delete<Object?>('/tg/me', options: _auth);
}

/// Everything else the Mini App asks our server: account/Premium status, settings for bot messages, receipt OCR,
/// receipts sent to the bot, Stars invoices.
class TelegramServer {
  TelegramServer(this.dio, this.initData);
  final Dio dio;
  final String initData;

  Options _auth([String? contentType]) =>
      Options(headers: {'Authorization': 'tma $initData'}, contentType: contentType);

  Future<Map<String, dynamic>> me() async =>
      ((await dio.get<Object?>('/tg/me', options: _auth())).data as Map).cast<String, dynamic>();

  Future<Map<String, dynamic>> settings({bool? reminders, bool? priceAlerts}) async =>
      ((await dio.patch<Object?>(
                '/tg/settings',
                data: {'reminders': ?reminders, 'price_alerts': ?priceAlerts},
                options: _auth(),
              )).data
              as Map)
          .cast<String, dynamic>();

  /// Receipt photo -> text (server OCR, free). Throws [ReceiptLimitException] at the daily anti-abuse limit.
  Future<String> ocr(Uint8List image) async {
    try {
      final r = await dio.post<Object?>(
        '/tg/receipts/ocr',
        data: Stream.fromIterable([image]),
        options: _auth('image/jpeg').copyWith(
          headers: {'Authorization': 'tma $initData', Headers.contentLengthHeader: image.length},
          receiveTimeout: const Duration(seconds: 120),
        ),
      );
      return ((r.data as Map)['text'] as String?) ?? '';
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) throw const ReceiptLimitException();
      rethrow;
    }
  }

  Future<String> receiptText(int id) async =>
      ((await dio.get<Object?>('/tg/receipts/$id', options: _auth())).data as Map)['text'] as String;

  Future<Map<String, dynamic>?> _family(Future<Response<Object?>> call) async =>
      ((await call).data as Map)['family'] as Map<String, dynamic>?;

  /// Premium family: null when the user is in none.
  Future<Map<String, dynamic>?> family() => _family(dio.get<Object?>('/tg/family', options: _auth()));
  Future<Map<String, dynamic>?> createFamily() => _family(dio.post<Object?>('/tg/family', options: _auth()));
  Future<Map<String, dynamic>?> joinFamily(String code) =>
      _family(dio.post<Object?>('/tg/family/join', data: {'code': code}, options: _auth()));

  /// Own id: leave (the owner ends the family); another id: the owner removes that member.
  Future<Map<String, dynamic>?> removeFromFamily(int memberId) =>
      _family(dio.delete<Object?>('/tg/family/members/$memberId', options: _auth()));

  Future<String> invoiceLink(String product) async =>
      ((await dio.post<Object?>('/tg/invoice', data: {'product': product}, options: _auth())).data as Map)['link']
          as String;
}
