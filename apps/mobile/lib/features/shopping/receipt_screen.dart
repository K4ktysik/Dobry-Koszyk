import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/ocr/ocr.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/buttons.dart';
import '../../design/states.dart';
import '../../engine/catalog.dart';
import '../../engine/receipt.dart';
import '../../engine/spending.dart';
import '../../l10n/generated/app_localizations.dart';
import '../shared/price_entry.dart' show ensureSharingAsked;
import '../shared/product_picker.dart';
import '../../engine/products.dart';

/// Receipt → the user's own prices. Photo OCR runs on the device (ML Kit); text can also be pasted.
/// Every line is reviewed before saving: nothing recognised is stored silently.
class ReceiptScreen extends ConsumerStatefulWidget {
  const ReceiptScreen({super.key, this.serverReceiptId});

  /// Telegram: a receipt photo the user sent to the bot, already read by the server.
  final int? serverReceiptId;

  @override
  ConsumerState<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _Row {
  _Row(this.line, this.match) : product = match?.product, selected = match?.confident ?? false;
  final ReceiptLine line;
  final ProductMatch? match;
  ProductHit? product;
  bool selected;
  int? packageOverride;
  bool get suggested => match != null && product?.ref == match!.product.ref && !match!.confident;
}

class _ReceiptScreenState extends ConsumerState<ReceiptScreen> {
  final text = TextEditingController();
  bool busy = false;
  bool pasting = false;
  bool nothingFound = false;
  bool ocrFailed = false;
  ParsedReceipt? receipt;
  List<_Row> rows = [];
  String? store;
  final otherStore = TextEditingController();
  static const _other = '__other';
  DateTime date = DateTime.now();

  @override
  void initState() {
    super.initState();
    final id = widget.serverReceiptId;
    if (id != null) {
      busy = true;
      Future.microtask(() async {
        try {
          final raw = await ref.read(tgServerProvider)!.receiptText(id);
          text.text = raw;
          await _parse(raw);
        } catch (e) {
          debugPrint('receipt $id from the bot: $e');
          if (mounted) setState(() => pasting = true);
        } finally {
          if (mounted) setState(() => busy = false);
        }
      });
    }
  }

