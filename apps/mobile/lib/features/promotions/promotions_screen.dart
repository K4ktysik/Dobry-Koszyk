import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/labels.dart';
import '../../core/money.dart';
import '../../data/providers.dart';
import '../../design/badges.dart';
import '../../design/states.dart';
import '../../l10n/generated/app_localizations.dart';

class PromotionsScreen extends ConsumerWidget {
  const PromotionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final labels = Labels.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final promos = ref.watch(promotionsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.promotionsTitle)),
      body: promos.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(promotionsProvider)),
        data: (r) {
          final items = (r['items'] as List).cast<Json>();
          if (items.isEmpty) return EmptyState(icon: Icons.local_offer_outlined, title: t.emptyPromotions);
          return RefreshIndicator(
            onRefresh: () => ref.refresh(promotionsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final p = items[i];
                final product = p['product'] as Json;
                final eligible = p['eligible'] == true;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(p['store']['name'] as String, style: Theme.of(context).textTheme.labelLarge),
                            const Spacer(),
                            if (p['confidence'] == 'demo') const DemoBadge(),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(product['name'] as String, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            PromotionBadge(label: p['description'] as String? ?? p['kind'] as String, muted: !eligible),
                            if (p['loyalty_program'] != null)
                              PromotionBadge(label: t.requiresCard(p['loyalty_program'] as String), muted: true),
                            if (p['requires_coupon_activation'] == true)
                              PromotionBadge(label: t.requiresCoupon, muted: true),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${t.regularPrice(formatPln(p['regular_price_grosze'] as int, locale: lang))} · '
                          '${t.validUntil(DateFormat.yMd(lang).format(DateTime.parse(p['valid_to'] as String)))}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (!eligible) ...[
                          const SizedBox(height: 6),
                          Text(
                            labels.promoReason(p['ineligible_reason'] as String?),
                            style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
