import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart' as ms;

import '../core/money.dart';
import '../data/providers.dart';
import '../data/store.dart';
import '../design/inputs.dart';
import '../engine/catalog.dart';
import '../engine/receipt.dart' show parseMilli, parseSize;
import '../l10n/generated/app_localizations.dart';

String langOf(BuildContext context) => Localizations.localeOf(context).languageCode;

/// "2 szt." / "0,834 kg" / "1,5 l" from a quantity ×1000 and its counting unit.
String fmtQty(BuildContext context, int qtyMilli, String? per) {
  final lang = langOf(context);
  return switch (per) {
    'kg' => formatQuantity(qtyMilli, 'g', locale: lang),
    'l' => formatQuantity(qtyMilli, 'ml', locale: lang),
    _ => formatQuantity(qtyMilli / 1000, 'pcs', locale: lang),
  };
}

String fmtPln(BuildContext context, int? grosze) => formatPln(grosze, locale: langOf(context));

String fmtDate(BuildContext context, String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
}

String categoryLabel(AppLocalizations t, String? c) => switch (c) {
  'dairy' => t.pcDairy,
  'meat' => t.pcMeat,
  'fish' => t.pcFish,
  'bakery' => t.pcBakery,
  'frozen' => t.pcFrozen,
  'ready_meals' => t.pcReadyMeals,
  'drinks' => t.pcDrinks,
  'alcohol' => t.pcAlcohol,
  'sweets' => t.pcSweets,
  'snacks' => t.pcSnacks,
  'cereals' => t.pcCereals,
  'canned' => t.pcCanned,
  'condiments' => t.pcCondiments,
  'spices' => t.pcSpices,
  'fruit' => t.pcFruit,
  'vegetables' => t.pcVegetables,
  'eating_out' => t.pcEatingOut,
  'household' => t.pcHousehold,
  'baby' => t.pcBaby,
  _ => t.pcOther,
};

const productCategories = [
  'dairy', 'meat', 'fish', 'bakery', 'frozen', 'ready_meals', 'drinks', 'alcohol', 'sweets', 'snacks', 'cereals',
  'canned', 'condiments', 'spices', 'fruit', 'vegetables', 'eating_out', 'household', 'baby', 'other', //
];

String locationLabel(AppLocalizations t, String? l) => switch (l) {
  'fridge' => t.locFridge,
  'freezer' => t.locFreezer,
  _ => t.locCupboard,
};

IconData locationIcon(String? l) => switch (l) {
  'fridge' => Icons.kitchen_outlined,
  'freezer' => Icons.ac_unit,
  _ => Icons.shelves,
};

/// Parses "2", "0,5" → ×1000 (null when invalid).
int? parseQty(String s) => parseMilli(s.trim().replaceAll(' ', ''));

String qtyText(int milli) {
  final v = milli / 1000;
  return (v == v.roundToDouble() ? v.round().toString() : '$v').replaceAll('.', ',');
}

/// Barcode scanner (camera, on the phone). Returns the code, or null when cancelled.
Future<({String code, String format})?> scanBarcode(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _ScannerScreen()));

