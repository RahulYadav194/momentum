import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../shared/widgets/async_state.dart';
import '../../shared/widgets/empty_state.dart';
import '../tasks/data/task_providers.dart';
import 'data/goal_providers.dart';
import 'domain/goal.dart';
import 'domain/goal_progress.dart';
import 'domain/goal_repository.dart';
import 'presentation/goal_form_sheet.dart';
import 'presentation/goal_target_date_label.dart';

enum _GoalFilter { active, completed, archived }

/// The tab holding the user's longer-term objectives.
class GoalsPage extends ConsumerStatefulWidget {
  const GoalsPage({super.key});

  @override
  ConsumerState<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends ConsumerState<GoalsPage> {
  _GoalFilter _filter = _GoalFilter.active;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<Goal>> goalsAsync = ref.watch(goalListProvider);

    return Scaffold(
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SegmentedButton<_GoalFilter>(
              segments: const <ButtonSegment<_GoalFilter>>[
                ButtonSegment<_GoalFilter>(
                  value: _GoalFilter.active,
                  label: Text('Active'),
                ),
                ButtonSegment<_GoalFilter>(
                  value: _GoalFilter.completed,
                  label: Text('Completed'),
                ),
                ButtonSegment<_GoalFilter>(
                  value: _GoalFilter.archived,
                  label: Text('Archived'),
                ),
              ],
              selected: <_GoalFilter>{_filter},
              onSelectionChanged: (Set<_GoalFilter> selection) {
                setState(() => _filter = selection.first);
              },
            ),
          ),
          Expanded(
            child: goalsAsync.when(
              loading: () => const Center(
                child: AsyncLoadingState(message: 'Loading goals'),
              ),
              error: (Object error, StackTrace stackTrace) => Center(
                child: AsyncErrorState(
                  message: 'Could not load goals. Please try again.',
                  retryLabel: 'Retry goals',
                  onRetry: () => ref.invalidate(goalListProvider),
                ),
              ),
              data: (List<Goal> goals) => _buildGoalList(context, goals),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createGoal,
        tooltip: 'Create a Goal',
        icon: const Icon(Icons.add),
        label: const Text('New Goal'),
      ),
    );
  }

  Widget _buildGoalList(BuildContext context, List<Goal> goals) {
    final List<Goal> filteredGoals = goals.where((Goal goal) {
      return switch (_filter) {
        _GoalFilter.active => goal.isActive,
        _GoalFilter.completed => goal.isCompleted && !goal.isArchived,
        _GoalFilter.archived => goal.isArchived,
      };
    }).toList();

    if (filteredGoals.isEmpty) {
      final (IconData icon, String title, String message) = switch (_filter) {
        _GoalFilter.active => (
          Icons.flag_outlined,
          'No active goals',
          'Create a Goal to give your everyday tasks a longer-term direction.',
        ),
        _GoalFilter.completed => (
          Icons.flag,
          'No completed goals',
          'Goals you complete will appear here.',
        ),
        _GoalFilter.archived => (
          Icons.inventory_2_outlined,
          'No archived goals',
          'Archived Goals remain available here for reference.',
        ),
      };

      return EmptyState(icon: icon, title: title, message: message);
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: filteredGoals.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int index) {
        final Goal goal = filteredGoals[index];
        return _GoalListCard(
          goal: goal,
          onTap: () => context.push(AppRoutes.goalDetailsPath(goal.id)),
        );
      },
    );
  }

  Future<void> _createGoal() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => GoalFormSheet(
        onSave:
            ({
              required String title,
              String? description,
              DateTime? targetDate,
            }) async {
              final GoalRepository repository = ref.read(
                goalRepositoryProvider,
              );
              await repository.create(
                GoalDraft(
                  title: title,
                  description: description,
                  targetDate: targetDate,
                ),
              );
            },
      ),
    );
  }
}

class _GoalListCard extends ConsumerWidget {
  const _GoalListCard({required this.goal, required this.onTap});

  final Goal goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<GoalProgress>? progressAsync = goal.isArchived
        ? null
        : ref.watch(goalProgressProvider(goal.id));
    final List<Widget> details = <Widget>[];
    if (goal.description != null) {
      details.add(Text(goal.description!));
    }
    if (goal.targetDate != null) {
      details.add(GoalTargetDateLabel(targetDate: goal.targetDate!));
    }
    if (goal.isArchived) {
      details.add(const Text('Archived'));
    } else if (goal.isCompleted) {
      details.add(const Text('Completed'));
    }

    return Card(
      child: ListTile(
        leading: Icon(
          goal.isArchived ? Icons.inventory_2_outlined : Icons.flag_outlined,
        ),
        title: Text(goal.title),
        subtitle: details.isEmpty && progressAsync == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (details.isNotEmpty)
                      Wrap(spacing: 8, runSpacing: 4, children: details),
                    if (progressAsync != null) ...<Widget>[
                      if (details.isNotEmpty) const SizedBox(height: 8),
                      _GoalCardProgress(
                        goalId: goal.id,
                        goalTitle: goal.title,
                        progressAsync: progressAsync,
                        onRetry: () => ref.invalidate(taskListProvider),
                      ),
                    ],
                    if (goal.isArchived)
                      const Text('Progress is not shown for archived Goals.'),
                  ],
                ),
              ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _GoalCardProgress extends StatelessWidget {
  const _GoalCardProgress({
    required this.goalId,
    required this.goalTitle,
    required this.progressAsync,
    required this.onRetry,
  });

  final String goalId;
  final String goalTitle;
  final AsyncValue<GoalProgress> progressAsync;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return progressAsync.when(
      loading: () =>
          Text('Loading task progress', style: theme.textTheme.bodySmall),
      error: (Object error, StackTrace stackTrace) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Task progress unavailable',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
          Semantics(
            key: ValueKey<String>('goal-progress-retry-$goalId'),
            label: 'Retry task progress for $goalTitle',
            button: true,
            onTap: onRetry,
            child: ExcludeSemantics(
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ),
          ),
        ],
      ),
      data: (GoalProgress progress) {
        if (progress.isEmpty) {
          return Text(
            'No eligible tasks yet',
            style: theme.textTheme.bodySmall,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${progress.completedTasks} of ${progress.totalTasks} tasks completed',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: progress.completionRatio),
          ],
        );
      },
    );
  }
}
