# Momentum Phase 7 Handover

This handover reflects the source and audit evidence reviewed for the approved catch-up stabilization. It is not a Phase 7 acceptance or release approval.
For the latest execution-observability implementation and next-agent instructions, also read [`PHASE_8_HANDOVER.md`](./PHASE_8_HANDOVER.md).

## Project overview

Momentum is a local-first task and goal planning app. Its direction is to adapt to how people work, rather than requiring a specific planned time for every task. **Do not add a Planned Time field.** Plan Date is the intended working day; Due Date remains an independent deadline.

The project uses a feature-first Flutter structure:

- `lib/core/` contains shared database and theme infrastructure.
- `lib/features/tasks/` owns task models, repositories, history, and task UI.
- `lib/features/goals/` owns Goals and their lifecycle/history.
- `lib/features/calendar/` and `lib/features/today/` provide planning and daily-work surfaces.
- `lib/features/reminders/` contains reminder decisions, persistence, lifecycle evaluation, Android capability UX, notification delivery, diagnostics, and WorkManager integration.
- `lib/features/settings/` currently exposes global reminder opt-in and notification status, along with appearance settings.

Technology and toolchain verified in the checkout:

- Flutter **3.38.9**, Dart **3.10.8**; `.fvmrc` pins Flutter 3.38.9.
- Flutter/Dart, Riverpod, Drift over SQLite, and local `SharedPreferences`.
- Reminder packages in `pubspec.yaml`: `timezone: ^0.11.2`, `flutter_timezone: ^5.1.1`, `flutter_local_notifications: 22.3.3`, and `workmanager: 0.10.10`.
- Android Gradle configuration targets Java 17. Android SDK values follow the Flutter Gradle plugin.

Use FVM for all Flutter and Dart commands:

```powershell
fvm flutter pub get
fvm flutter test
fvm flutter analyze
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter build apk --debug
```

For generated Drift code when a future schema change genuinely requires it:

```powershell
fvm dart run build_runner build --delete-conflicting-outputs
```

The README remains useful for product and development context, but its schema-version statement is stale: it refers to v6, while the current source declares Drift schema v13. Do not use the README statement as current schema evidence.

## Milestone status and evidence

“Implemented” below means present in the current source or committed history. It does not imply formal approval. No repository release record or explicit formal approval for Phase 7 was found.

| Milestone | Current evidence | Test/review/approval status |
|---|---|---|
| Phases 1–4.2 | Git history includes the app foundation, task management, dashboard/calendar, task history, reliability, accessibility, and data-integrity work. | Committed on the current base branch. Per-phase test counts and formal approvals were not verified in this handover. |
| Phase 5 — Goals | Goal domain, persistence, history, task assignment, and integration are present in the base history and source. | Implemented; no separate approval record verified here. |
| Phase 6 — device QA | A Phase 6 device-QA milestone is referenced in the project history. No physical-device log or signed QA record was found in the repository. | Physical completion is **not independently verified**; do not claim device tests passed without evidence. |
| Phase 7.0 — architecture readiness | The readiness audit and product decisions are recorded in prior session context; no standalone audit report exists in the repository yet. | Audit was performed; formal approval is not established by the available record. |
| Phase 7.1 — decision engine | Domain decision engine and focused tests are present. | Implemented and tested in the project suite; no separate formal review/approval record verified. |
| Phase 7.2 — preferences/state | Reminder preferences, per-window settings, repository, and tests are present. | Implemented and tested; no separate formal approval record verified. |
| Phase 7.3 — persistence foundation | Reminder preferences, windows, decision ledger, durable opportunity state, and execution diagnostics are backed by Drift. | Migrations through schema v13 and repository/migration tests are present. |
| Phase 7.4 — evaluation coordinator | Coordinator, lifecycle handling, decision persistence, and tests are present. | Implemented and tested; no separate formal approval record verified. |
| Phase 7.5.1 — Android toolchain | Android plugin/Gradle integration and reminder dependencies are present. | The debug APK built successfully during stabilization; no separate formal approval record verified. |
| Phase 7.5.2 — permission UX/channels | Settings opt-in, permission/capability checks, system-settings link, and Android channel initialization are present. | Service/settings tests exist; no separate formal approval record verified. |
| Phase 7.5.3 — WorkManager background evaluation | Scheduler, worker entry point, isolated background dependencies, durable execution attempts, and tests are present. | Two natural WorkManager executions on 2026-12-13 are recorded as `SUCCEEDED` with one run attempt each: `afternoon_progress` and `day_wrap_up`. Broader device reliability testing and final review remain outstanding. |
| Phase 7.5.4 — notification delivery | Persisted eligible decisions are revalidated, capability-checked, atomically claimed, and submitted through `flutter_local_notifications`; ambiguous submission is not blindly retried. | Two natural deliveries have ledger platform-acceptance evidence. The afternoon notification was independently confirmed visible by the user; Android recorded the day-wrap notification as enqueued, alerted, visible, and clicked. Repeated delivery reliability testing and release acceptance remain outstanding. |
| Phase 7.5.5 — background integration and diagnostics | Foreground and WorkManager paths use the delivery service. A debug-only WorkManager diagnostic worker exercises headless notification submission without reminder eligibility/ledger evaluation. | Plugin registration passed on an emulator. A physical-device background notification smoke test was reported PASS; it does not establish natural reminder acceptance. |
| Phase 7.6/7.7 — acceptance and release review | Regression, device QA, and review records are maintained in [Phase 7 Device QA](./PHASE_7_DEVICE_QA.md). | Two successful natural deliveries are recorded; broader reliability testing and final release review remain incomplete. |

