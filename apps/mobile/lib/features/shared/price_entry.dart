import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks once whether prices may be shared (anonymously) with the server. Returns the current consent.
Future<bool> ensureSharingAsked(BuildContext context, WidgetRef ref) async {
  final sharing = ref.read(sharingProvider);
  if (sharing['asked'] == true) return sharing['consent'] == true;
  final t = AppLocalizations.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.groups_outlined),
      title: Text(t.shareAskTitle),
      content: Text(t.shareAskBody),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.shareNo)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.shareYes)),
      ],
    ),
  );
  await ref.read(sharingProvider.notifier).setConsent(yes == true);
  return yes == true;
}

/// What the user entered in [PriceEntryFields]. Money is integer grosze.
class PriceEntryValue {
  String? storeCode; // a chain from the catalog
  String? storeName; // typed by hand or picked from the map (not a known chain)
  String? storeOsmId;
  String price = '';
  bool discounted = false;
  String regularPrice = '';
  bool loyaltyCard = false;

  int? get priceGrosze => parsePlnInput(price);
  int? get regularPriceGrosze => discounted ? parsePlnInput(regularPrice) : null;
  bool get hasStore => storeCode != null || (storeName ?? '').trim().isNotEmpty;
  bool get valid => (priceGrosze ?? 0) > 0 && hasStore;
}

const _other = '__other';

/// Price, store (catalog list / typed / nearby on the map), discount + regular price, loyalty card.
class PriceEntryFields extends ConsumerStatefulWidget {
  const PriceEntryFields({super.key, required this.value, this.onChanged});
  final PriceEntryValue value;
  final VoidCallback? onChanged;

  @override
  ConsumerState<PriceEntryFields> createState() => _PriceEntryFieldsState();
}

class _PriceEntryFieldsState extends ConsumerState<PriceEntryFields> {
  late final otherName = TextEditingController(text: widget.value.storeName ?? '');
  bool locating = false;

  PriceEntryValue get v => widget.value;

  void _changed(VoidCallback f) {
    setState(f);
    widget.onChanged?.call();
  }

  Future<void> _nearby() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => locating = true);
    try {
      final picked = await pickNearbyStore(context, ref);
      if (picked == null) return;
      _changed(() {
        v.storeCode = picked.storeCode;
        v.storeName = picked.storeCode == null ? picked.name : null;
        v.storeOsmId = picked.osmId;
        otherName.text = v.storeName ?? '';
      });
    } on LocationUnavailable {
      messenger.showSnackBar(SnackBar(content: Text(t.locationDenied)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.storesNearbyFailed)));
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cat = ref.watch(userCatalogProvider).value;
    final mine = ((ref.watch(sessionProvider).value?['stores'] as List?) ?? const []).cast<String>();
    final stores = [...?cat?.storesByCode.values]
      ..sort((a, b) {
        final am = mine.contains(a.code) ? 0 : 1, bm = mine.contains(b.code) ? 0 : 1;
        return am != bm ? am - bm : a.name.compareTo(b.name);
      });
    final selected = v.storeCode ?? (v.storeName != null ? _other : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('price-amount'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: t.priceForQuantity, suffixText: 'zł'),
          onChanged: (s) => _changed(() => v.price = s),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: ValueKey('store-$selected'),
                initialValue: selected,
                isExpanded: true,
                decoration: InputDecoration(labelText: t.storeLabel),
                items: [
                  for (final s in stores) DropdownMenuItem(value: s.code, child: Text(s.name)),
                  DropdownMenuItem(value: _other, child: Text(t.storeOther)),
                ],
                onChanged: (c) => _changed(() {
                  v.storeOsmId = null;
                  if (c == _other) {
                    v.storeCode = null;
                    v.storeName = otherName.text;
                  } else {
                    v.storeCode = c;
                    v.storeName = null;
                  }
                }),
              ),
            ),
            IconButton(
              tooltip: t.storesNearby,
              icon: locating
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.near_me_outlined),
              onPressed: locating ? null : _nearby,
            ),
          ],
        ),
        if (selected == _other)
          TextField(
            controller: otherName,
            decoration: InputDecoration(labelText: t.storeOtherName),
            onChanged: (s) => _changed(() => v.storeName = s),
          ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: v.discounted,
          title: Text(t.priceDiscounted),
          onChanged: (b) => _changed(() => v.discounted = b ?? false),
        ),
        if (v.discounted) ...[
          TextField(
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: t.regularPriceOptional, suffixText: 'zł'),
            onChanged: (s) => _changed(() => v.regularPrice = s),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: v.loyaltyCard,
            title: Text(t.withLoyaltyCard),
            onChanged: (b) => _changed(() => v.loyaltyCard = b ?? false),
          ),
        ],
      ],
    );
  }
}

class LocationUnavailable implements Exception {}

class NearbyStore {
  const NearbyStore({required this.name, this.storeCode, this.osmId, this.address, required this.distanceM});
  final String name;
  final String? storeCode;
  final String? osmId;
  final String? address;
  final int distanceM;
}

/// Approximate position → server (`/stores/nearby`, rounded to ~1 km there) → list sorted by the exact distance,
/// computed on the phone. Throws [LocationUnavailable] when location is off or denied.
Future<NearbyStore?> pickNearbyStore(BuildContext context, WidgetRef ref) async {
  if (!await Geolocator.isLocationServiceEnabled()) throw LocationUnavailable();
  var perm = await Geolocator.checkPermission();
  if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
  if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) throw LocationUnavailable();
  final pos = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 20)),
  );
  final res = await ref
      .read(apiProvider)
      .get<Json>(
        '/stores/nearby',
        query: {'lat': pos.latitude.toStringAsFixed(2), 'lon': pos.longitude.toStringAsFixed(2)},
      );
  final items = [
    for (final s in (res['items'] as List).cast<Map>())
      NearbyStore(
        name: s['name'] as String,
        storeCode: s['store_code'] as String?,
        osmId: s['osm_id'] as String?,
        address: s['address'] as String?,
        distanceM: Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          (s['lat'] as num).toDouble(),
          (s['lon'] as num).toDouble(),
        ).round(),
      ),
  ]..sort((a, b) => a.distanceM.compareTo(b.distanceM));
  if (!context.mounted) return null;
  final t = AppLocalizations.of(context);
  return showModalBottomSheet<NearbyStore>(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(c).height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              title: Text(t.storesNearby, style: Theme.of(c).textTheme.titleLarge),
              subtitle: Text(t.storesNearbyHelp),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(child: Text(t.storesNearbyNone))
                  : ListView(
                      children: [
                        for (final s in items)
                          ListTile(
                            leading: Icon(s.storeCode == null ? Icons.storefront_outlined : Icons.local_grocery_store),
                            title: Text(s.name),
                            subtitle: Text([if (s.address != null) s.address!, '${s.distanceM} m'].join(' · ')),
                            onTap: () => Navigator.pop(c, s),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}
