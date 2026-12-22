# Momentum Phase 8 Handover

This document is the continuation checkpoint for reminder notification content,
execution observability, and the approved catch-up stabilization. It supplements,
rather than replacing, the historical Phase 7 handover and QA records.

## Immediate next task

The next agent must begin with a read-only review of the current implementation
and live Git state. Do not implement another change until natural physical-device
execution evidence has been reviewed.

Wait for each next configured reminder opportunity and inspect:

1. Diagnostic events for `momentum.reminder.<local-date>.<window-id>`.
2. WorkManager `WorkSpec` state and run-attempt count.
3. Actual worker-start timestamp.
4. Dependency initialization.
5. Eligibility result and explicit reason.
6. Attempt reservation status.
7. Notification content provider and category metadata.
8. Platform submission and acceptance.
9. Final worker result and elapsed duration.

The goal is to distinguish a job that was never scheduled, a job Android did not
execute, a worker that started after expiry, a legitimate application skip,
attempt-reservation failure, notification-submission failure, and platform
acceptance. If a worker never starts, rely on Android JobScheduler and
WorkManager evidence because worker diagnostics cannot exist for an execution
that never reached the worker.

Do not trigger artificial reminder jobs or alter device settings merely to
manufacture a result.

## Live repository state

Verified for this handover:

- Working branch: `feature/alarmmanager-reminders`
- HEAD: `1c4b94236db4db09773a4993f722e1ddb9566258`
- HEAD subject: `checkpoint: phase 7 notifications before alarmmanager migration`
- Current Drift source schema: **13**

Preserve every existing tracked and untracked change. Live tracked modifications
include Phase 7 handover/QA edits and source/test files for the reminder
eligibility, catch-up, delivery, persistence, and diagnostics work. Untracked
work includes `.vscode/`, Phase 8 documentation, the diagnostic table/store and
content/diagnostic implementation, and focused tests.

The protected [`test/app/theme_behavior_test.dart`](../test/app/theme_behavior_test.dart)
is modified. Never edit, format, stage, restore, or commit it.
Do not touch unrelated `.vscode/` files.

## Stabilization validation

The configured FVM toolchain is Flutter 3.38.9 / Dart 3.10.8, satisfying the
project's Dart `^3.10.0` constraint. `fvm flutter pub get` and Drift
`build_runner` generation completed successfully; a subsequent generation
confirmed the generated database remains aligned with schema v13.

Latest automated results for this worktree:

| Validation | Result |
|---|---|
| Focused task/reminder eligibility, catch-up, worker, and delivery tests | 105 passed |
| Complete reminder test directory | 177 passed |
| Database and migration tests | 25 passed |
| Full `fvm flutter test --reporter failures-only` suite | 426 passed |
| `fvm flutter analyze` | No issues found |
| Changed Dart-file format check | 44 files checked, 0 changed; protected theme test excluded |
| `git diff --check` | Passed |
| `fvm flutter build apk --debug` | Passed; `build\\app\\outputs\\flutter-apk\\app-debug.apk` |

The merged debug manifest was inspected without installing the APK. It includes
`POST_NOTIFICATIONS` and WorkManager's job service/initializer; it does not add
exact-alarm permissions or AlarmManager scheduling. These automated results do
not validate natural reminder delivery, visibility, or timing on a physical
device. Physical-device validation of catch-up, coalescing, and the final
natural-delivery path remains outstanding.

## Phase 7 reminder architecture

WorkManager remains the scheduling mechanism. AlarmManager migration is
deferred. WorkManager is best-effort and does not provide an exact-minute
guarantee.

Four default reminder windows remain:

| Local time | Window ID |
|---|---|
| 09:00 | `morning_overview` |
| 14:00 | `afternoon_progress` |
| 18:00 | `evening_progress` |
| 22:00 | `day_wrap_up` |

Global reminders default OFF and require explicit opt-in. Quiet hours default
to 23:00–08:00. The original opportunity/grace window remains 15 minutes.
Approved catch-up and active-task eligibility changes are documented below;
local-date, timezone, DST, atomic-delivery, and ambiguous-outcome safeguards
remain in force.

Platform acceptance is a platform submission result, not evidence that the user
saw or read a notification.

## Phase 8.1 notification content architecture

Deterministic content is implemented at:

