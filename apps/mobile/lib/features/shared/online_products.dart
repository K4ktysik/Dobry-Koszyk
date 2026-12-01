import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';

/// "Search brands online": the server asks Open Food Facts (Poland) and returns brand, name, size and fat.
/// Picking a result pre-fills the product editor. Needs internet + the server; offline it simply fails politely.
class OnlineProductsTile extends ConsumerWidget {
  const OnlineProductsTile({super.key, required this.query, required this.onPicked});
  final String query;
  final void Function(Json prefill) onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    if (query.trim().length < 3) return const SizedBox.shrink();
    return ListTile(
      key: const Key('product-online'),
      leading: const Icon(Icons.travel_explore),
      title: Text(t.onlineSearch),
      subtitle: Text(t.onlineSearchHelp),
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        List<Json> items;
        try {
          final res = await ref.read(apiProvider).get<Json>('/products/search', query: {'q': query.trim()});
          items = (res['items'] as List).cast<Json>();
        } catch (_) {
          messenger.showSnackBar(SnackBar(content: Text(t.onlineFailed)));
          return;
        }
        if (!context.mounted) return;
        final lang = Localizations.localeOf(context).languageCode;
        final picked = await showModalBottomSheet<Json>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (c) => SizedBox(
            height: MediaQuery.sizeOf(c).height * 0.7,
            child: items.isEmpty
                ? Center(child: Text(t.onlineNone))
                : ListView(
                    children: [
                      for (final p in items)
                        ListTile(
                          title: Text([p['name'], p['variant']].whereType<String>().join(' ')),
                          subtitle: Text(
                            [
                              if (p['brand'] != null) p['brand'] as String,
                              if (p['package_milli'] != null)
                                formatQuantity((p['package_milli'] as num) / 1000, p['unit'] as String?, locale: lang),
                            ].join(' · '),
                          ),
                          onTap: () => Navigator.pop(c, p),
                        ),
                      const ListTile(dense: true, title: Text('© Open Food Facts contributors (ODbL)')),
                    ],
                  ),
          ),
        );
        if (picked != null) onPicked(picked);
      },
    );
  }
}
