import 'package:flutter/material.dart';
import 'package:skylight/domain/models/candle_chevron.dart';
import 'package:skylight/ui/core/theme/skylight_theme.dart';
import 'package:skylight/ui/core/widgets/sky_widgets.dart';
import 'package:skylight/ui/features/calculator/view_models/calculator_view_model.dart';

/// Candle & Chevron Calculator tab.
class CalculatorView extends StatelessWidget {
  const CalculatorView({super.key, required this.viewModel});

  final CalculatorViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final status = viewModel.projectedStatus;
        final target = viewModel.targetResult;
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Candle Calculator'),
            actions: [
              TextButton.icon(
                onPressed: viewModel.resetAll,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reset'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _ChevronSummaryCard(status: status, addedWax: viewModel.addedWax),
              const SizedBox(height: 16),
              SkyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Already Forged Today',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${viewModel.startingCandles} candles',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: viewModel.startingCandles.toDouble(),
                      min: 0,
                      max: 20,
                      divisions: 20,
                      label: '${viewModel.startingCandles}',
                      onChanged: (v) => viewModel.setStartingCandles(v.round()),
                    ),
                    const Divider(height: 20),
                    Text(
                      'Daily Target Goal',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [10, 15, 18, 20].map((goal) {
                        final selected = viewModel.targetCandles == goal;
                        return ChoiceChip(
                          label: Text('$goal Candles'),
                          selected: selected,
                          onSelected: (_) => viewModel.setTargetCandles(goal),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    if (target.isAlreadyReached)
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: SkyColors.meadowGreen,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Goal reached! Your planned run hits ${target.targetCandles} candles.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: SkyColors.meadowGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      Text(
                        'Need ${target.additionalWaxNeeded} more wax to reach ${target.targetCandles} candles:',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...target.suggestions.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            children: [
                              Icon(
                                Icons.arrow_right_rounded,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                              Expanded(
                                child: Text(
                                  s,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Add Planned Wax Runs'),
              const SizedBox(height: 10),
              ...viewModel.presets.map((preset) {
                final count = viewModel.countForPreset(preset.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SkyCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                preset.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                preset.subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton.outlined(
                              visualDensity: VisualDensity.compact,
                              onPressed: count > 0
                                  ? () => viewModel.updatePresetCount(
                                      preset.id,
                                      -1,
                                    )
                                  : null,
                              icon: const Icon(Icons.remove, size: 16),
                            ),
                            SizedBox(
                              width: 28,
                              child: Text(
                                '$count',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton.filledTonal(
                              visualDensity: VisualDensity.compact,
                              onPressed: count < preset.maxDailyCount
                                  ? () => viewModel.updatePresetCount(
                                      preset.id,
                                      1,
                                    )
                                  : null,
                              icon: const Icon(Icons.add, size: 16),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _ChevronSummaryCard extends StatelessWidget {
  const _ChevronSummaryCard({required this.status, required this.addedWax});

  final ChevronStatus status;
  final int addedWax;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SkyCard(
      padding: const EdgeInsets.all(18),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [const Color(0xFF232046), const Color(0xFF131B34)]
            : [const Color(0xFFFFF5DF), const Color(0xFFF2EADA)],
      ),
      borderColor: theme.colorScheme.primary.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Projected Daily Total',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${status.forgedCandles}',
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Candles',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: List.generate(3, (index) {
                      final lit = index < status.chevronsRemaining;
                      return Icon(
                        Icons.keyboard_double_arrow_up_rounded,
                        size: 24,
                        color: lit
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.25,
                              ),
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    status.chevronLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: status.progressToNextCandle,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '${status.waxRemainingForNextCandle} wax to candle #${status.forgedCandles + 1}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                '${status.totalWax} wax (+$addedWax)',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
