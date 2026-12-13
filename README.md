# Momentum

Momentum is an Android-first, local-first personal productivity app built with
Flutter. It helps people plan when they intend to work, decide what deserves
attention today, recover from missed plans, and reflect on completed work.

The product is designed around steady, recoverable progress: planning should
make the next action clear, missed plans should be easy to address, and task
history should remain understandable over time.

## Implemented functionality

### Task planning

- Create and edit tasks with a title, optional description, priority, Plan Date,
  and Due Date.
- Plan Date and Due Date are independent: Plan Date is when the user intends to
  work; Due Date is the deadline.
- Set Low, Medium, or High priority.
- Browse the active task list, including completed tasks that have not been
  archived.
- Complete and reopen tasks. Repeating the current state is idempotent and
  does not add another history event.
- Task details become immutable after completion and remain locked after
  reopening.
- Archive completed tasks separately from soft-deleting active tasks. Both
  operations retain the task record; archived and soft-deleted tasks are
  excluded from active planning views.

### Today dashboard

- Classify active tasks into planned today, missed plans, overdue, due today,
  suggested high-priority work, upcoming, unscheduled, and completed today.
- Show a daily completion summary.
- Resolve missed plans with the existing **Reschedule**, **Remove Plan Date**,
  and **Keep in Missed Plans** actions.
- Add tasks from the Today quick-add bar.

### Calendar and history

- Navigate a month in a fixed six-row, 42-day calendar grid.
- View planned, due, and missed tasks for the selected date, with Plan Date and
  Due Date shown independently.
- See activity indicators and task history for the selected date.
- Keep history append-only: task creation, planning, date changes, completion,
  reopening, deletion, archiving, and Goal assignment changes are recorded as
  events. Created events include the initial Goal when a task is created from a
  Goal; later Goal changes show their previous and new Goal context. Only
  genuine lifecycle transitions add completion or reopening events.
- Resolve historical event titles from the task's current title, including for
  retained archived and soft-deleted task records. Titles are not snapshotted
  into each event.

### Goals

- Create and edit Goals with a required title and optional description and
  target date.
- Browse Active, Completed, and Archived Goals, and open a Goal details screen.
- View derived task completion progress and pending/completed counts on Goal
  cards and details. Archived and soft-deleted tasks are excluded; retained
  records remain visible separately and do not inflate progress.
- See a neutral upcoming, today, or passed label for a Goal target date.
- Review recent Goal lifecycle and associated-task activity from append-only
  history, with task titles resolved from their current records.
- Create a pending task from an Active Goal, or assign, reassign, or remove a
  Goal from the detailed task form. Quick Add remains unassigned.
- See associated Goal context on task metadata. Archived or completed Goals
  remain visible as context for existing tasks but cannot receive new
  assignments.
- Complete, reopen, archive, and restore Goals. Goal lifecycle actions do not
  change associated task states; confirmation explains that pending tasks stay
  pending when completing a Goal.
- View retained associated tasks for archived Goals in read-only mode.
- Organize pending Goal tasks by Unplanned, Today, Upcoming, and Overdue plan;
  filter by task status or planning category and sort by creation, Plan Date,
  or Due Date. Completed tasks remain in a separate section.

### Appearance and interaction

- Use Material 3 light, dark, or system theme modes; the selection is persisted
  on the device.
- Use semantic labels and accessible controls for task actions, priorities,
  and Calendar dates, with keyboard and touch interaction support.
- Show consistent loading, retry, error, and empty states. Calendar task and
  history data load independently so an error in one does not hide available
  content from the other.

The Progress destination remains a placeholder; broader progress insights are
not implemented.

## Tech stack

| Area | Technology |
| --- | --- |
| SDK | Flutter 3.38.9 (FVM), Dart 3.10.8 |
| State management | Riverpod (`flutter_riverpod` 3.3.2), providers declared manually |
| Navigation | GoRouter 17.2.3 |
| Local database | Drift 2.31.0 on SQLite, with `drift_flutter` |
| SQLite platform support | `sqlite3_flutter_libs` 0.5.42 |
| Theme preferences | `shared_preferences` 2.5.5 |
| IDs | `uuid` 4.6.0 |

