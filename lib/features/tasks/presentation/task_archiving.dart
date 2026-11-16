import 'package:flutter/material.dart';

import '../domain/task.dart';
import '../domain/task_repository.dart';

Future<void> confirmAndArchiveTask(
  BuildContext context, {
  required TaskRepository repository,
  required Task task,
}) async {
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: const Text('Archive task?'),
      content: Text(
        '\u201C${task.title}\u201D will be removed from active task views and '
        'retained in your history.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Archive'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;

  try {
    await repository.archive(task.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Task archived')));
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Could not archive task: $error')));
  }
}
