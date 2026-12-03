import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/async_state.dart';
import '../../shared/widgets/empty_state.dart';
import 'data/task_providers.dart';
import 'domain/task.dart';
import 'domain/task_repository.dart';
import 'presentation/quick_add_bar.dart';
import 'presentation/task_archiving.dart';
import 'presentation/task_deletion.dart';
import 'presentation/task_form_sheet.dart';
import 'presentation/task_tile.dart';

/// The tab holding every task the user captured.
class TasksPage extends ConsumerWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<Task>> tasksAsync = ref.watch(taskListProvider);

    return Scaffold(
      body: tasksAsync.when(
        loading: () =>
            const Center(child: AsyncLoadingState(message: 'Loading tasks')),
        error: (Object error, StackTrace stack) => Center(
          child: AsyncErrorState(
            message: 'Could not load tasks. Please try again.',
            retryLabel: 'Retry tasks',
            onRetry: () => ref.invalidate(taskListProvider),
          ),
        ),
        data: (List<Task> tasks) {
          if (tasks.isEmpty) {
            return const EmptyState(
              icon: Icons.checklist_outlined,
              title: 'No active tasks',
              message: 'Your active list is clear. Add a task to get started.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: tasks.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (BuildContext context, int index) {
              final Task task = tasks[index];
              return TaskTile(
                task: task,
                onToggle: (bool completed) =>
                    _toggleTask(context, ref, task, completed),
                onReopen: () => _toggleTask(context, ref, task, false),
                onTap: () => _editTask(context, ref, task),
                onDelete: () => task.isCompleted
                    ? confirmAndArchiveTask(
                        context,
                        repository: ref.read(taskRepositoryProvider),
                        task: task,
                      )
                    : confirmAndDeleteTask(
                        context,
                        repository: ref.read(taskRepositoryProvider),
                        task: task,
                      ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: const QuickAddBar(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createTask(context, ref),
        tooltip: 'New task with details',
        child: const Icon(Icons.edit_note),
      ),
    );
  }

  Future<void> _createTask(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => TaskFormSheet(
        onSave:
            ({
              required String title,
              String? description,
              required TaskPriority priority,
              DateTime? dueDate,
              DateTime? plannedDate,
              String? goalId,
            }) async {
              final TaskRepository repository = ref.read(
                taskRepositoryProvider,
              );
              await repository.create(
                TaskDraft(
                  title: title,
                  description: description,
                  priority: priority,
                  dueDate: dueDate,
                  plannedDate: plannedDate,
                  goalId: goalId,
                ),
              );
            },
      ),
    );
  }

  Future<void> _editTask(BuildContext context, WidgetRef ref, Task task) async {
    if (task.areDetailsLocked) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => TaskFormSheet(
        initialTask: task,
        onSave:
            ({
              required String title,
              String? description,
              required TaskPriority priority,
              DateTime? dueDate,
              DateTime? plannedDate,
              String? goalId,
            }) async {
              final TaskRepository repository = ref.read(
                taskRepositoryProvider,
              );
              await repository.update(
                task.id,
                TaskUpdate(
                  title: title,
                  description: description,
                  clearDescription: description == null,
                  priority: priority,
                  dueDate: dueDate,
                  clearDueDate: dueDate == null && task.dueDate != null,
                  plannedDate: plannedDate,
                  clearPlannedDate:
                      plannedDate == null && task.plannedDate != null,
                  goalId: goalId,
                  clearGoalId: goalId == null && task.goalId != null,
                ),
              );
            },
      ),
    );
  }

  Future<void> _toggleTask(
    BuildContext context,
    WidgetRef ref,
    Task task,
    bool completed,
  ) async {
    try {
      final TaskRepository repository = ref.read(taskRepositoryProvider);
      if (completed) {
        await repository.complete(task.id);
      } else {
        await repository.reopen(task.id);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update task: $error')),
        );
      }
    }
  }
}
