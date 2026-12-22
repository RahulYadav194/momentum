# Phase 7 Copilot Continuation Guide

This guide is the next account’s working checkpoint. Read [`PHASE_7_HANDOVER.md`](./PHASE_7_HANDOVER.md) and [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md) before changing code.

## Current checkpoint and implementation status

### Complete or present in source

- Reminder decision engine, preference/window persistence, decision ledger, evaluation coordinator, timezone resolver, lifecycle integration, Android capability/permission UX, channel initialization, WorkManager scheduler/worker, and separate durable work-attempt persistence.
- Current Drift schema is **v13**: v12 adds durable catch-up deadlines and opportunity state/coalescing fields; v13 adds catch-up deadlines to diagnostic events. Earlier migrations are summarized in [`PHASE_7_HANDOVER.md`](./PHASE_7_HANDOVER.md).
- Four local check-in opportunities are configured at 09:00, 14:00, 18:00, and 22:00. Global reminders default off; quiet hours default on from 23:00 to 08:00.
- Current worker result handling distinguishes success, bounded safe retry, and terminal exception propagation. Execution attempts survive process/database recreation, are capped at three total reservations, and retain the original start/expiry separately from the approved catch-up deadline.
- `ReminderNotificationDeliveryService` is implemented and invoked by foreground and WorkManager paths for persisted eligible decisions. It revalidates the opportunity and capability, atomically claims submission, uses generic notification content, and distinguishes platform acceptance from visibility.
- The Android capability bridge is a `FlutterPlugin` registered by Flutter's generated plugin registrant, not a `MainActivity`-only method channel. The debug-only WorkManager diagnostic worker uses the background dependencies and notification capability/plugin/channel, but bypasses natural eligibility, work reservation, and reminder ledger delivery.
- A background notification smoke test was reported PASS on the physical OnePlus. This proves only that the diagnostic headless path submitted a notification, not that the full natural reminder pipeline passes physical-device acceptance.
- The 2026-12-13 audit passed 137 reminder tests, analyzer, formatting and diff checks, built the debug APK, and passed plugin-registration instrumentation on a Pixel 5 emulator. Two natural reminder deliveries (14:00 `afternoon_progress` and 22:00 `day_wrap_up`) are recorded in [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md). WorkManager timing within the 15-minute grace interval is not guaranteed; reliability testing remains outstanding.
- Phase 8.1 added deterministic notification content and Phase 8 execution observability. See [`PHASE_8_HANDOVER.md`](./PHASE_8_HANDOVER.md) and [`PHASE_8_1_NOTIFICATION_CONTENT.md`](./PHASE_8_1_NOTIFICATION_CONTENT.md).
- The 2026-12-22 device investigation confirmed one late-execution miss after the 14:15 expiry. The user approved active-task eligibility and bounded same-day catch-up/coalescing before implementation. See the latest sections in [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md); the updated build still needs natural physical-device validation.

### Acceptance and release status

- The current implementation includes reminder delivery, the capability bridge, and the diagnostic worker. Keep reviewing source and regression evidence against the actual natural reminder pipeline; do not infer acceptance from unit tests, emulator registration, or diagnostic smoke-test success.
- The merged debug manifest was inspected in the audit; verify the exact build variant when release review requires it.
- Two naturally scheduled reminders were accepted by the app pipeline. The user independently confirmed visibility of the 14:00 notification; Android recorded enqueue, alert, visibility, and click events for the 22:00 notification. See [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md) for evidence boundaries. Repeat natural-delivery testing and final Phase 7 release review remain outstanding.

### Remaining or unverified

- Continue Phase 7 acceptance review with repeated natural-delivery reliability testing on the physical handset. Two successful natural deliveries are recorded, but they do not establish reliability across device power and scheduling states.
- Complete any remaining physical QA cases recorded in [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md).
- Keep WorkManager as the primary reminder scheduler. AlarmManager migration is **deferred, not required by current evidence**, and has not started. Reconsider only if broader reliability results or product timing requirements justify it.
- Physical device QA from Phase 6 is not independently established by a device log in the repository.
- No formal Phase 7 acceptance or release approval has been recorded.

### Git checkpoint

The checkpoint commit requested is `checkpoint: phase 7 notifications before alarmmanager migration`. The live 2026-12-19 checkout is not that historical state: it is branch `feature/alarmmanager-reminders` at HEAD `1c4b94236db4db09773a4993f722e1ddb9566258`. Recheck live Git state before acting; the historical starting-state note is not a substitute.