The 2026-12-13 audit ran **137 reminder tests** successfully; analyzer, formatter check, and diff check passed; the debug APK built; and the Android plugin-registration instrumentation test passed on a Pixel 5 emulator. Separately, two natural OnePlus deliveries are recorded in [Phase 7 Device QA](./PHASE_7_DEVICE_QA.md); repeated reliability and release approval remain outstanding.

## Current reminder implementation

### Execution flow

1. `lib/main.dart` initializes WorkManager on Android before building the widget tree.
2. `ReminderEvaluationLifecycleListener` starts/resumes foreground evaluation and reconciles background work after lifecycle or preference changes.
3. `ReminderEvaluationCoordinator` resolves local date/time, reads settings/tasks, applies eligibility and quiet-hour rules, and atomically claims a ledger key before persisting a decision.
4. `ReminderWorkScheduler` plans one-off opportunities over a bounded two-local-date horizon. Work identity is local date plus stable window ID (`momentum.reminder.<date>.<window>`); input also carries the scheduled start and original expiry in UTC milliseconds.
5. `reminderWorkCallbackDispatcher` is a top-level VM entry point. The worker opens its own dependencies/database connection, reserves a durable attempt, evaluates only its target, and reconciles future work.
6. When a persisted decision is eligible and ready, both the foreground lifecycle path and WorkManager worker can invoke `ReminderNotificationDeliveryService`. It revalidates the opportunity and capability, claims delivery atomically, and calls the notification service with generic content. Platform submission acceptance is recorded separately from proof of user visibility.
7. `PluginReminderNotificationAdapter` initializes `flutter_local_notifications`, ensures the `momentum_check_ins` channel exists, checks runtime permission plus app/channel availability, and invokes `show()`. The native capability bridge is a `FlutterPlugin`, included in the generated plugin registrant rather than depending on `MainActivity`; it is available to automatically registered headless engines.
8. A separate debug-only `ReminderNotificationDiagnosticWorker` uses the background dependency initializer and notification service/capability/plugin/channel to submit a generic smoke-test notification. It bypasses natural reminder scheduling, eligibility, durable reminder reservation, and the delivery ledger. Its reported physical-device PASS remains distinct from the naturally scheduled OnePlus delivery recorded in [Phase 7 Device QA](./PHASE_7_DEVICE_QA.md).

### Important boundaries and files

