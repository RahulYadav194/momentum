import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum/features/progress/data/progress_providers.dart';
import 'package:momentum/features/progress/domain/progress_period.dart';

class ProgressPeriodSelector extends ConsumerWidget {
  const ProgressPeriodSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ProgressPeriod selected = ref.watch(progressPeriodProvider);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final ProgressPeriod period in ProgressPeriod.values)
          ChoiceChip(
            key: ValueKey<String>('progress-period-${period.dayCount}'),
            label: Text('${period.dayCount} days'),
            selected: selected == period,
            onSelected: (_) {
              ref.read(progressPeriodProvider.notifier).select(period);
            },
          ),
      ],
    );
  }
}