At that live state, source and test files for Phase 8.1 and execution observability are modified or untracked, plus pre-existing handover edits and the protected theme test. Preserve all existing tracked and untracked work. See [`PHASE_8_HANDOVER.md`](./PHASE_8_HANDOVER.md) for the exact status and distinction.

## Remaining roadmap

Keep the work milestone-based and bounded. Do not redo completed phases or start speculative personalization.

The immediate next task is physical-device validation of the approved catch-up behavior and current execution diagnostics:

1. Start with a read-only review of the implementation and live Git state.
2. Wait for the next natural configured reminder window.
3. For that opportunity, inspect diagnostic events, WorkManager WorkSpec state, actual worker-start timestamp, dependency initialization, eligibility reason, attempt reservation, content selection, platform submission/acceptance, final worker result, and elapsed duration.
4. Use Android JobScheduler/WorkManager evidence if no worker-side event exists.
5. Do not trigger artificial reminder jobs or alter device settings to manufacture a result.
6. Do not begin another implementation change until the natural evidence has been reviewed.

### 1. Finish Phase 7 acceptance review

- Verify the complete natural scheduling-to-delivery path on the physical handset. Keep the diagnostic smoke test and natural reminder result separate.
- Complete the remaining physical QA cases in [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md), and mark unrun cases outstanding.
- Review current retry/result handling, durable reservation, opportunity expiry, reconciliation, migration coverage, privacy, and the applicable merged manifest.
- Preserve explicit global opt-in, four default windows, quiet hours, local-date/window deduplication, the immutable 15-minute original interval, the approved six-hour/same-day/quiet-hours-capped catch-up policy, generic content, and no exact alarms.

### 2. Create and verify the Git checkpoint

- Run the requested checks, inspect every staged path and staged diff, exclude `test/app/theme_behavior_test.dart`, create the specified checkpoint commit, and create `feature/alarmmanager-reminders` only if it does not already exist.
- Verify `main` and the feature branch both point to the checkpoint. Do not push.

### 3. Scheduler architecture — retain WorkManager; defer AlarmManager

- Retain WorkManager as the current primary scheduler. The two 2026-12-13 natural reminders completed successfully within their original opportunities; these runs support the current approach but do not establish broad reliability.
- AlarmManager migration is deferred and is not required based on current evidence. Do not begin migration unless repeated reliability results or an explicit product timing requirement warrants reconsideration.

## Commands for the next account

Use FVM exclusively for Dart and Flutter:

```powershell
fvm flutter test
fvm flutter test test/features/reminders
fvm flutter analyze
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter build apk --debug
```

If Drift generated code must be refreshed after an approved schema change:

```powershell
fvm dart run build_runner build --delete-conflicting-outputs
```

Also run `git diff --check`. Inspect the merged manifest under the current build output after a build, and record the precise path/build variant reviewed.

## Non-negotiable instructions

- **Verify the current working branch before any work; it must not be assumed.**
- **Do not push to `main`.**
- **Do not merge the feature branch without authorization.**
- **Do not commit or push unless explicitly authorized.**
- Inspect Git status before editing; preserve all tracked and untracked user work.
- Preserve existing Phase 7 documentation edits.
- Do not touch unrelated `.vscode/` files.
- Do not reset app data or reinstall the app during normal QA.
- The approved catch-up and eligibility change is evidence-backed and already authorized; do not broaden it without another policy decision.
- Do not migrate to AlarmManager merely because a notification was missed.
- Keep original opportunity identity and expiry immutable; only use the separately persisted approved catch-up deadline.
- Never touch `test/app/theme_behavior_test.dart`.
- The Phase 7 checkpoint is explicitly authorized by the current task; stage reviewed paths explicitly and never stage `test/app/theme_behavior_test.dart`.
- Do not push, amend, overwrite branches, or use destructive Git commands such as `reset`, `clean`, or broad `restore`.
- Do not modify task/Goal lifecycle, completion history, or existing reminder decisions without a demonstrated defect and explicit scope.
- Preserve global-off-by-default, four default windows, quiet hours, the 15-minute half-open original opportunity, bounded same-day catch-up, IANA/DST behavior, UTC instants plus local civil-date keys, and date/window deduplication.
- Preserve immutable `completedAt` and append-only lifecycle history. Do not introduce Planned Time.
- WorkManager is best-effort; its 15-minute timing is not guaranteed. Do not add exact alarms to the current Phase 7 branch.
- Never expose private task details in notifications or claim platform acceptance means the user saw one.
- Never blindly retry ambiguous persistence or notification delivery outcomes.
- Keep changes small, milestone-scoped, and tested. Do not expand into speculative personalization.
- AlarmManager migration has not started; do not begin it until after this checkpoint is verified on the separate feature branch.