- [`reminder_notification_content.dart`](../lib/features/reminders/application/reminder_notification_content.dart)
- [`reminder_evaluation_coordinator.dart`](../lib/features/reminders/application/reminder_evaluation_coordinator.dart)
- [`reminder_notification_delivery_service.dart`](../lib/features/reminders/application/reminder_notification_delivery_service.dart)
- [`reminder_notification_providers.dart`](../lib/features/reminders/data/reminder_notification_providers.dart)
- [`device_background_reminder_dependencies.dart`](../lib/features/reminders/data/device_background_reminder_dependencies.dart)

`ReminderNotificationContext` contains window ID, local date, authoritative
same-day pending task count, and creation time.
`ReminderNotificationContent` contains title, body, category, source identifier,
and optional template identifier.
`ReminderNotificationContentProvider` is the provider interface.
`RuleBasedReminderNotificationContentProvider` is the deterministic implementation.

The provider uses the authoritative eligibility decision and generates
window-specific singular/plural task-count content. Qualifying pending tasks
are not archived/deleted and are unplanned or planned for today/earlier;
future-planned tasks are excluded. Task titles and descriptions are not passed
to it or stored in diagnostic content records.

The rule-based provider remains the fallback and deterministic dependency for
foreground and background delivery.

## Execution observability

The implementation spans:

- [`reminder_execution_diagnostics.dart`](../lib/features/reminders/application/reminder_execution_diagnostics.dart)
- [`reminder_background_worker.dart`](../lib/features/reminders/application/reminder_background_worker.dart)
- [`drift_reminder_execution_diagnostic_store.dart`](../lib/features/reminders/data/drift_reminder_execution_diagnostic_store.dart)
- [`reminder_execution_events.dart`](../lib/core/database/tables/reminder_execution_events.dart)
- [`app_database.dart`](../lib/core/database/app_database.dart)
- [`app_database.g.dart`](../lib/core/database/app_database.g.dart)

Drift schema version is 13. Events are UTC-timestamped and structured. The shared
opportunity correlation key is
`momentum.reminder.<local-date>.<window-id>`. Each execution also has a unique
execution identifier.

The worker records entry, dependency initialization, target validation,
eligibility decisions and reason codes, attempt reservation start/result,
content provider/category, original schedule/expiry and catch-up deadline,
platform submission and acceptance/failure, and the final worker result with
elapsed duration.

Retrieve events in foreground code through:

`reminderExecutionDiagnosticStoreProvider.getForOpportunity(...)`

Retention is 500 events and 30 days. The event fields are allowlisted and
non-sensitive. Task titles, descriptions, notification body text, and task
records are not stored. Diagnostic database failures are logged and do not block
reminder delivery.

## December 19 real-device findings

Device: OnePlus CPH2613, Android 16/API 36, Asia/Kolkata,
`com.rahulyadav.momentum`.

- **09:00 `morning_overview`:** no notification was received. A target had been
  prepared on December 18, but no matching WorkSpec remained in the inspected
  database. No durable attempt or eligibility record existed. Android recorded
  an Oplus system-process kill around 09:00:24. Whether that kill affected
  execution is unknown. Global settings were updated at 10:57, so the setting
  state at 09:00 is unknown. Root cause remains unknown.
- **14:00 `afternoon_progress`:** no notification was received. The WorkSpec
  existed and was enqueued at 10:57:30.209 with a calculated due time of
  13:59:59.209. WorkManager reported SUCCESS with one run attempt. No durable
  attempt reservation or eligibility-ledger record existed. The strongest
  hypothesis is that it executed after the 14:15 expiry and exited before
  reservation, but actual worker-start time is unavailable and root cause is
  unconfirmed.
- **18:00 `evening_progress`:** the user received the notification. The
  displayed count was two and matched the user's task records. Eligibility
  evaluated at 18:02:03.364, attempt claimed at 18:02:04.106, and platform
  acceptance recorded at 18:02:04.217. WorkManager succeeded and screenshot
  evidence was supplied.
- **22:00 `day_wrap_up`:** the user confirmed the exact content:
  Title `A quick Momentum check-in`; body
  `You have 2 tasks left. Review them and plan tomorrow`.

Do not claim that the 22:00 notification came from the newly instrumented build
without installed-build identity and matching execution evidence.