The Dart SDK constraint in `pubspec.yaml` is `^3.10.0`. Resolved dependency
versions are recorded in `pubspec.lock`.

## Architecture

The code is organized by feature, with shared infrastructure in `app`, `core`,
and `shared`:

```text
lib/
├── app/                  # App widget, GoRouter, and route definitions
├── core/
│   ├── database/         # Drift database, tables, and migrations
│   └── theme/            # Material 3 themes and persisted theme controller
├── features/
│   ├── calendar/         # Calendar grid, selected-date agenda, and history
│   ├── goals/            # Goal list, details, form, domain, and data
│   ├── progress/         # Placeholder Progress screen
│   ├── settings/         # Appearance settings
│   ├── shell/            # Stateful bottom-navigation shell
│   ├── tasks/
│   │   ├── data/         # DriftTaskRepository and task providers
│   │   ├── domain/       # Task models, history types, repository contract
│   │   └── presentation/ # Task form, tile, quick add, and actions
│   └── today/
│       ├── domain/       # Today task classification
│       └── today_page.dart
└── shared/widgets/       # Shared loading, error, and empty-state UI

test/
├── app/
├── core/
├── features/
├── helpers/
└── shared/
```

`TaskRepository` is the domain-facing persistence contract.
`DriftTaskRepository` implements it with SQLite queries and transactions;
Riverpod providers expose the repository and active-task/history streams to the
screens. Riverpod code generation is not used.

The Drift database schema is currently **version 6**. Incremental migrations
add planning and history support, history indexes, a legacy completion-lock
backfill, the separate `archivedAt` field, Goal records and lifecycle history,
and optional task-to-Goal assignments. Existing tasks migrate without a Goal,
and existing task history is preserved. `deletedAt` remains the soft-deletion
marker. Archive and deletion have distinct meanings and timestamps.

The four bottom-navigation destinations are Today, Tasks, Goals, and Progress.
Calendar is a separate routed screen opened from Today; Settings is routed from
the app shell. Theme preferences are loaded before the first app frame.

## Getting started

### Prerequisites

- Install [FVM](https://fvm.app/) and ensure it is available on your `PATH`.
- For Android development, install an Android SDK and configure a device or
  emulator. Check the setup with `fvm flutter doctor`.

The repository pins Flutter **3.38.9** in `.fvmrc`. From the repository root:

```bash
fvm install
fvm flutter doctor
fvm flutter pub get
fvm flutter run
```

To build a debug Android APK:

```bash
fvm flutter build apk --debug
```

Drift's generated database source is checked in. After changing Drift table or
database definitions, regenerate it with:

```bash
fvm dart run build_runner build --delete-conflicting-outputs
```

## Tests and quality checks

Run the test suite:

```bash
fvm flutter test
```

Run a focused test file:

```bash
fvm flutter test test/features/tasks/task_repository_test.dart
```

Run static analysis and check formatting:

```bash
fvm flutter analyze
fvm dart format --output=none --set-exit-if-changed lib test
```

Build validation for Android:

```bash
fvm flutter build apk --debug
```

## Roadmap

The following are planned and are not implemented functionality:

- Richer progress insights, trends, streaks, and achievements.
- Adaptive reminders and notifications.
- AI-assisted planning.
- Cloud synchronization and backup.

The Progress tab remains a placeholder for future work.

### Reminder evaluation

On Android, check-in evaluation opportunities are submitted as unique,
one-off WorkManager jobs for a rolling two-local-date horizon. WorkManager is
best-effort: execution can be delayed by Android battery and scheduling
policies, and force-stopping the app prevents background work until the user
opens it again. Opening or resuming Momentum reconciles the pending work.
When an eligible decision is persisted, foreground or background evaluation
can submit a generic notification through the notification delivery service.
A separate debug-only WorkManager diagnostic verifies headless notification
submission; it does not prove that the natural reminder pipeline succeeds.
WorkManager does not guarantee delivery at the configured wall-clock time or
within the 15-minute eligibility interval.
