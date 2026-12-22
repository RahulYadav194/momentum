import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:momentum/features/progress/domain/progress_analytics.dart';

class ProgressActivityChart extends StatelessWidget {
  const ProgressActivityChart({super.key, required this.dailyActivity});

  final List<ProgressDailyActivity> dailyActivity;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool hasActivity = dailyActivity.any(
      (ProgressDailyActivity day) => day.completions > 0,
    );

    return Card(
      key: const ValueKey<String>('progress-activity-chart'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Daily activity', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Task completions by local day',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (!hasActivity)
              const _ChartEmptyState()
            else ...<Widget>[
              if (dailyActivity.length > 7) ...<Widget>[
                Text(
                  'Swipe to view each day',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              _DailyBars(dailyActivity: dailyActivity),
            ],
          ],
        ),
      ),
    );
  }
}

class _DailyBars extends StatelessWidget {
  const _DailyBars({required this.dailyActivity});

  final List<ProgressDailyActivity> dailyActivity;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double viewportWidth = constraints.maxWidth;
        final double dayWidth = dailyActivity.length <= 7
            ? viewportWidth / dailyActivity.length
            : 40;
        final double chartWidth = math.max(
          viewportWidth,
          dayWidth * dailyActivity.length,
        );
        final int maximum = dailyActivity.fold<int>(
          1,
          (int value, ProgressDailyActivity day) =>
              math.max(value, day.completions),
        );

        return Semantics(
          container: true,
          explicitChildNodes: true,
          label:
              'Daily task completion chart. Scroll horizontally to inspect '
              'each day and its completion count.',
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              height: 140,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final ProgressDailyActivity day in dailyActivity)
                    _DayBar(day: day, width: dayWidth, maximum: maximum),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.width,
    required this.maximum,
  });

  final ProgressDailyActivity day;
  final double width;
  final int maximum;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double barHeight = day.completions == 0
        ? 2
        : 78 * day.completions / maximum;
    final String countLabel = day.completions == 1
        ? '1 completion'
        : '${day.completions} completions';
    final String dateLabel = MaterialLocalizations.of(
      context,
    ).formatMediumDate(day.date);

    return Semantics(
      label: '$dateLabel, $countLabel',
      child: Tooltip(
        message: '$dateLabel · $countLabel',
        child: ExcludeSemantics(
          child: SizedBox(
            width: width,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                children: <Widget>[
                  SizedBox(
                    height: 20,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${day.completions}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 14,
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: day.completions == 0
                              ? colors.outlineVariant
                              : colors.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${day.date.day}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartEmptyState extends StatelessWidget {
  const _ChartEmptyState();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.insights_outlined,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'No task completions in this period yet.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
