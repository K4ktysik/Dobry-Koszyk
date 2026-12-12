/// Google account + Google Drive "app data" folder (hidden, private to this app; the user sees only its size and
/// can delete it in Drive settings). Free; no server of ours is involved.
///
/// Requires a Google Cloud OAuth setup (docs/WINDOWS_SERVER.md §Google): an Android OAuth client for the package
/// name + signing certificate SHA-1, and a Web client whose id is passed at build time:
///   --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
library;

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

const googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
const driveAppDataScope = 'https://www.googleapis.com/auth/drive.appdata';
const syncFileName = 'dobry-koszyk-lite-sync.json'; // separate from the full app's copy

/// Remote copy of the user's data. Implemented by [DriveAppData]; tests use an in-memory fake.
abstract class CloudStore {
  Future<Map<String, dynamic>?> download();
  Future<void> upload(Map<String, dynamic> data);
}

/// Sign-in operations used by the sync (faked in tests).
abstract class AccountApi {
  Future<String> signIn();
  Future<String?> restore();
  Future<void> signOut();
}

/// Google sign-in limited to the Drive app-data scope.
class GoogleAccount implements AccountApi {
  GoogleAccount._();
  static final instance = GoogleAccount._();
  bool _initialized = false;
  GoogleSignInAccount? _user;

  /// Available on Android/iOS builds configured with a Google OAuth client.
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) &&
      googleServerClientId.isNotEmpty;

  String? get email => _user?.email;

  Future<void> _init() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(serverClientId: googleServerClientId);
    _initialized = true;
  }

  /// Interactive sign-in (account picker + consent for the app-data folder).
  @override
  Future<String> signIn() async {
    await _init();
    _user = await GoogleSignIn.instance.authenticate(scopeHint: const [driveAppDataScope]);
    await _user!.authorizationClient.authorizeScopes(const [driveAppDataScope]);
    return _user!.email;
  }

  /// Silent sign-in at app start; null when the user must sign in again.
  @override
  Future<String?> restore() async {
    await _init();
    _user ??= await GoogleSignIn.instance.attemptLightweightAuthentication();
    return _user?.email;
  }

  Future<String> accessToken({bool interactive = false}) async {
    await _init();
    _user ??= await GoogleSignIn.instance.attemptLightweightAuthentication();
    final user = _user;
    if (user == null) throw StateError('google_not_signed_in');
    final authz =
        await user.authorizationClient.authorizationForScopes(const [driveAppDataScope]) ??
        (interactive ? await user.authorizationClient.authorizeScopes(const [driveAppDataScope]) : null);
    if (authz == null) throw StateError('google_not_authorized');
    return authz.accessToken;
  }

  @override
  Future<void> signOut() async {
    await _init();
    await GoogleSignIn.instance.disconnect();
    _user = null;
  }
}

/// One JSON file in the Drive app-data folder (Drive REST v3).
class DriveAppData implements CloudStore {
  DriveAppData(this._token, {Dio? dio}) : _dio = dio ?? Dio();
  final Future<String> Function() _token;
  final Dio _dio;

  Future<Options> _auth() async => Options(headers: {'Authorization': 'Bearer ${await _token()}'});

  Future<String?> _fileId() async {
    final r = await _dio.get<Map<String, dynamic>>(
      'https://www.googleapis.com/drive/v3/files',
      queryParameters: {'spaces': 'appDataFolder', 'q': "name = '$syncFileName'", 'fields': 'files(id)'},
      options: await _auth(),
    );
    final files = (r.data?['files'] as List?) ?? const [];
    return files.isEmpty ? null : (files.first as Map)['id'] as String;
  }

  @override
  Future<Map<String, dynamic>?> download() async {
    final id = await _fileId();
    if (id == null) return null;
    final r = await _dio.get<String>(
      'https://www.googleapis.com/drive/v3/files/$id',
      queryParameters: {'alt': 'media'},
      options: (await _auth()).copyWith(responseType: ResponseType.plain),
    );
    return jsonDecode(r.data ?? '{}') as Map<String, dynamic>;
  }

  @override
  Future<void> upload(Map<String, dynamic> data) async {
    final id = await _fileId();
    final body = utf8.encode(jsonEncode(data));
    if (id != null) {
      await _dio.patch<void>(
        'https://www.googleapis.com/upload/drive/v3/files/$id',
        queryParameters: {'uploadType': 'media'},
        data: Stream.fromIterable([body]),
        options: Options(
          headers: {
            'Authorization': 'Bearer ${await _token()}',
            'Content-Type': 'application/json',
            'Content-Length': body.length,
          },
        ),
      );
      return;
    }
    const boundary = 'dk-sync-boundary';
    final meta = jsonEncode({
      'name': syncFileName,
      'parents': ['appDataFolder'],
      'mimeType': 'application/json',
    });
    final multipart = utf8.encode(
      '--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n'
      '--$boundary\r\nContent-Type: application/json\r\n\r\n${jsonEncode(data)}\r\n--$boundary--',
    );
    await _dio.post<void>(
      'https://www.googleapis.com/upload/drive/v3/files',
      queryParameters: {'uploadType': 'multipart'},
      data: Stream.fromIterable([multipart]),
      options: Options(
        headers: {
          'Authorization': 'Bearer ${await _token()}',
          'Content-Type': 'multipart/related; boundary=$boundary',
          'Content-Length': multipart.length,
        },
      ),
    );
  }
}
