import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/local_services.dart' show searchIngredients;
import '../../data/providers.dart';
import '../../design/inputs.dart';
import '../../engine/products.dart';
import '../../engine/receipt.dart';
import '../../l10n/generated/app_localizations.dart';
import 'online_products.dart';

/// Product search over my products, the generic catalog and recipe ingredients; "create product" when missing.
/// [context] text (e.g. the receipt line) is shown on top and remembered as an alias of a created product.
Future<ProductHit?> pickProduct(BuildContext context, {String initialQuery = '', String? contextText}) =>
    showModalBottomSheet<ProductHit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ProductPicker(initialQuery: initialQuery, contextText: contextText),
    );

IconData productIcon(String kind) => switch (kind) {
  'mine' => Icons.bookmark_outline,
  'generic' => Icons.shopping_bag_outlined,
  _ => Icons.restaurant_menu,
};

String productSubtitle(BuildContext context, ProductHit h) {
  final t = AppLocalizations.of(context);
  final lang = Localizations.localeOf(context).languageCode;
  return [
    if (h.subtitle != null) h.subtitle!,
    switch (h.kind) {
      'mine' => t.productMine,
      'generic' => Labels.of(context).productCategory(h.category),
      _ => t.productIngredient,
    },
    if (h.packageMilli != null) formatQuantity(h.packageMilli! / 1000, h.unit, locale: lang),
  ].join(' · ');
}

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

  Future<void> _create({Json? prefill}) async {
    final created = await openProductEditor(
      context,
      name: prefill?['name'] as String? ?? q,
      brand: prefill?['brand'] as String?,
      variant: prefill?['variant'] as String?,
      unit: prefill?['unit'] as String?,
      packageMilli: prefill?['package_milli'] as int?,
      category: prefill?['category'] as String?,
      aliases: [q, ?widget.contextText],
    );
    if (created != null && mounted) Navigator.pop(context, created);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final results = ref.watch(productSearchProvider(q));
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
            DkSearchBar(hint: t.productSearch, controller: ctrl, onChanged: (v) => setState(() => q = v.trim())),
            Expanded(
              child: ListView(
                children: [
                  ListTile(
                    key: const Key('product-create'),
                    leading: const Icon(Icons.add_circle_outline),
                    title: Text(q.isEmpty ? t.productCreateEmpty : t.productCreate(q)),
                    onTap: _create,
                  ),
                  OnlineProductsTile(
                    query: q,
                    onPicked: (p) => _create(prefill: p),
                  ),
                  ...switch (results) {
                    AsyncData(:final value) => [
                      for (final h in value)
                        ListTile(
                          leading: Icon(productIcon(h.kind)),
                          title: Text(h.title),
                          subtitle: Text(productSubtitle(context, h)),
                          onTap: () => Navigator.pop(context, h),
                        ),
                    ],
                    AsyncError() => const <Widget>[],
                    _ => const [
                      Center(
                        child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
                      ),
                    ],
                  },
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Create one of the user's own products (brand, variant such as fat %, package, category, link to a recipe
/// ingredient). Returns the new product as a [ProductHit].
Future<ProductHit?> openProductEditor(
  BuildContext context, {
  String name = '',
  String? brand,
  String? variant,
  String? unit,
  int? packageMilli,
  String? category,
  List<String> aliases = const [],
}) => showModalBottomSheet<ProductHit>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _ProductEditor(
    name: name,
    brand: brand,
    variant: variant,
    unit: unit,
    packageMilli: packageMilli,
    category: category,
    aliases: aliases,
  ),
);

class _ProductEditor extends ConsumerStatefulWidget {
  const _ProductEditor({
    required this.name,
    this.brand,
    this.variant,
    this.unit,
    this.packageMilli,
    this.category,
    required this.aliases,
  });
  final String name;
  final String? brand, variant, unit, category;
  final int? packageMilli;
  final List<String> aliases;

  @override
  ConsumerState<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends ConsumerState<_ProductEditor> {
  late final name = TextEditingController(text: widget.name);
  late final brand = TextEditingController(text: widget.brand ?? '');
  late final variant = TextEditingController(text: widget.variant ?? '');
  late final qty = TextEditingController(text: _initialQty());
  late String unit = _initialUnit();
  late String category = widget.category ?? 'other';
  int? ingredientId;
  bool _suggested = false;

  String _initialUnit() {
    final base = widget.unit ?? parseSize(widget.name)?.$1 ?? 'g';
    final milli = widget.packageMilli ?? parseSize(widget.name)?.$2;
    if (milli != null && milli >= 1000 * 1000 && base != 'pcs') return base == 'g' ? 'kg' : 'l';
    return base == 'pcs' ? 'szt' : base;
  }

  String _initialQty() {
    final milli = widget.packageMilli ?? parseSize(widget.name)?.$2;
    if (milli == null) return '';
    final base = widget.unit ?? parseSize(widget.name)?.$1 ?? 'g';
    final v = milli >= 1000 * 1000 && base != 'pcs' ? milli / 1000 / 1000 : milli / 1000;
    return (v == v.roundToDouble() ? v.round().toString() : v.toString()).replaceAll('.', ',');
  }

  (String, int)? _package() {
    final m = parseMilli(qty.text.trim());
    if (m == null || m <= 0) return null;
    return switch (unit) {
      'kg' => ('g', m * 1000),
      'l' => ('ml', m * 1000),
      'szt' => ('pcs', m),
      _ => (unit, m),
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final labels = Labels.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final cat = ref.watch(catalogProvider).value;
    if (!_suggested && cat != null) {
      // Suggest the recipe ingredient this product is a kind of (user can change or clear it).
      _suggested = true;
      ingredientId = matchReceiptName(cat, widget.name)?.ingredient.id;
    }
    final linked = ingredientId == null ? null : cat?.ingredients[ingredientId];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.productEditorTitle, style: Theme.of(context).textTheme.titleLarge),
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
            initialValue: Labels.productCategories.contains(category) ? category : 'other',
            isExpanded: true,
            decoration: InputDecoration(labelText: t.productCategory),
            items: [
              for (final c in Labels.productCategories)
                DropdownMenuItem(value: c, child: Text(labels.productCategory(c))),
            ],
            onChanged: (v) => setState(() => category = v ?? category),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.restaurant_menu),
            title: Text(t.productLink),
            subtitle: Text('${linked?.name(lang) ?? t.productLinkNone}\n${t.productLinkHelp}'),
            isThreeLine: true,
            trailing: linked == null
                ? const Icon(Icons.chevron_right)
                : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => ingredientId = null)),
            onTap: cat == null
                ? null
                : () async {
                    final id = await showModalBottomSheet<int>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (c) => _IngredientList(lang: lang),
                    );
                    if (id != null) setState(() => ingredientId = id);
                  },
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('product-save'),
            onPressed: name.text.trim().isEmpty
                ? null
                : () async {
                    final pkg = _package();
                    final unitBase =
                        pkg?.$1 ??
                        switch (unit) {
                          'kg' => 'g',
                          'l' => 'ml',
                          'szt' => 'pcs',
                          _ => unit,
                        };
                    final p = newUserProduct(
                      id: const Uuid().v4().substring(0, 12),
                      name: name.text,
                      brand: brand.text,
                      variant: variant.text,
                      unit: linked?.unit ?? unitBase,
                      packageMilli: linked == null || linked.unit == unitBase ? pkg?.$2 : null,
                      category: category,
                      ingredientId: linked?.id,
                      aliases: widget.aliases,
                    );
                    await ref.read(myProductsProvider.notifier).add(p);
                    if (context.mounted) Navigator.pop(context, hitForMine(p));
                  },
            child: Text(t.save),
          ),
        ],
      ),
    );
  }
}

class _IngredientList extends ConsumerStatefulWidget {
  const _IngredientList({required this.lang});
  final String lang;
  @override
  ConsumerState<_IngredientList> createState() => _IngredientListState();
}

class _IngredientListState extends ConsumerState<_IngredientList> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cat = ref.watch(catalogProvider).value;
    final items = cat == null ? const <Json>[] : searchIngredients(cat, q, widget.lang, limit: 200);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DkSearchBar(hint: t.productSearch, onChanged: (v) => setState(() => q = v.trim())),
            Expanded(
              child: ListView(
                children: [
                  for (final i in items)
                    ListTile(title: Text(i['name'] as String), onTap: () => Navigator.pop(context, i['id'] as int)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
