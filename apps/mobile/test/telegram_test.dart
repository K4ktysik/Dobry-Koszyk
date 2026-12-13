import 'package:dio/dio.dart';
import 'package:dobry_koszyk/core/storage.dart';
import 'package:dobry_koszyk/core/telegram/server_sync.dart';
import 'package:dobry_koszyk/core/telegram/telegram.dart';
import 'dart:typed_data';

import 'package:dobry_koszyk/app.dart' show appLocalizationDelegates;
import 'package:dobry_koszyk/core/ocr/ocr.dart';
import 'package:dobry_koszyk/data/providers.dart';
import 'package:dobry_koszyk/features/profile/premium_screen.dart';
import 'package:dobry_koszyk/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart' show Key, Locale, MaterialApp, Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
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
  final invoices = <String>[];
  String invoiceResult = 'paid';
  @override
  Future<String> openInvoice(String url) async {
    invoices.add(url);
    return invoiceResult;
  }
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

  Map<String, Object?> me({bool premium = false, int? left = 4}) => {
    'id': 7,
    'premium': premium,
    'premium_until': premium ? '2027-01-12T10:00:00+00:00' : null,
    'receipts_left': left,
    'free_receipts_per_month': 5,
    'reminders': true,
    'price_alerts': true,
    'bot_can_message': true,
    'offers': {
      'premium': {'stars': 99, 'receipts': null},
      'receipts': {'stars': 49, 'receipts': 20},
    },
  };

  test('receipt photo goes to the server; an empty quota is a clear error', () async {
    var quota = true;
    final adapter = FakeAdapter({
      'POST /tg/receipts/ocr': (o) => quota
          ? (200, {'text': 'PARAGON\nSUMA 1,00'})
          : (
              402,
              {
                'error': {'code': 'receipt_quota'},
              },
            ),
    });
    final server = TelegramServer(fakeApi(adapter).dio, FakeTelegram().initData);
    expect(await server.ocr(Uint8List.fromList([1, 2, 3])), 'PARAGON\nSUMA 1,00');
    quota = false;
    await expectLater(server.ocr(Uint8List.fromList([1])), throwsA(isA<ReceiptQuotaException>()));
  });

  testWidgets('Premium screen: status, buying with Stars, bot reminder switches', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final cache = await LocalCache.open();
    final tg = FakeTelegram();
    var premium = false;
    final adapter = FakeAdapter({
      'GET /tg/me': (o) => me(premium: premium, left: premium ? null : 4),
      'POST /tg/invoice': (o) {
        premium = true; // the bot gets the payment
        return {'link': 'https://t.me/\$inv-${(o.data as Map)['product']}'};
      },
      'PATCH /tg/settings': (o) => me(),
    });
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          cacheProvider.overrideWithValue(cache),
          telegramProvider.overrideWithValue(tg),
          apiProvider.overrideWithValue(fakeApi(adapter)),
        ],
        child: const MaterialApp(
          locale: Locale('ru'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PremiumScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Premium не подключён'), findsOneWidget);
    expect(find.text('Распознаваний чеков в этом месяце осталось: 4'), findsOneWidget);
    expect(find.text('20 чеков — 49 ⭐'), findsOneWidget);

    await tester.tap(find.byKey(const Key('buy-premium')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tg.invoices, [r'https://t.me/$inv-premium']);
    expect(find.text('Распознавание чеков: без лимита'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tg-reminders')));
    await tester.pumpAndSettle();
    expect(adapter.calls, contains('PATCH /tg/settings'));
  });
}
