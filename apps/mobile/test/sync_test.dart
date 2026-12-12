import 'package:dobry_koszyk/core/google_drive.dart';
import 'package:dobry_koszyk/core/storage.dart';
import 'package:dobry_koszyk/data/local_services.dart' show customStore;
import 'package:dobry_koszyk/data/local_store.dart';
import 'package:dobry_koszyk/data/providers.dart';
import 'package:dobry_koszyk/data/sync.dart';
import 'package:dobry_koszyk/engine/products.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeDrive implements CloudStore {
  Map<String, dynamic>? file;
  int uploads = 0;
  @override
  Future<Map<String, dynamic>?> download() async => file;
  @override
  Future<void> upload(Map<String, dynamic> data) async {
    file = data;
    uploads++;
  }
}

class FakeAccount implements AccountApi {
  bool signedIn = false;
  @override
  Future<String> signIn() async {
    signedIn = true;
    return 'ania@example.com';
  }

  @override
  Future<String?> restore() async => signedIn ? 'ania@example.com' : null;
  @override
  Future<void> signOut() async => signedIn = false;
}

Json e(String mtime, Json data) => {'mtime': mtime, 'data': data};
Json snap(Map<String, Json> keys) => {'format': 1, 'updated_at': '2026-12-01T10:00:00Z', 'keys': keys};
Json price(int id, String at, int grosze, {int ing = 2, int store = 1}) => {
  'id': id,
  'ingredient_id': ing,
  'store_id': store,
  'observed_at': at,
  'price': grosze,
  'package_milli': 1000000,
};