- Decision logic: [`reminder_decision_engine.dart`](../lib/features/reminders/domain/reminder_decision_engine.dart)
- Coordinator and lifecycle: [`reminder_evaluation_coordinator.dart`](../lib/features/reminders/application/reminder_evaluation_coordinator.dart), [`reminder_evaluation_lifecycle_controller.dart`](../lib/features/reminders/application/reminder_evaluation_lifecycle_controller.dart), and [`reminder_evaluation_lifecycle_listener.dart`](../lib/features/reminders/presentation/reminder_evaluation_lifecycle_listener.dart)
- Work planning and execution: [`reminder_work_scheduler.dart`](../lib/features/reminders/application/reminder_work_scheduler.dart), [`reminder_work_entrypoint.dart`](../lib/features/reminders/application/reminder_work_entrypoint.dart), [`reminder_background_worker.dart`](../lib/features/reminders/application/reminder_background_worker.dart), and [`workmanager_reminder_adapter.dart`](../lib/features/reminders/data/workmanager_reminder_adapter.dart)
- Delivery and diagnostics: [`reminder_notification_delivery_service.dart`](../lib/features/reminders/application/reminder_notification_delivery_service.dart), [`reminder_notification_diagnostic_worker.dart`](../lib/features/reminders/application/reminder_notification_diagnostic_worker.dart), and [`ReminderNotificationCapabilityPlugin.kt`](../packages/momentum_notification_capability/android/src/main/kotlin/com/rahulyadav/momentum_notification_capability/ReminderNotificationCapabilityPlugin.kt)
- Durable work attempts: [`reminder_work_attempts.dart`](../lib/features/reminders/application/reminder_work_attempts.dart) and [`drift_reminder_work_attempt_store.dart`](../lib/features/reminders/data/drift_reminder_work_attempt_store.dart)
- Preferences, decision ledger, and repository: [`reminder_preferences.dart`](../lib/features/reminders/domain/reminder_preferences.dart), [`reminder_check_in_record.dart`](../lib/features/reminders/domain/reminder_check_in_record.dart), and [`drift_reminder_repository.dart`](../lib/features/reminders/data/drift_reminder_repository.dart)
- Android capability and user UX: [`reminder_notification_service.dart`](../lib/features/reminders/data/reminder_notification_service.dart), [`reminder_notification_adapter.dart`](../lib/features/reminders/data/reminder_notification_adapter.dart), and [`settings_page.dart`](../lib/features/settings/settings_page.dart)
- Device timezone resolution: [`iana_timezone_resolver.dart`](../lib/features/reminders/data/iana_timezone_resolver.dart)

The future Personalisation Engine does not exist. Keep analysis/recommendations separate from the decision engine and scheduler; it must never change user preferences without approval.

### Preferences and decision ledger

The database seeds global reminders **off**, quiet hours **on** from 23:00 to 08:00, and all four windows enabled:

| Stable ID | Default local time | Purpose |
|---|---:|---|
| `morning_overview` | 09:00 | Morning overview |
| `afternoon_progress` | 14:00 | Afternoon progress |
| `evening_progress` | 18:00 | Evening progress |
| `day_wrap_up` | 22:00 | Day wrap-up |

The current Settings UI exposes global opt-in and notification capability, but not individual window-time, per-window enablement, or quiet-hour editing. Persisted/repository support exists; do not describe these controls as user-facing until verified in the UI.

The decision ledger is keyed by local civil date plus stable window ID. It distinguishes suppressed/ready/submitting/platform-accepted/failed/unknown/expired states. The ledger, not the WorkManager retry table, is authoritative for evaluation decisions. Global-off exits without claiming a ledger entry; disabled windows can be recorded as suppressed when evaluated. Eligible tasks are pending, not archived or soft-deleted, and either unplanned or planned for today/earlier. Future-planned and completed tasks do not qualify.

### Database and migrations

[`app_database.dart`](../lib/core/database/app_database.dart) declares schema **v13**. The migration path is forward-only:

- Earlier migrations establish task fields/history and Goals/Goal history.
- v7 adds reminder preferences, window preferences, and the decision ledger.
- v8 repairs/validates accepted-ledger state while preserving records.
- v9 adds `reminder_work_attempts` for durable WorkManager execution accounting.
- v10 adds the immutable opportunity-expiry field to reminder decision records.
- v11 adds `reminder_execution_events` for structured reminder execution diagnostics.
- v12 adds durable catch-up deadlines and explicit opportunity state/coalescing fields to reminder records.
- v13 adds the catch-up deadline to diagnostic events.

The work-attempt table is separate from the decision ledger. It records date/window, original scheduled start and expiry UTC milliseconds, approved catch-up deadline, opportunity state, coalescing identity, count, in-progress ownership/lease, and update time. It allows a pre-execution target replacement for changed window settings but does not replace a target after execution has started. At most three reservations (one initial execution plus two retries) are allowed. The original 15-minute opportunity remains half-open and immutable; a late worker may proceed only before the persisted catch-up deadline.

