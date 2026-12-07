import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skylight/domain/models/planner_models.dart';
import 'package:skylight/ui/core/theme/skylight_theme.dart';
import 'package:skylight/ui/core/widgets/sky_widgets.dart';
import 'package:skylight/ui/features/planner/view_models/planner_view_model.dart';

/// Cosmetic & Traveling Spirit Savings Planner tab.
class PlannerView extends StatelessWidget {
  const PlannerView({super.key, required this.viewModel});

  final PlannerViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final wallet = viewModel.wallet;
        final forecast = viewModel.forecast;
        final items = viewModel.items;
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Savings Planner'),
            actions: [
              TextButton.icon(
                onPressed: () => _showEditWalletDialog(context, viewModel),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Wallet'),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddItemSheet(context, viewModel),
            icon: const Icon(Icons.add),
            label: const Text('Add Goal'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            children: [
              _WalletCard(
                wallet: wallet,
                onEdit: () => _showEditWalletDialog(context, viewModel),
              ),
              const SizedBox(height: 14),
              _ForecastCard(forecast: forecast),
              const SizedBox(height: 20),
              SectionHeader(
                title:
                    'Wishlist (${items.where((i) => !i.isPurchased).length} active)',
                trailing: Text(
                  'Rate: ${wallet.dailyCandleRate} candles/day',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (items.isEmpty)
                SkyCard(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'No cosmetics added yet. Tap "Add Goal" to plan for a Traveling Spirit or event!',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                )
              else
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _WishlistCard(
                      item: item,
                      onToggle: () => viewModel.togglePurchased(item.id),
                      onDelete: () => viewModel.removeItem(item.id),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showEditWalletDialog(
    BuildContext context,
    PlannerViewModel vm,
  ) async {
    final candlesCtrl = TextEditingController(text: '${vm.wallet.candles}');
    final heartsCtrl = TextEditingController(text: '${vm.wallet.hearts}');
    final acCtrl = TextEditingController(text: '${vm.wallet.ascendedCandles}');
    final seasonalCtrl = TextEditingController(
      text: '${vm.wallet.seasonalCandles}',
    );
    final rateCtrl = TextEditingController(
      text: '${vm.wallet.dailyCandleRate}',
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Currency Wallet'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _NumberField(controller: candlesCtrl, label: 'Regular Candles'),
              const SizedBox(height: 10),
              _NumberField(controller: heartsCtrl, label: 'Hearts'),
              const SizedBox(height: 10),
              _NumberField(controller: acCtrl, label: 'Ascended Candles (AC)'),
              const SizedBox(height: 10),
              _NumberField(controller: seasonalCtrl, label: 'Seasonal Candles'),
              const SizedBox(height: 10),
              _NumberField(
                controller: rateCtrl,
                label: 'Average Candles / Day (1–20)',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final next = vm.wallet.copyWith(
                candles: (int.tryParse(candlesCtrl.text) ?? vm.wallet.candles)
                    .clamp(0, 99999),
                hearts: (int.tryParse(heartsCtrl.text) ?? vm.wallet.hearts)
                    .clamp(0, 9999),
                ascendedCandles:
                    (int.tryParse(acCtrl.text) ?? vm.wallet.ascendedCandles)
                        .clamp(0, 9999),
                seasonalCandles:
                    (int.tryParse(seasonalCtrl.text) ??
                            vm.wallet.seasonalCandles)
                        .clamp(0, 9999),
                dailyCandleRate:
                    (int.tryParse(rateCtrl.text) ?? vm.wallet.dailyCandleRate)
                        .clamp(1, 20),
              );
              vm.updateWallet(next);
              Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddItemSheet(
    BuildContext context,
    PlannerViewModel vm,
  ) async {
    final titleCtrl = TextEditingController();
    final candlesCtrl = TextEditingController(text: '70');
    final heartsCtrl = TextEditingController(text: '0');
    final acCtrl = TextEditingController(text: '0');
    String category = 'Traveling Spirit';
    int? deadlineDays = 4;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add Cosmetic / TS Goal',
                  style: Theme.of(ctx).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Item Name',
                    hintText: 'e.g. Dancing Performer Cape',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children:
                      ['Traveling Spirit', 'Days of Event', 'Constellation']
                          .map(
                            (cat) => ChoiceChip(
                              label: Text(cat),
                              selected: category == cat,
                              onSelected: (_) =>
                                  setModalState(() => category = cat),
                            ),
                          )
                          .toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _NumberField(
                        controller: candlesCtrl,
                        label: 'Candles',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _NumberField(
                        controller: heartsCtrl,
                        label: 'Hearts',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _NumberField(controller: acCtrl, label: 'AC'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Deadline', style: Theme.of(ctx).textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('None'),
                      selected: deadlineDays == null,
                      onSelected: (_) =>
                          setModalState(() => deadlineDays = null),
                    ),
                    ChoiceChip(
                      label: const Text('4 days (TS)'),
                      selected: deadlineDays == 4,
                      onSelected: (_) => setModalState(() => deadlineDays = 4),
                    ),
                    ChoiceChip(
                      label: const Text('14 days'),
                      selected: deadlineDays == 14,
                      onSelected: (_) => setModalState(() => deadlineDays = 14),
                    ),
                    ChoiceChip(
                      label: const Text('30 days'),
                      selected: deadlineDays == 30,
                      onSelected: (_) => setModalState(() => deadlineDays = 30),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) return;
                      final deadline = deadlineDays == null
                          ? null
                          : DateTime.now().toUtc().add(
                              Duration(days: deadlineDays!),
                            );
                      vm.addItem(
                        WishlistItem(
                          id: 'item_${DateTime.now().microsecondsSinceEpoch}',
                          title: title,
                          category: category,
                          candlesCost: int.tryParse(candlesCtrl.text) ?? 0,
                          heartsCost: int.tryParse(heartsCtrl.text) ?? 0,
                          ascendedCost: int.tryParse(acCtrl.text) ?? 0,
                          deadlineUtc: deadline,
                        ),
                      );
                      Navigator.of(ctx).pop();
                    },
                    child: const Text('Add to Wishlist'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({required this.wallet, required this.onEdit});

  final CurrencyWallet wallet;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return SkyCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _CurrencyStat(
            label: 'Candles',
            value: '${wallet.candles}',
            color: SkyColors.candleGold,
          ),
          _CurrencyStat(
            label: 'Hearts',
            value: '${wallet.hearts}',
            color: SkyColors.shardRed,
          ),
          _CurrencyStat(
            label: 'Ascended',
            value: '${wallet.ascendedCandles}',
            color: SkyColors.skyCyan,
          ),
          _CurrencyStat(
            label: 'Seasonal',
            value: '${wallet.seasonalCandles}',
            color: SkyColors.meadowGreen,
          ),
        ],
      ),
    );
  }
}

class _CurrencyStat extends StatelessWidget {
  const _CurrencyStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ForecastCard extends StatelessWidget {
  const _ForecastCard({required this.forecast});

  final AffordabilityForecast forecast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, color) = switch (forecast.status) {
      AffordabilityStatus.affordable => ('AFFORDABLE', SkyColors.meadowGreen),
      AffordabilityStatus.onTrack => ('ON TRACK', SkyColors.skyCyan),
      AffordabilityStatus.tight => ('TIGHT SCHEDULE', SkyColors.candleGold),
      AffordabilityStatus.short => ('SHORT OF GOAL', SkyColors.shardRed),
    };

    return SkyCard(
      borderColor: color.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(label: label, color: color),
              const Spacer(),
              Text(
                'Total: ${forecast.totalCandlesCost} candles',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            forecast.summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          if (forecast.missingCandles > 0 ||
              forecast.missingHearts > 0 ||
              forecast.missingAscended > 0) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (forecast.missingCandles > 0)
                  StatusPill(
                    label: '-${forecast.missingCandles} Candles',
                    color: SkyColors.candleGold,
                  ),
                if (forecast.missingHearts > 0)
                  StatusPill(
                    label: '-${forecast.missingHearts} Hearts',
                    color: SkyColors.shardRed,
                  ),
                if (forecast.missingAscended > 0)
                  StatusPill(
                    label: '-${forecast.missingAscended} AC',
                    color: SkyColors.skyCyan,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _WishlistCard extends StatelessWidget {
  const _WishlistCard({
    required this.item,
    required this.onToggle,
    required this.onDelete,
  });

  final WishlistItem item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final costs = <String>[
      if (item.candlesCost > 0) '${item.candlesCost} Candles',
      if (item.heartsCost > 0) '${item.heartsCost} Hearts',
      if (item.ascendedCost > 0) '${item.ascendedCost} AC',
      if (item.seasonalCost > 0) '${item.seasonalCost} Seasonal',
    ].join(' • ');

    final deadlineLabel = item.deadlineUtc != null
        ? ' • Due ${DateFormat('MMM d').format(item.deadlineUtc!.toLocal())}'
        : '';

    return SkyCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Checkbox(value: item.isPurchased, onChanged: (_) => onToggle()),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    decoration: item.isPurchased
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.category}$deadlineLabel',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (costs.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    costs,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove item',
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
    );
  }
}
