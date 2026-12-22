# Phase 8.1 — Intelligent Notification Foundation

## Implemented

Reminder delivery separates content generation from reminder scheduling and
Android platform delivery. The original Phase 7 WorkManager schedule,
15-minute opportunity identity, quiet hours, deduplication, attempt claim, and
platform-acceptance tracking remain. The separately approved catch-up deadline
is documented in the Phase 7 reliability update.

The implementation spans these source locations:

- [`lib/features/reminders/application/reminder_notification_content.dart`](../lib/features/reminders/application/reminder_notification_content.dart)
- [`lib/features/reminders/application/reminder_evaluation_coordinator.dart`](../lib/features/reminders/application/reminder_evaluation_coordinator.dart)
- [`lib/features/reminders/application/reminder_notification_delivery_service.dart`](../lib/features/reminders/application/reminder_notification_delivery_service.dart)
- [`lib/features/reminders/data/reminder_notification_providers.dart`](../lib/features/reminders/data/reminder_notification_providers.dart)
- [`lib/features/reminders/data/device_background_reminder_dependencies.dart`](../lib/features/reminders/data/device_background_reminder_dependencies.dart)

`ReminderNotificationContext` carries the window ID, local date key, authoritative
same-day pending-task count, and context creation time.
`ReminderNotificationContent` carries title, body, category, source identifier,
and optional template identifier. `ReminderNotificationContentProvider` defines
content generation. `RuleBasedReminderNotificationContentProvider` deterministically
selects window-specific wording using the authoritative pending count. Task titles,
task descriptions, Goals, deadlines, and task objects are not passed to the provider.

The delivery data flow is:

1. The existing coordinator revalidates the persisted reminder opportunity and
   asks `TaskRepository.getAll()` for active task records.
2. `ReminderDecisionEngine` applies the authoritative reminder eligibility
   semantics: a task must be pending, neither archived nor soft-deleted, and
   either unplanned or planned for today/earlier. Future-planned tasks do not
   qualify. It returns the eligible pending count alongside the decision.
   Notification code does not reimplement these filters, and task titles or
   descriptions are not passed to content generation.
3. Immediately before delivery, the coordinator repeats this validation. That
   fresh count is placed in a minimal `ReminderNotificationContext` with the
   window ID, local date key, and context creation time.
4. `ReminderNotificationContentProvider` turns the context into typed
   `ReminderNotificationContent` (title, body, category, source, and optional
   template identifier). The deterministic
   `RuleBasedReminderNotificationContentProvider` selects wording for each of
   the four reminder windows and handles singular/plural counts.
5. Empty or overlong generated title/body content, and provider exceptions,
   resolve to deterministic window-aware fallback content. The delivery service
   then passes only title and body to the existing notification service and
   Android adapter. Content is not written to the reminder ledger.

Title and body validation caps content at 64 and 240 characters respectively.
If final revalidation finds no eligible pending tasks, delivery is suppressed
and the existing ledger records the `no_pending_tasks` preflight failure; no
platform notification is submitted.

Foreground dependency injection and the isolated WorkManager dependency
initializer both provide the local rule-based provider. No task-specific data
is loaded into the notification context.

## Extension points and deferred work

The provider interface and content categories leave room for future
task-specific and encouragement providers without coupling them to scheduling
or delivery. A future task-specific provider must receive only explicitly
permitted real task data, must not invent task names or metadata, and must have
a deterministic fallback. An encouragement provider may later use curated
local messages with controls for repetition and tone. Any future content policy
must remain subordinate to global reminder opt-in and quiet hours.

Those providers, user content preferences, AI calls, timeouts, task-specific
context, and notification-policy selection are **not implemented** in Phase
8.1. This milestone adds no network dependency, AI SDK, task mutation, or
additional scheduling mechanism.

## Reminder execution diagnostics

Natural WorkManager executions write structured events to the existing Drift
database. Events correlate on the unique opportunity key
`momentum.reminder.<local-date>.<window-id>` and carry a per-run execution ID.
They include UTC timestamps, original schedule/expiry and catch-up deadline,
eligibility and skip reason codes, aggregate eligible task counts, content
provider/category identifiers, platform submission outcome, and final worker
result. Notification title/body and task records are never stored in these events.

The diagnostic table retains at most 500 events and removes events older than
30 days when a new event is written. In foreground code, retrieve an
opportunity's events through `reminderExecutionDiagnosticStoreProvider` and
`getForOpportunity(localDateKey: ..., windowId: ...)`. WorkManager SUCCESS is
recorded separately from delivery: for example, `workerCompleted` can report
SUCCESS with a `no_pending_tasks` or `opportunity_expired_before_reservation`
reason and no platform acceptance event. A diagnostic database write failure
is logged by type and does not change delivery behavior.

## December 19 evidence boundary

The successful 22:00 notification with title `A quick Momentum check-in` and
body `You have 2 tasks left. Review them and plan tomorrow` is confirmed by
the user. Its provenance must not be attributed to this build without installed
build identity and matching execution events. The latest debug build containing
the observability implementation is reported as installed, but natural reminder
delivery in that build remains unvalidated.