class _ScannerScreen extends StatefulWidget {
  const _ScannerScreen();
  @override
  State<_ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<_ScannerScreen> {
  bool done = false;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.scanBarcode)),
      body: Stack(
        children: [
          ms.MobileScanner(
            onDetect: (capture) {
              if (done) return;
              final b = capture.barcodes.where((b) => (b.rawValue ?? '').isNotEmpty).firstOrNull;
              if (b == null) return;
              done = true;
              Navigator.pop(context, (code: b.rawValue!, format: b.format.name));
            },
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                t.scanHint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16, shadows: [Shadow(blurRadius: 6)]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------ products

/// Search my products and the product list; scan a barcode; create a product.
Future<Product?> pickProduct(BuildContext context, {String initialQuery = '', String? contextText}) =>
    showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ProductPicker(initialQuery: initialQuery, contextText: contextText),
    );

class _ProductPicker extends ConsumerStatefulWidget {
  const _ProductPicker({required this.initialQuery, this.contextText});
  final String initialQuery;
  final String? contextText;
  @override
  ConsumerState<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends ConsumerState<_ProductPicker> {
  late final ctrl = TextEditingController(text: widget.initialQuery);
  late String q = widget.initialQuery;

  Future<void> _create({String? barcode}) async {
    final p = await openProductEditor(
      context,
      name: barcode == null ? q : '',
      barcode: barcode,
      aliases: [q, ?widget.contextText],
    );
    if (p != null && mounted) Navigator.pop(context, p);
  }

  Future<void> _scan() async {
    final r = await scanBarcode(context);
    if (r == null || !mounted) return;
    final found = ref.read(catalogProvider)?.byBarcode(r.code);
    if (found != null) {
      Navigator.pop(context, found);
    } else {
      await _create(barcode: r.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cat = ref.watch(catalogProvider);
    final results = cat?.search(q) ?? const <Product>[];
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.viewInsetsOf(context).bottom + 8),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.contextText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(widget.contextText!, style: const TextStyle(fontFamily: 'monospace')),
              ),
            Row(
              children: [
                Expanded(
                  child: DkSearchBar(
                    hint: t.searchProduct,
                    controller: ctrl,
                    onChanged: (v) => setState(() => q = v.trim()),
                  ),
                ),
                IconButton(
                  key: const Key('picker-scan'),
                  tooltip: t.scanBarcode,
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: _scan,
                ),
              ],
            ),
            Expanded(
              child: ListView(
                children: [
                  ListTile(
                    key: const Key('product-create'),
                    leading: const Icon(Icons.add_circle_outline),
                    title: Text(q.isEmpty ? t.productCreateEmpty : t.productCreate(q)),
                    onTap: _create,
                  ),
                  for (final p in results)
                    ListTile(
                      leading: Icon(p.mine ? Icons.bookmark_outline : Icons.shopping_bag_outlined),
                      title: Text(p.title),
                      subtitle: Text(
                        [
                          ?p.brand,
                          categoryLabel(t, p.category),
                          if (p.packageMilli != null)
                            formatQuantity(p.packageMilli! / 1000, p.unit, locale: langOf(context)),
                        ].join(' · '),
                      ),
                      onTap: () => Navigator.pop(context, p),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Create (or edit) one of my products: brand, variant (fat %…), package, category, barcode.
Future<Product?> openProductEditor(
  BuildContext context, {
  J? existing,
  String name = '',
  String? barcode,
  List<String> aliases = const [],
}) => showModalBottomSheet<Product>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _ProductEditor(existing: existing, name: name, barcode: barcode, aliases: aliases),
);

class _ProductEditor extends ConsumerStatefulWidget {
  const _ProductEditor({this.existing, required this.name, this.barcode, required this.aliases});
  final J? existing;
  final String name;
  final String? barcode;
  final List<String> aliases;
  @override
  ConsumerState<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends ConsumerState<_ProductEditor> {
  late final e = widget.existing;
  late final name = TextEditingController(text: e?['name'] as String? ?? widget.name);
  late final brand = TextEditingController(text: e?['brand'] as String? ?? '');
  late final variant = TextEditingController(text: e?['variant'] as String? ?? '');
  late final qty = TextEditingController(text: _initialQty());
  late String unit = _initialUnit();
  late String category = e?['category'] as String? ?? 'other';
  late final List<String> barcodes = [...((e?['barcodes'] as List?) ?? const []).cast<String>(), ?widget.barcode];

  String _initialUnit() {
    final base = e?['unit'] as String? ?? parseSize(widget.name)?.$1 ?? 'pcs';
    final milli = e?['package_milli'] as int? ?? parseSize(widget.name)?.$2;
    if (milli != null && milli >= 1000 * 1000 && base != 'pcs') return base == 'g' ? 'kg' : 'l';
    return base == 'pcs' ? 'szt' : base;
  }

  String _initialQty() {
    final milli = e?['package_milli'] as int? ?? parseSize(widget.name)?.$2;
    if (milli == null) return '';
    final base = e?['unit'] as String? ?? parseSize(widget.name)?.$1 ?? 'pcs';
    return qtyText(milli >= 1000 * 1000 && base != 'pcs' ? milli ~/ 1000 : milli);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(e == null ? t.productNew : t.productEdit, style: Theme.of(context).textTheme.titleLarge),
          TextField(
            key: const Key('product-name'),
            controller: name,
            decoration: InputDecoration(labelText: t.productName),
            onChanged: (_) => setState(() {}),
          ),
          TextField(
            key: const Key('product-brand'),
            controller: brand,
            decoration: InputDecoration(labelText: t.productBrand),
          ),
          TextField(
            key: const Key('product-variant'),
            controller: variant,
            decoration: InputDecoration(labelText: t.productVariant),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('product-qty'),
                  controller: qty,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: t.productPackage),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: unit,
                items: [
                  for (final u in ['g', 'kg', 'ml', 'l', 'szt']) DropdownMenuItem(value: u, child: Text(u)),
                ],
                onChanged: (v) => setState(() => unit = v ?? unit),
              ),
            ],
          ),
          DropdownButtonFormField<String>(
            initialValue: productCategories.contains(category) ? category : 'other',
            isExpanded: true,
            decoration: InputDecoration(labelText: t.productCategory),
            items: [for (final c in productCategories) DropdownMenuItem(value: c, child: Text(categoryLabel(t, c)))],
            onChanged: (v) => setState(() => category = v ?? category),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final b in barcodes) InputChip(label: Text(b), onDeleted: () => setState(() => barcodes.remove(b))),
              ActionChip(
                avatar: const Icon(Icons.qr_code_scanner, size: 18),
                label: Text(t.addBarcode),
                onPressed: () async {
                  final r = await scanBarcode(context);
                  if (r != null && !barcodes.contains(r.code)) setState(() => barcodes.add(r.code));
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('product-save'),
            onPressed: name.text.trim().isEmpty
                ? null
                : () async {
                    final m = parseQty(qty.text);
                    final (base, factor) = switch (unit) {
                      'kg' => ('g', 1000),
                      'l' => ('ml', 1000),
                      'szt' => ('pcs', 1),
                      _ => (unit, 1),
                    };
                    final p = newMyProduct(
                      id: e?['id'] as String? ?? LocalStore.newId(),
                      name: name.text,
                      brand: brand.text,
                      variant: variant.text,
                      unit: base,
                      packageMilli: m == null || m <= 0 ? null : m * factor,
                      category: category,
                      barcodes: barcodes,
                      aliases: [...((e?['aliases'] as List?) ?? const []).cast<String>(), ...widget.aliases],
                    );
                    final n = ref.read(myProductsProvider.notifier);
                    e == null ? await n.add(p) : await n.update(e!['id'], (_) => p);
                    if (context.mounted) Navigator.pop(context, myProduct(p));
                  },
            child: Text(t.save),
          ),
        ],
      ),
    );
  }
}

/// Store picker: chains, my stores, or a new one typed by hand. Returns (code, name-for-new-store).
class StoreField extends ConsumerWidget {
  const StoreField({super.key, required this.value, required this.onChanged, this.newName});
  final String? value; // code, or '__other'
  final String? newName;
  final void Function(String? code, String? newName) onChanged;
  static const other = '__other';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final stores = ref.watch(storesProvider).values.toList()
      ..sort((a, b) => a.custom != b.custom ? (a.custom ? -1 : 1) : a.name.compareTo(b.name));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: const Key('store-field'),
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: t.store),
          items: [
            for (final s in stores) DropdownMenuItem(value: s.code, child: Text(s.name)),
            DropdownMenuItem(value: other, child: Text(t.storeOther)),
          ],
          onChanged: (v) => onChanged(v, v == other ? (newName ?? '') : null),
        ),
        if (value == other)
          TextFormField(
            key: const Key('store-new-name'),
            initialValue: newName,
            decoration: InputDecoration(labelText: t.storeName),
            onChanged: (v) => onChanged(other, v),
          ),
      ],
    );
  }
}
