import 'package:dio/dio.dart';
import 'package:dobry_koszyk/core/storage.dart';
import 'package:dobry_koszyk/core/telegram/server_sync.dart';
import 'package:dobry_koszyk/core/telegram/telegram.dart';
import 'package:dobry_koszyk/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_test.dart' show FakeDrive;

class FakeTelegram implements TelegramWebApp {
  @override
  String get initData => 'query_id=1&user=%7B%22id%22%3A7%7D&auth_date=1&hash=abc';
  @override
  String? get languageCode => 'uk';
  @override
  String? get firstName => 'Ola';
  @override
  bool get isDark => false;
  @override
  void ready() {}
}

/// Records what the Mini App sends to our server.
class Recorder extends Interceptor {
  final calls = <(String, String, String?)>[];
  Object? snapshot;
  @override
  void onRequest(RequestOptions o, RequestInterceptorHandler h) {
    calls.add((o.method, o.path, o.headers['Authorization'] as String?));
    if (o.method == 'PUT') snapshot = o.data;
    final status = o.method == 'GET' && snapshot == null ? 204 : 200;
    h.resolve(Response(requestOptions: o, statusCode: status, data: o.method == 'GET' ? snapshot : {'ok': true}));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('language of the Telegram app', () {
    expect(['pl', 'pl-PL', 'ru', 'uk', 'de', '', null].map(telegramLanguage), [
      'pl',
      'pl',
      'ru',
      'ru',
      'en',
      null,
      null,
    ]);
  });

  test('server store sends the signed Telegram data and reads 204 as "no copy yet"', () async {
    final rec = Recorder();
    final dio = Dio(BaseOptions(baseUrl: 'https://x.example/api/v1'))..interceptors.add(rec);
    final store = ServerSnapshotStore(dio, FakeTelegram().initData);
    expect(await store.download(), isNull);
    await store.upload({'format': 1, 'keys': {}});
    expect(await store.download(), {'format': 1, 'keys': {}});
    await store.deleteAll();
    expect(rec.calls.map((c) => '${c.$1} ${c.$2}'), [
      'GET /tg/snapshot',
      'PUT /tg/snapshot',
      'GET /tg/snapshot',
      'DELETE /tg/me',
    ]);
    expect(rec.calls.every((c) => c.$3 == 'tma ${FakeTelegram().initData}'), isTrue);
  });

  test('inside Telegram the data is synced automatically; deleting the server copy stops it', () async {
    SharedPreferences.setMockInitialValues({});
    final cache = await LocalCache.open();
    final server = FakeDrive();
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        cacheProvider.overrideWithValue(cache),
        telegramProvider.overrideWithValue(FakeTelegram()),
        cloudStoreProvider.overrideWithValue(server),
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 13, 12)),
      ],
    );
    addTearDown(c.dispose);
    expect(c.read(googleSyncSupportedProvider), isTrue);
    expect(await c.read(accountProvider).restore(), 'Telegram: Ola');
    final sync = c.read(syncProvider.notifier);
    expect(sync.linked, isFalse);

    await c.read(storeProvider).write('pantry', {'items': []}, modifiedAt: DateTime.utc(2026, 12, 13, 11));
    await sync.syncQuietly(); // first start: linked without asking, data uploaded
    expect((sync.linked, server.uploads), (true, 1));
    expect((server.file!['keys'] as Map).containsKey('pantry'), isTrue);
    expect(sync.dirty, isFalse);

    await c.read(storeProvider).write('pantry', {
      'items': [
        {'id': 1},
      ],
    }, modifiedAt: DateTime.utc(2026, 12, 13, 13));
    expect(sync.dirty, isTrue);

    await sync.deleteServerCopy();
    await sync.syncQuietly(); // not re-uploaded behind the user's back
    expect((sync.linked, server.uploads), (false, 1));
  });
}