  Future<void> _limitDialog() async {
    final t = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.receiptQuotaTitle),
        content: Text(t.receiptQuotaBody),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(t.receiptPasteText))],
      ),
    );
    if (mounted) setState(() => pasting = true);
  }

  Future<void> _scan(ReceiptImageSource source) async {
    setState(() => busy = true);
    try {
      final lines = await recognizeReceipt(source);
      if (lines != null) await _parse(lines.join('\n'));
      ref.invalidate(tgMeProvider);
    } on ReceiptLimitException {
      if (mounted) await _limitDialog();
    } catch (e, st) {
      // Native OCR failure: keep the details in the log, show a plain message and offer the paste fallback.
      debugPrint('receipt OCR failed: $e\n$st');
      if (mounted) setState(() => ocrFailed = pasting = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _parse(String raw) async {
    final cat = await ref.read(catalogProvider.future);
    final profile = ref.read(sessionProvider).value;
    final learned = ref.read(receiptNamesProvider);
    final learnedProducts = ref.read(receiptProductNamesProvider);
    final generic = await ref.read(genericProductsProvider.future);
    final mine = ref.read(myProductsProvider);
    if (!mounted) return;
    final lang = Localizations.localeOf(context).languageCode;
    final r = parseReceipt(raw, storeCodes: cat.storesByCode.keys.toSet());
    final myStores = ((profile?['stores'] as List?) ?? const []).cast<String>();
    setState(() {
      nothingFound = r.lines.isEmpty;
      receipt = r.lines.isEmpty ? null : r;
      rows = [
        for (final l in r.lines)
          _Row(
            l,
            matchReceiptProduct(cat, generic, mine, l.name, lang, learned: learned, learnedProducts: learnedProducts),
          ),
      ];
      final merchant = r.storeCode == null ? detectMerchantName(raw) : null;
      otherStore.text = merchant ?? '';
      store = r.storeCode ?? (merchant != null ? _other : (myStores.isNotEmpty ? myStores.first : null));
      final d = r.date;
      date = d != null && !d.isAfter(DateTime.now()) ? d : DateTime.now();
    });
  }

  LinePrice? _price(Catalog cat, _Row row) => row.product == null
      ? null
      : linePrice(
          cat,
          row.line,
          row.product!.asIngredient(cat),
          storeId: store == null || store == _other ? null : cat.storesByCode[store]?.id,
          packageMilliOverride: row.packageOverride,
          defaultPackageMilli: row.product!.kind == 'ingredient' ? null : row.product!.packageMilli,
        );

  Future<void> _save(Catalog cat) async {
    await ensureSharingAsked(context, ref);
    if (!mounted) return;
    final t = AppLocalizations.of(context);
    final items = <ReceiptPriceInput>[
      for (final r in rows)
        if (r.selected && r.product != null)
          if (_price(cat, r) case final p?)
            ReceiptPriceInput(
              receiptName: r.line.name,
              product: r.product!,
              packageMilli: p.packageMilli,
              packageCount: p.packageCount,
              priceGrosze: p.priceGrosze,
              discounted: r.line.discounted,
            ),
    ];
    setState(() => busy = true);
    try {
      final n = await ref
          .read(myPricesProvider.notifier)
          .addFromReceipt(
            items,
            storeCode: store == _other ? null : store,
            storeName: store == _other ? otherStore.text : null,
            observedAt: DateTime.utc(date.year, date.month, date.day, 12),
          );
      final r = receipt;
      if (r != null) {
        final now = ref.read(clockProvider)();
        await ref
            .read(purchasesProvider.notifier)
            .add(
              purchaseFromReceipt(
                r,
                id: 'p${now.microsecondsSinceEpoch}',
                date: date,
                storeCode: store == _other ? null : store,
                storeName: store == _other ? otherStore.text : null,
              ),
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.receiptSaved('$n'))));
      Navigator.of(context).maybePop();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cat = ref.watch(userCatalogProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(t.receiptTitle)),
      body: cat == null
          ? const LoadingState()
          : receipt == null
          ? _start(t)
          : _review(t, cat),
    );
  }

  Widget _start(AppLocalizations t) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      InfoBanner(
        text: remoteOcr != null ? t.receiptHelpServer : t.receiptHelp,
        icon: remoteOcr != null ? Icons.cloud_outlined : Icons.lock_outline,
      ),
      const SizedBox(height: 16),
      if (ocrAvailable) ...[
        PrimaryButton(
          label: t.receiptTakePhoto,
          icon: Icons.photo_camera_outlined,
          loading: busy,
          onPressed: busy ? null : () => _scan(ReceiptImageSource.camera),
        ),
        const SizedBox(height: 8),
        SecondaryButton(
          label: t.receiptFromGallery,
          icon: Icons.photo_library_outlined,
          onPressed: busy ? null : () => _scan(ReceiptImageSource.gallery),
        ),
        const SizedBox(height: 8),
      ] else ...[
        Text(t.receiptNoOcr),
        const SizedBox(height: 8),
      ],
      if (ocrFailed) ...[
        InfoBanner(text: t.receiptOcrFailed, warning: true, icon: Icons.warning_amber_rounded),
        const SizedBox(height: 8),
      ],
      if (!pasting && ocrAvailable)
        TextButton.icon(
          onPressed: () => setState(() => pasting = true),
          icon: const Icon(Icons.content_paste),
          label: Text(t.receiptPasteText),
        )
      else ...[
        TextField(
          key: const Key('receipt-text'),
          controller: text,
          minLines: 6,
          maxLines: 14,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          decoration: InputDecoration(
            labelText: t.receiptPasteText,
            hintText: t.receiptPasteHint,
            border: const OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: t.receiptRecognize,
          icon: Icons.document_scanner_outlined,
          onPressed: () => _parse(text.text),
        ),
      ],
      if (nothingFound) ...[
        const SizedBox(height: 16),
        InfoBanner(text: t.receiptNothingFound, warning: true, icon: Icons.warning_amber_rounded),
      ],
    ],
  );

  Widget _review(AppLocalizations t, Catalog cat) {
    final lang = Localizations.localeOf(context).languageCode;
    final r = receipt!;
    final selected = rows.where((x) => x.selected && x.product != null && _price(cat, x) != null).length;
    final stores = cat.storesByCode.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              InfoBanner(text: t.receiptReviewHelp, warning: true, icon: Icons.fact_check_outlined),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: const Key('receipt-store'),
                      initialValue: store,
                      decoration: InputDecoration(labelText: store == null ? t.receiptStoreUnknown : t.storeLabel),
                      isExpanded: true,
                      items: [
                        for (final s in stores) DropdownMenuItem(value: s.code, child: Text(s.name)),
                        DropdownMenuItem(value: _other, child: Text(t.receiptStoreOther)),
                      ],
                      onChanged: (v) => setState(() => store = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime.now().subtract(const Duration(days: 120)),
                          lastDate: DateTime.now(),
                        );
                        if (d != null) setState(() => date = d);
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(labelText: t.receiptDate),
                        child: Text(DateFormat.yMd(lang).format(date)),
                      ),
                    ),
                  ),
                ],
              ),
              if (store == _other)
                TextField(
                  key: const Key('receipt-store-name'),
                  controller: otherStore,
                  decoration: InputDecoration(labelText: t.receiptStoreName),
                  onChanged: (_) => setState(() {}),
                ),
              const SizedBox(height: 12),
              if (r.totalGrosze != null)
                InfoBanner(
                  text: r.totalMatches
                      ? t.receiptTotalOk(formatPln(r.totalGrosze, locale: lang))
                      : t.receiptTotalMismatch(
                          formatPln(r.linesSumGrosze, locale: lang),
                          formatPln(r.totalGrosze, locale: lang),
                        ),
                  warning: !r.totalMatches,
                  icon: r.totalMatches ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                ),
              const SizedBox(height: 8),
              for (final row in rows) _line(t, cat, row, lang),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: PrimaryButton(
              key: const Key('receipt-save'),
              label: t.receiptSave('$selected'),
              icon: Icons.save_outlined,
              loading: busy,
              onPressed: selected == 0 || store == null || (store == _other && otherStore.text.trim().isEmpty) || busy
                  ? null
                  : () => _save(cat),
            ),
          ),
        ),
      ],
    );
  }

  Widget _line(AppLocalizations t, Catalog cat, _Row row, String lang) {
    final l = row.line;
    final p = _price(cat, row);
    final prod = row.product;
    final ing = prod?.asIngredient(cat);
    final qty = l.weighted ? formatQuantity(l.qtyMilli, 'g', locale: lang) : '${l.qtyMilli ~/ 1000} ×';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: row.selected && ing != null,
              onChanged: ing == null || p == null ? null : (v) => setState(() => row.selected = v ?? false),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.name,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '$qty  ${formatPln(l.paidGrosze, locale: lang)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  if (l.discounted)
                    Text(
                      t.receiptDiscount(formatPln(l.discountGrosze, locale: lang)),
                      style: TextStyle(color: Theme.of(context).colorScheme.tertiary),
                    ),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      ActionChip(
                        avatar: Icon(prod == null ? Icons.search : productIcon(prod.kind), size: 18),
                        label: Text(prod?.title ?? t.receiptChooseProduct),
                        onPressed: () => _pickProduct(row),
                      ),
                      if (ing == null)
                        Text(t.receiptNotAProduct, style: Theme.of(context).textTheme.bodySmall)
                      else if (row.suggested)
                        Text(t.receiptSuggested, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                  if (ing != null && p != null)
                    InkWell(
                      onTap: () => _editPackage(row, ing, p),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: t.receiptPerPackage(
                                  '${p.packageCount}',
                                  formatQuantity(p.packageMilli / 1000, ing.unit, locale: lang),
                                  formatPln(p.priceGrosze, locale: lang),
                                ),
                              ),
                              const TextSpan(text: '  '),
                              const WidgetSpan(child: Icon(Icons.edit_outlined, size: 14)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (p != null && p.guessed)
                    Text(
                      t.receiptSizeGuessed,
                      style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickProduct(_Row row) async {
    final picked = await pickProduct(
      context,
      initialQuery: receiptSearchText(row.line.name),
      contextText: row.line.name,
    );
    if (picked == null) return;
    setState(() {
      row.product = picked;
      row.packageOverride = null;
      row.selected = true;
    });
  }

  Future<void> _editPackage(_Row row, Ingredient ing, LinePrice p) async {
    final t = AppLocalizations.of(context);
    final unitLabel = switch (ing.unit) {
      'g' => 'g',
      'ml' => 'ml',
      _ => formatQuantity(1, 'pcs', locale: Localizations.localeOf(context).languageCode).replaceFirst('1 ', ''),
    };
    final ctrl = TextEditingController(text: '${p.packageMilli ~/ 1000}');
    final value = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.receiptPackageSize),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(suffixText: unitLabel),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(t.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: Text(t.save)),
        ],
      ),
    );
    final milli = value == null ? null : parseMilli(value.trim());
    if (milli != null && milli > 0) setState(() => row.packageOverride = milli);
  }
}