The user has now confirmed installing the latest debug build containing execution
observability. This is installation evidence, not natural delivery validation.

## Verification state

### Latest execution-observability implementation

The implementation report recorded:

- Reminder and database tests passed.
- Full `fvm flutter test` passed.
- `fvm flutter analyze` reported no issues.
- Dart formatting check passed.
- `git diff --check` passed.
- `fvm flutter build apk --debug` succeeded.

Cross-check performed during this handover:

- The targeted reminder/database test set passed: 183 tests.
- The full Flutter suite passed: 406 tests.
- `fvm flutter analyze` reported no issues.
- `git diff --check` passed with only the existing generated-file line-ending
  warning.

The 406 full-suite count and 183 targeted count are handover-check results;
they must not be combined or substituted for the implementation report's
earlier counts.

### Earlier Phase 8.1 content implementation

Separate historical verification reported:

- 151 reminder tests passed.
- 397 full Flutter tests passed.
- Analysis and formatting passed.
- Android debug build succeeded.

Keep these counts distinct from later execution-observability verification.

## Future roadmap

1. Validate the approved catch-up behavior on natural device executions.
2. Investigate and fix only evidence-backed WorkManager reliability defects.
3. Improve deterministic notification content where useful.
4. Introduce task-aware AI notification architecture.
5. Introduce a separate encouragement/motivational message provider.
6. Introduce user-controlled notification preferences and personalisation.
7. Build the production cloud backend and AI integration.
8. Complete security, privacy, reliability, monitoring, and production
   hardening before portfolio publication.

Do not prematurely implement these milestones.

Future AI examples may include:

- "Hey Rahul, your Physics revision is still pending."
- "Homework pending dude."
- "You're on a generational run, PAL. Keep going."

AI must use only real permitted task context, must not invent task names or
deadlines, and must never modify tasks or plans without explicit approval.
The deterministic rule-based provider remains the dependable fallback when AI
is unavailable or disabled.

## Approved reminder-reliability update

The physical-device investigation found a real late-execution miss:
`afternoon_progress` entered its worker at 14:20:43 and 14:20:46 on
2026-12-22, after the original 14:15 expiry. Both executions initialized
dependencies and validated the target, but reservation rejected the expired
opportunity before eligibility or submission. WorkManager SUCCESS was not
delivery evidence. The retained WorkSpec was unavailable, so its native run
attempt count and the cause of the delay remain unknown. See the Phase 7
handover and device-QA record for the full evidence and limits.

The user approved:

- Active eligibility: pending, non-archived, non-deleted tasks that are
  unplanned or planned for today/earlier; future-planned tasks do not qualify.
- Catch-up: up to six hours from original scheduled time, same local date,
  capped by quiet-hours start; missed windows are coalesced under durable
  atomic ownership.
- Current task/preference/quiet-hours/date/capability revalidation before
  submission; no blind retry after an ambiguous platform submission.
- Keep WorkManager; do not add exact alarms, foreground services, or battery
  exemptions.

Implementation has been made in the current worktree, but the updated build
still requires natural physical-device validation. Unit/database tests do not
establish Android delivery guarantees or notification visibility.

## Collaboration and repository rules

- Verify the current working branch before any work.
- Do not push to `main`.
- Do not merge the feature branch without authorization.
- Do not commit or push unless explicitly authorized.
- Preserve all existing uncommitted work.
- Never edit, format, stage, restore, or commit
  [`test/app/theme_behavior_test.dart`](../test/app/theme_behavior_test.dart).
- Do not touch unrelated `.vscode/` files.
- Preserve existing Phase 7 documentation edits.
- Do not reset app data or reinstall the app during normal QA.
- The catch-up and eligibility change above was explicitly approved after
  physical-device evidence; do not broaden it without another policy decision.
- Do not migrate to AlarmManager merely because a notification was missed.
- Keep original opportunity identity/expiry immutable; use only the separately
  persisted approved catch-up deadline.
- WorkManager remains baseline; keep it best-effort.

## Handover completion checklist

Before closing any later implementation task:

- Run `git diff --check`.
- Review the documentation/source diff.
- Keep source, test, and configuration files unchanged by handover-only work.
- Confirm no commit or push occurred.
- Confirm protected test and `.vscode/` remain untouched.
- Confirm all source links point to the current files.