Foreground and WorkManager engines open independent Drift connections to the same named `momentum` SQLite database. Production setup explicitly sets `PRAGMA journal_mode = WAL` and `PRAGMA busy_timeout = 5000`; cross-engine sharing is intentionally disabled. A timeout alone is not the concurrency design: transactions, unique ledger keys, conditional attempt updates, and stale-target checks are also relied upon.

Existing task and Goal history, preferences, and reminder ledger must be preserved. Never rewrite historical completion timestamps/events. Task `completedAt` is the immutable original completion marker; each genuine completion/re-completion or reopening is represented by append-only task history with an event timestamp. Use completion history events—not `completedAt` alone—for future repeated-completion-time analysis. No Planned Time field is warranted.

### Time and Android behavior

- Persisted event/schedule instants are UTC; local civil-date keys are separate. The device IANA zone is resolved through `flutter_timezone` and the `timezone` database.
- DST tests establish the current policy: a nonexistent wall time resolves to the first valid instant after the gap; an ambiguous repeated wall time resolves to its first occurrence. See [`iana_timezone_resolver_test.dart`](../test/features/reminders/iana_timezone_resolver_test.dart).
- Re-resolve the timezone on worker execution/reconciliation. A timezone or date change must not cause a stale target to claim a different local date/window.
- The original opportunity is 15 minutes, half-open. After the approved reliability update, a late execution may catch up for at most six hours from the original start, within the same local date, capped at quiet-hours start. Several missed windows are atomically coalesced into one primary opportunity. Current preferences, task eligibility, local date, and quiet hours are revalidated before platform submission.
- WorkManager does not guarantee dispatch at 09:00, 14:00, 18:00, 22:00, or within the 15-minute grace interval. Two natural OnePlus runs evaluated and delivered within their 15-minute opportunities; broader reliability is still unestablished. Exact alarms are deliberately not used.
- Source and the existing merged debug manifest show `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, WorkManager initialization, `SystemJobService`, and its reschedule receiver. No exact-alarm permission or notification-delivery receiver was found in the inspected manifest. The exact merged manifest can vary with dependencies/build configuration; recheck it for release builds.
- Android notification channel is `momentum_check_ins` (“Momentum check-ins”), with default importance. Permission is requested only after explicit user action; system/app/channel capability is refreshed on resume. A successful platform acceptance must never be described as proof the user saw a notification.

### December 19 real-device evidence

The OnePlus CPH2613 (Android 16/API 36, `Asia/Kolkata`, package `com.rahulyadav.momentum`) evidence is a historical device-QA record. It must be reported with the following confirmed facts and boundaries:

- **09:00 morning overview:** no notification was received. A target had been prepared on December 18, but no matching WorkSpec remained in the inspected WorkManager database. No durable attempt or eligibility record existed. Android recorded an Oplus system-process kill around 09:00:24; whether it affected reminder execution is unknown. Global reminder settings were updated at 10:57, so the setting value at 09:00 is unknown. Root cause remains unknown.
- **14:00 afternoon progress:** no notification was received. The WorkSpec was enqueued at 10:57:30.209 and had calculated due time 13:59:59.209. WorkManager marked it SUCCESS with one run attempt, but no durable attempt reservation or eligibility-ledger record existed. The strongest hypothesis is that it started after the 14:15 expiry and exited before reservation; actual worker start time is unavailable. Root cause is unconfirmed.
- **18:00 evening progress:** the user received the notification. The displayed task count was two and matched the user's task records. Eligibility evaluated at 18:02:03.364, attempt claimed at 18:02:04.106, platform acceptance recorded at 18:02:04.217, and WorkManager completed successfully. Screenshot evidence was supplied.
- **22:00 day wrap-up:** the user received and confirmed the exact content. Title: `A quick Momentum check-in`. Body: `You have 2 tasks left. Review them and plan tomorrow`. Do not claim this was generated by the new execution-observability build unless installed-build identity and execution evidence establish that fact.

The user later confirmed installing the latest debug build containing execution observability, but natural reminder delivery on that build has not yet been validated. The next agent must inspect natural executions rather than trigger artificial jobs or change settings.

## Product decisions to preserve

- Do not add Planned Time. Plan Date is a day, not a time; Due Date is independent.
- Reminders are globally off by default. Explicit opt-in is required; the four default windows are enabled.
- Quiet hours default on, 23:00–08:00 local time. No notification if permission, app notification settings, or the check-in channel blocks delivery.
- A check-in is only an opportunity. Require at least one pending task that is not archived or soft-deleted and is either unplanned or planned for today/earlier. Future-planned, completed, archived, and soft-deleted tasks do not qualify.
- Never modify tasks or Goals automatically. Notification content must not expose private task details.
- Deduplicate by local civil date and stable window ID. Catch-up preserves the original scheduled instant/expiry and uses a separate bounded deadline; do not retry an ambiguous platform submission. A disabled window may be recorded as suppressed when evaluated; global reminders off means no ledger claim.
- A time change to a window after that local day’s decision takes effect on the next local date. Do not overwrite that day’s decision or extend an already-running opportunity’s original expiry.
- Use IANA timezones, UTC instants, separate local date keys, and the DST gap/repeated-time policy described above.
- Retry only known-safe failures within the approved catch-up deadline and durable limit. Never blindly retry ambiguous persistence or delivery outcomes.
- WorkManager remains best-effort. Do not add exact alarms without an explicit product decision.
- Preserve completed-task immutability, append-only task/Goal history, archive behavior, and existing Goal/task assignment rules.

## Git checkpoint objective and protected file

- The original checkpoint task began on branch `main` at base HEAD `2aad5ae9abd6c205c7594588418f163a05b68fa0`, with no staged changes. The live checkout has since moved to the `feature/alarmmanager-reminders` branch and must be rechecked before acting.
- The requested checkpoint commit is `checkpoint: phase 7 notifications before alarmmanager migration`. It includes reviewed Phase 7 implementation, tests, Android configuration, and these corrected docs.
- `test/app/theme_behavior_test.dart` was modified before the reminder work and is explicitly protected: do not edit, format, restore, stage, or commit it. It must remain modified and uncommitted.
- WorkManager remains the primary reminder scheduler. AlarmManager migration is deferred and is not required by the current delivery evidence; no migration has started. Reconsider only if broader reliability results or product timing requirements justify it.
- Do not push. Do not amend or rewrite history, and do not use destructive Git commands (`reset`, `clean`, broad `restore`, or equivalent).

## Tests and known gaps

Reminder tests are under `test/features/reminders/` and include decision engine, ledger, coordinator, foreground lifecycle, WorkManager scheduler/worker, notification capability service, IANA/DST behavior, and Drift repository/attempt persistence. Database migration coverage is in `test/core/database/migration_smoke_test.dart`. A portable file-backed two-connection repository test exists.

The current 137-test reminder run, emulator plugin-registration result, and one successful natural reminder delivery are recorded in [Phase 7 Device QA](./PHASE_7_DEVICE_QA.md). Repeated natural-delivery reliability and final Phase 7 release acceptance remain outstanding. See the device QA record and [Copilot Continuation](./PHASE_7_COPILOT_CONTINUATION.md) for remaining steps.

## Approved reminder-reliability update

The OnePlus investigation recorded a natural `afternoon_progress` miss on
2026-12-22: WorkManager entered the worker at 14:20:43 and again at 14:20:46,
after the original 14:15 expiry. Dependencies initialized and the target
validated, but both reservations returned expired before eligibility or
notification submission. The worker result was SUCCESS; that did not mean a
notification was delivered. The retained WorkSpec was unavailable, so its
native run-attempt count and the cause of the delay are unknown. See
[Phase 7 Device QA](./PHASE_7_DEVICE_QA.md) for the evidence boundary.

The user approved the following semantics before implementation:

- Qualify pending, non-archived, non-deleted tasks with no planned date or a
  planned local date today/earlier. Exclude future-planned and completed tasks.
- Preserve the original 15-minute half-open opportunity unchanged. A persisted
  catch-up deadline is separately bounded to six hours from the original start,
  the same local civil date, and quiet-hours start.
- Coalesce outstanding missed windows using a durable atomic owner and original
  per-window identities. Recheck current preferences, task eligibility, local
  date, notification capability, and quiet hours immediately before submission.
- Never blindly retry an ambiguous platform submission. WorkManager remains
  best-effort; exact alarms, foreground services, and battery exemptions are
  not part of this change.

The current task eligibility authority remains
[`ReminderDecisionEngine`](../lib/features/reminders/domain/reminder_decision_engine.dart);
the notification layer does not define a second eligibility filter. Natural
delivery on the updated build has not yet been revalidated on-device.
