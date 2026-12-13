/// In the Telegram Mini App the user's data is kept on our server, tied to the Telegram account (instead of the
/// Google Drive copy the Android app uses). Same document, same merge rules (data/sync.dart).
library;

import 'package:dio/dio.dart';

import '../google_drive.dart';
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
