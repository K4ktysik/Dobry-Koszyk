import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ocr/ocr.dart';
import '../data/providers.dart';
import '../design/badges.dart';
import '../design/states.dart';
import '../engine/catalog.dart';
import '../engine/ledger.dart';
import '../engine/receipt.dart';
import '../l10n/generated/app_localizations.dart';
import 'common.dart';

class ReceiptsScreen extends ConsumerWidget {
  const ReceiptsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final stores = ref.watch(storesProvider);
    final purchases = [...ref.watch(purchasesProvider)]
      ..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    return Scaffold(
      appBar: AppBar(title: Text(t.navReceipts)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        key: const Key('scan-receipt'),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReceiptScanScreen())),
        icon: const Icon(Icons.document_scanner_outlined),
        label: Text(t.scanReceipt),
      ),
      body: purchases.isEmpty
          ? EmptyState(title: t.receiptsEmpty, message: t.receiptsEmptyHelp, icon: Icons.receipt_long_outlined)
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                for (final p in purchases)
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text(stores[p['store']]?.name ?? p['store'] as String),
                    subtitle: Text(
                      '${fmtDate(context, p['date'] as String)} · ${t.itemsCount('${(p['lines'] as List).length}')}',
                    ),
                    trailing: Text(
                      fmtPln(context, p['total_grosze'] as int?),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () => _detail(context, ref, p),
                  ),
              ],
            ),
    );
  }

  Future<void> _detail(BuildContext context, WidgetRef ref, J p) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) {
      final t = AppLocalizations.of(c);
      return SizedBox(
        height: MediaQuery.sizeOf(c).height * 0.7,
        child: ListView(
          children: [
            ListTile(
              title: Text(
                ref.read(storesProvider)[p['store']]?.name ?? p['store'] as String,
                style: Theme.of(c).textTheme.titleLarge,
              ),
              subtitle: Text(fmtDate(c, p['date'] as String)),
              trailing: Text(fmtPln(c, p['total_grosze'] as int?), style: Theme.of(c).textTheme.titleMedium),
            ),
            for (final l in (p['lines'] as List).cast<Map>())
              ListTile(
                dense: true,
                title: Text(l['name'] as String),
                subtitle: Text(
                  '${fmtQty(c, l['qty_milli'] as int, l['per'] as String?)} · ${fmtPln(c, unitPrice(l))}/${l['per'] == 'kg' ? 'kg' : t.pcsShort}',
                ),
                trailing: Text(fmtPln(c, l['paid_grosze'] as int)),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(t.deleteReceipt),
                onPressed: () async {
                  await ref.read(purchasesProvider.notifier).remove(p['id']);
                  if (c.mounted) Navigator.pop(c);
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _Row {
  _Row(this.line, this.product, this.selected, this.toPantry, this.expiresOn);
  final ReceiptLine line;
  Product? product;
  bool selected;
  bool toPantry;
  String? expiresOn;
}

/// Photo (on-device OCR) or pasted text → review every line → purchase + pantry.
class ReceiptScanScreen extends ConsumerStatefulWidget {
  const ReceiptScanScreen({super.key});
  @override
  ConsumerState<ReceiptScanScreen> createState() => _ReceiptScanScreenState();
}

class _ReceiptScanScreenState extends ConsumerState<ReceiptScanScreen> {
  final text = TextEditingController();
  bool busy = false, pasting = false, nothing = false, ocrFailed = false;
  ParsedReceipt? receipt;
  List<_Row> rows = [];
  String? store;
  String? storeName;
  DateTime date = DateTime.now();

  Future<void> _scan(ReceiptImageSource source) async {
    setState(() => busy = true);
    try {
      final lines = await recognizeReceipt(source);
      if (lines != null) _parse(lines.join('\n'));
    } catch (e) {
      debugPrint('OCR failed: $e');
      setState(() => ocrFailed = pasting = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _parse(String raw) {
    final cat = ref.read(catalogProvider);
    final learned = ref.read(receiptNamesProvider).cast<String, String>();
    final r = parseReceipt(raw, storeCodes: {for (final s in chains) s.code});
    final now = ref.read(clockProvider)();
    final d = r.date;
    setState(() {
      nothing = r.lines.isEmpty;
      receipt = r.lines.isEmpty ? null : r;
      date = d != null && !d.isAfter(now) ? d : now;
      rows = [
        for (final l in r.lines)
          () {
            final m = cat?.matchReceipt(l.name, learned: learned);
            final p = m?.product;
            final food = p == null || !{'eating_out', 'household'}.contains(p.category);
            return _Row(l, p, true, food && p != null, expiryFor(p, date));
          }(),
      ];
      final merchant = r.storeCode == null ? detectMerchantName(raw) : null;
      store =
          r.storeCode ?? (merchant != null ? StoreField.other : ref.read(settingsProvider)['last_store'] as String?);
      storeName = merchant;
    });
  }

  Future<void> _save() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      await ref
          .read(actionsProvider)
          .savePurchase(
            storeCode: store == StoreField.other ? null : store,
            storeName: store == StoreField.other ? storeName : null,
            date: date,
            lines: [
              for (final r in rows.where((r) => r.selected))
                PurchaseLine(
                  name: r.product?.title ?? r.line.name,
                  product: r.product,
                  receiptName: r.line.name,
                  qtyMilli: r.line.qtyMilli,
                  per: r.line.weighted ? 'kg' : 'pcs',
                  paidGrosze: r.line.paidGrosze,
                  discounted: r.line.discounted,
                  toPantry: r.toPantry,
                  expiresOn: r.expiresOn,
                ),
            ],
          );
      messenger.showSnackBar(SnackBar(content: Text(t.receiptSaved('${rows.where((r) => r.selected).length}'))));
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.scanReceipt)),
      body: receipt == null ? _start(t) : _review(t),
    );
  }

  Widget _start(AppLocalizations t) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      InfoBanner(text: t.receiptPrivacy, icon: Icons.lock_outline),
      const SizedBox(height: 16),
      if (ocrAvailable) ...[
        FilledButton.icon(
          onPressed: busy ? null : () => _scan(ReceiptImageSource.camera),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(t.takePhoto),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: busy ? null : () => _scan(ReceiptImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(t.fromGallery),
        ),
        if (busy)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
      ] else
        Text(t.ocrUnavailable),
      if (ocrFailed) InfoBanner(text: t.ocrFailed, warning: true, icon: Icons.warning_amber_rounded),
      if (!pasting && ocrAvailable)
        TextButton.icon(
          onPressed: () => setState(() => pasting = true),
          icon: const Icon(Icons.content_paste),
          label: Text(t.pasteText),
        )
      else ...[
        const SizedBox(height: 8),
        TextField(
          key: const Key('receipt-text'),
          controller: text,
          minLines: 6,
          maxLines: 14,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          decoration: InputDecoration(
            labelText: t.pasteText,
            border: const OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(key: const Key('receipt-recognize'), onPressed: () => _parse(text.text), child: Text(t.recognize)),
      ],
      if (nothing) ...[
        const SizedBox(height: 16),
        InfoBanner(text: t.nothingFound, warning: true, icon: Icons.warning_amber_rounded),
      ],
    ],
  );

  Widget _review(AppLocalizations t) {
    final r = receipt!;
    final selected = rows.where((x) => x.selected).length;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              InfoBanner(text: t.reviewHelp, warning: true, icon: Icons.fact_check_outlined),
              const SizedBox(height: 8),
              StoreField(
                value: store,
                newName: storeName,
                onChanged: (c, n) => setState(() {
                  store = c;
                  storeName = n;
                }),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text(t.purchaseDate(fmtDate(context, isoDay(date)))),
                onTap: () async {
                  final now = ref.read(clockProvider)();
                  final d = await showDatePicker(
                    context: context,
                    firstDate: now.subtract(const Duration(days: 365)),
                    lastDate: now,
                    initialDate: date,
                  );
                  if (d != null) setState(() => date = d);
                },
              ),
              if (r.totalGrosze != null)
                InfoBanner(
                  text: r.totalMatches
                      ? t.totalOk(fmtPln(context, r.totalGrosze))
                      : t.totalMismatch(fmtPln(context, r.linesSumGrosze), fmtPln(context, r.totalGrosze)),
                  warning: !r.totalMatches,
                  icon: r.totalMatches ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                ),
              const SizedBox(height: 8),
              for (final row in rows) _line(t, row),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton.icon(
              key: const Key('receipt-save'),
              icon: const Icon(Icons.save_outlined),
              label: Text(t.saveReceipt('$selected')),
              onPressed:
                  selected == 0 ||
                      busy ||
                      store == null ||
                      (store == StoreField.other && (storeName ?? '').trim().isEmpty)
                  ? null
                  : _save,
            ),
          ),
        ),
      ],
    );
  }

  Widget _line(AppLocalizations t, _Row row) {
    final l = row.line;
    final qty = l.weighted ? fmtQty(context, l.qtyMilli, 'kg') : fmtQty(context, l.qtyMilli, 'pcs');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(value: row.selected, onChanged: (v) => setState(() => row.selected = v ?? false)),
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
                        '$qty  ${fmtPln(context, l.paidGrosze)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  if (l.discounted)
                    Text(
                      t.discount(fmtPln(context, l.discountGrosze)),
                      style: TextStyle(color: Theme.of(context).colorScheme.tertiary),
                    ),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ActionChip(
                        avatar: Icon(row.product == null ? Icons.search : Icons.edit_outlined, size: 18),
                        label: Text(row.product?.title ?? t.chooseProduct),
                        onPressed: () async {
                          final p = await pickProduct(
                            context,
                            initialQuery: receiptSearchText(l.name),
                            contextText: l.name,
                          );
                          if (p != null) {
                            setState(() {
                              row.product = p;
                              row.toPantry = !{'eating_out', 'household'}.contains(p.category);
                              row.expiresOn = expiryFor(p, date);
                            });
                          }
                        },
                      ),
                      FilterChip(
                        label: Text(t.toPantry),
                        selected: row.toPantry,
                        onSelected: (v) => setState(() => row.toPantry = v),
                      ),
                      if (row.toPantry)
                        ActionChip(
                          avatar: const Icon(Icons.event, size: 18),
                          label: Text(row.expiresOn == null ? t.noExpiry : fmtDate(context, row.expiresOn!)),
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: context,
                              firstDate: date,
                              lastDate: date.add(const Duration(days: 3650)),
                              initialDate: DateTime.tryParse(row.expiresOn ?? '') ?? date.add(const Duration(days: 7)),
                            );
                            if (d != null) setState(() => row.expiresOn = isoDay(d));
                          },
                        ),
                    ],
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