/// A fresh "phone": empty storage, fake Drive + Google account.
Future<ProviderContainer> phone(FakeDrive drive, FakeAccount account, DateTime now) async {
  SharedPreferences.setMockInitialValues({});
  final cache = await LocalCache.open();
  return ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      cacheProvider.overrideWithValue(cache),
      cloudStoreProvider.overrideWithValue(drive),
      accountProvider.overrideWithValue(account),
      googleSyncSupportedProvider.overrideWithValue(true),
      clockProvider.overrideWithValue(() => now),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); // the bundled catalog is loaded from assets
  final now = DateTime.utc(2026, 12, 1, 12);

  group('merge rules', () {
    test('the side changed last wins for ordinary documents', () {
      final local = snap({
        'profile': e('2026-12-01T09:00:00Z', {'v': 'phone'}),
        'pantry': e('2026-11-01T09:00:00Z', {'v': 'old pantry'}),
      });
      final remote = snap({
        'profile': e('2026-11-30T09:00:00Z', {'v': 'drive'}),
        'pantry': e('2026-11-30T09:00:00Z', {'v': 'new pantry'}),
        'plan': e('2026-11-30T09:00:00Z', {'v': 'plan from tablet'}),
      });
      final r = mergeSnapshots(local, remote, now);
      final keys = r.snapshot['keys'] as Map;
      expect(keys['profile']['data'], {'v': 'phone'});
      expect(keys['pantry']['data'], {'v': 'new pantry'});
      expect(r.changedLocally.keys, unorderedEquals(['pantry', 'plan']));
    });

    test('my prices are united, de-duplicated and renumbered; a clear removes older prices everywhere', () {
      final local = snap({
        'my_prices': e('2026-12-01T09:00:00Z', {
          'items': [price(1, '2026-11-20T10:00:00Z', 349), price(2, '2026-11-28T10:00:00Z', 359)],
        }),
      });
      final remote = snap({
        'my_prices': e('2026-11-30T09:00:00Z', {
          'items': [price(1, '2026-11-28T10:00:00Z', 359), price(2, '2026-11-29T10:00:00Z', 369, store: 2)],
          'cleared_at': '2026-11-25T00:00:00Z', // cleared on the other phone after the 20th
        }),
      });
      final items = ((mergeSnapshots(local, remote, now).snapshot['keys'] as Map)['my_prices']['data']['items'] as List)
          .cast<Map>();
      expect(items.map((p) => (p['id'], p['price'])), [(1, 359), (2, 369)]);
    });

    test('counters take the maximum, receipt names are united', () {
      final r = mergeSnapshots(
        snap({
          'counters': e('2026-12-01T09:00:00Z', {'my_price': 3, 'pantry': 9}),
          'receipt_names': e('2026-12-01T09:00:00Z', {
            'map': {'mleko uht': 2},
          }),
        }),
        snap({
          'counters': e('2026-11-01T09:00:00Z', {'my_price': 7, 'plan': 2}),
          'receipt_names': e('2026-11-01T09:00:00Z', {
            'map': {'mleko uht': 99, 'maslo': 9},
          }),
        }),
        now,
      );
      final keys = r.snapshot['keys'] as Map;
      expect(keys['counters']['data'], {'my_price': 7, 'pantry': 9, 'plan': 2});
      expect(keys['receipt_names']['data'], {
        'map': {'mleko uht': 2, 'maslo': 9},
      });
    });

    test('own stores are united across phones', () {
      final a = customStore('Bazar na Kole'), b = customStore('Warzywniak u Basi');
      final r = mergeSnapshots(
        snap({
          'custom_stores': e('2026-12-01T09:00:00Z', {
            'items': [a],
          }),
        }),
        snap({
          'custom_stores': e('2026-11-01T09:00:00Z', {
            'items': [b, a],
          }),
        }),
        now,
      );
      expect(((r.snapshot['keys'] as Map)['custom_stores']['data']['items'] as List).map((s) => s['name']), [
        'Bazar na Kole',
        'Warzywniak u Basi',
      ]);
    });

    test('restore takes the Drive copy as is', () {
      final r = mergeSnapshots(
        snap({
          'profile': e('2026-12-01T11:00:00Z', {'v': 'fresh onboarding on new phone'}),
        }),
        snap({
          'profile': e('2026-11-01T09:00:00Z', {'v': 'my real profile'}),
        }),
        now,
        restore: true,
      );
      expect(r.changedLocally['profile'], {'v': 'my real profile'});
    });
  });

  test('two phones: back up, restore on a new phone, changes flow both ways; per-device data stays local', () async {
    final drive = FakeDrive();
    final account = FakeAccount();

    // Phone A: has a profile and a paid price, shares prices, links Google.
    final a = await phone(drive, account, now);
    final storeA = a.read(storeProvider);
    await storeA.write('profile', LocalStore.defaultProfile('pl')..['stores'] = ['lidl']);
    await storeA.write('my_prices', {
      'items': [price(1, '2026-11-30T10:00:00Z', 349)],
    });
    await a.read(sharingProvider.notifier).setConsent(true);
    expect(await a.read(syncProvider.notifier).link(), isNull); // nothing on Drive yet
    await a.read(syncProvider.notifier).sync();
    final uploaded = (drive.file!['keys'] as Map).keys;
    expect(uploaded, containsAll(['profile', 'my_prices']));
    expect(uploaded, isNot(contains('sharing'))); // install id + consent are per device
    expect(uploaded, isNot(contains('google_sync')));
    a.dispose();

    // Phone B: new install, onboarding not done; links the same account and restores.
    final b = await phone(drive, account, now.add(const Duration(hours: 1)));
    final remoteAt = await b.read(syncProvider.notifier).link();
    expect(remoteAt, isNotNull);
    await b.read(syncProvider.notifier).sync(restore: true);
    expect((await b.read(sessionProvider.future))['stores'], ['lidl']);
    expect(b.read(myPricesProvider).single['price'], 349);
    expect(b.read(sharingProvider)['consent'], isFalse); // consent is asked again on each phone
    // B records a new price; the id counter continued after the restored ones.
    await b.read(storeProvider).write('my_prices', {
      'items': [
        ...b.read(myPricesProvider),
        price(b.read(storeProvider).nextId('my_price'), '2026-12-01T12:30:00Z', 399),
      ],
    });
    expect(b.read(storeProvider).read('my_prices')!['items'][1]['id'], 2);
    await b.read(syncProvider.notifier).sync();
    expect(drive.uploads, 3);
    b.dispose();

    // Back on phone A (its storage is gone in this test, so it restores; merge is covered above).
    final a2 = await phone(drive, account, now.add(const Duration(hours: 2)));
    await a2.read(syncProvider.notifier).link();
    await a2.read(syncProvider.notifier).sync();
    expect(a2.read(myPricesProvider).map((p) => p['price']), [349, 399]);
    await a2.read(syncProvider.notifier).unlink();
    expect(a2.read(syncProvider), isEmpty);
    expect(account.signedIn, isFalse);
  });

  test('a price in a store typed by hand creates an own store used by the planner and shared by name', () async {
    final c = await phone(FakeDrive(), FakeAccount(), now);
    await c.read(storeProvider).write('profile', LocalStore.defaultProfile('pl')..['stores'] = ['lidl']);
    await c.read(sharingProvider.notifier).setConsent(true);
    final butter = (await c.read(catalogProvider.future)).ingredientsByCode['butter']!;
    await c
        .read(myPricesProvider.notifier)
        .addManual(
          product: hitForIngredient(butter, 'pl'),
          packageMilli: 200000,
          priceGrosze: 450,
          storeName: 'Bazar na Kole',
        );
    final store = c.read(customStoresProvider).single;
    expect(store['name'], 'Bazar na Kole');
    expect((await c.read(sessionProvider.future))['stores'], unorderedEquals(['lidl', store['code']]));
    expect(c.read(myPricesProvider).single['store_id'], store['id']);
    final cat = await c.read(userCatalogProvider.future);
    expect(cat.storesByCode[store['code']]?.name, 'Bazar na Kole');
    final queued = c.read(outboxProvider).single;
    expect(queued['store_name'], 'Bazar na Kole');
    expect(queued.containsKey('store_code'), isFalse); // the server does not know own stores
    // the same name again reuses the store
    await c
        .read(myPricesProvider.notifier)
        .addManual(
          product: hitForIngredient(butter, 'pl'),
          packageMilli: 200000,
          priceGrosze: 470,
          storeName: 'bazar na kole',
        );
    expect(c.read(customStoresProvider), hasLength(1));
    c.dispose();
  });

  test('backup file: export on one phone, import after reinstall restores everything', () async {
    final a = await phone(FakeDrive(), FakeAccount(), now);
    final store = a.read(storeProvider);
    await store.write('profile', LocalStore.defaultProfile('pl')..['stores'] = ['lidl']);
    await store.write('pantry', {
      'items': [
        {'id': 1, 'name': 'Mleko', 'expires_on': '2026-12-20'},
      ],
    });
    await store.write('my_prices', {
      'items': [price(7, '2026-11-30T10:00:00Z', 349)],
    });
    final file = store.exportAll();
    a.dispose();

    final b = await phone(FakeDrive(), FakeAccount(), now); // fresh install: empty storage
    final restored = await b.read(storeProvider).importAll(file);
    expect(restored, 3);
    expect((await b.read(sessionProvider.future))['stores'], ['lidl']);
    expect(b.read(storeProvider).read('pantry')!['items'][0]['name'], 'Mleko');
    expect(b.read(myPricesProvider).single['price'], 349);
    expect(b.read(storeProvider).nextId('my_price'), 8); // new ids never collide with restored ones
    expect(() => b.read(storeProvider).importAll('{"hello": 1}'), throwsFormatException);
    expect(() => b.read(storeProvider).importAll('not json'), throwsFormatException);
    b.dispose();
  });
}
