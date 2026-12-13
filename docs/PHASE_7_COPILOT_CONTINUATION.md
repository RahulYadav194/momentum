# Phase 7 Copilot Continuation Guide

This guide is the next account’s working checkpoint. Read [`PHASE_7_HANDOVER.md`](./PHASE_7_HANDOVER.md) and [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md) before changing code.

## Current checkpoint and implementation status

### Complete or present in source

- Reminder decision engine, preference/window persistence, decision ledger, evaluation coordinator, timezone resolver, lifecycle integration, Android capability/permission UX, channel initialization, WorkManager scheduler/worker, and separate durable work-attempt persistence.
- Current Drift schema is **v10**: reminder persistence began in v7/v8; v9 adds `reminder_work_attempts`; v10 adds the opportunity-expiry field to decision records.
- Four local check-in opportunities are configured at 09:00, 14:00, 18:00, and 22:00. Global reminders default off; quiet hours default on from 23:00 to 08:00.
- Current worker result handling distinguishes success, bounded safe retry, and terminal exception propagation. Execution attempts survive process/database recreation, are capped at three total reservations, and retain the original start/expiry.
- `ReminderNotificationDeliveryService` is implemented and invoked by foreground and WorkManager paths for persisted eligible decisions. It revalidates the opportunity and capability, atomically claims submission, uses generic notification content, and distinguishes platform acceptance from visibility.
- The Android capability bridge is a `FlutterPlugin` registered by Flutter's generated plugin registrant, not a `MainActivity`-only method channel. The debug-only WorkManager diagnostic worker uses the background dependencies and notification capability/plugin/channel, but bypasses natural eligibility, work reservation, and reminder ledger delivery.
- A background notification smoke test was reported PASS on the physical OnePlus. This proves only that the diagnostic headless path submitted a notification, not that the full natural reminder pipeline passes physical-device acceptance.
- The 2026-12-13 audit passed 137 reminder tests, analyzer, formatting and diff checks, built the debug APK, and passed plugin-registration instrumentation on a Pixel 5 emulator. Natural 14:00 reminder delivery remains unverified; WorkManager timing within the 15-minute grace interval is not guaranteed.

### Acceptance and release status

- The current implementation includes reminder delivery, the capability bridge, and the diagnostic worker. Keep reviewing source and regression evidence against the actual natural reminder pipeline; do not infer acceptance from unit tests, emulator registration, or diagnostic smoke-test success.
- The merged debug manifest was inspected in the audit; verify the exact build variant when release review requires it.
- Phase 7 physical acceptance and release review remain incomplete. The 14:00 natural reminder must still be tested with user-enabled reminders, permission/channel, and an eligible pending task, without changing device clock or silently editing user data.

### Remaining or unverified

- Finish the Phase 7 acceptance review, including the complete naturally scheduled decision-to-delivery path on a physical device.
- Complete any remaining physical QA cases recorded in [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md).
- Create and verify the requested Git checkpoint before beginning any AlarmManager work.
- AlarmManager migration is planned but has **not started**. Begin it only on `feature/alarmmanager-reminders` after the checkpoint commit and branch are verified.
- Physical device QA from Phase 6 is not independently established by a device log in the repository.
- No formal Phase 7 acceptance or release approval has been recorded.

### Git checkpoint

At the start of the checkpoint task (recheck live state before acting):

- Branch `main`; `HEAD` = `2aad5ae9abd6c205c7594588418f163a05b68fa0`.
- `origin/main` was the same SHA; upstream divergence was zero.
- The Phase 7 changes were unstaged at the start of this checkpoint task; use the live Git state for exact paths and counts.
- The protected [`theme_behavior_test.dart`](../test/app/theme_behavior_test.dart) was already modified. Do not touch it.
- The Phase 7 work and handover documents are pending the requested checkpoint commit. Stage only reviewed explicit paths and exclude the protected test file.

The checkpoint commit requested is `checkpoint: phase 7 notifications before alarmmanager migration`; after successful verification and review, create `feature/alarmmanager-reminders` from that commit. Do not push, amend, overwrite a branch, or start migration work as part of this checkpoint.

## Remaining roadmap

Keep the work milestone-based and bounded. Do not redo completed phases or start speculative personalization.

### 1. Finish Phase 7 acceptance review

- Verify the complete natural scheduling-to-delivery path on the physical handset. Keep the diagnostic smoke test and natural reminder result separate.
- Complete the remaining physical QA cases in [`PHASE_7_DEVICE_QA.md`](./PHASE_7_DEVICE_QA.md), and mark unrun cases outstanding.
- Review current retry/result handling, durable reservation, opportunity expiry, reconciliation, migration coverage, privacy, and the applicable merged manifest.
- Preserve reminder semantics: explicit global opt-in, four default windows, quiet hours, local-date/window deduplication, 15-minute half-open grace, no catch-up, generic content, and no exact alarms in the current branch.

### 2. Create and verify the Git checkpoint

- Run the requested checks, inspect every staged path and staged diff, exclude `test/app/theme_behavior_test.dart`, create the specified checkpoint commit, and create `feature/alarmmanager-reminders` only if it does not already exist.
- Verify `main` and the feature branch both point to the checkpoint. Do not push.

### 3. AlarmManager migration — planned, not started

- Begin only after the checkpoint is committed and verified and work is on `feature/alarmmanager-reminders`. The current WorkManager implementation remains unchanged until separately authorized migration work begins.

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

- Inspect Git status before editing; preserve all tracked and untracked user work.
- Never touch `test/app/theme_behavior_test.dart`.
- The Phase 7 checkpoint is explicitly authorized by the current task; stage reviewed paths explicitly and never stage `test/app/theme_behavior_test.dart`.
- Do not push, amend, overwrite branches, or use destructive Git commands such as `reset`, `clean`, or broad `restore`.
- Do not modify task/Goal lifecycle, completion history, or existing reminder decisions without a demonstrated defect and explicit scope.
- Preserve global-off-by-default, four default windows, quiet hours, 15-minute half-open grace, no catch-up, IANA/DST behavior, UTC instants plus local civil-date keys, and date/window deduplication.
- Preserve immutable `completedAt` and append-only lifecycle history. Do not introduce Planned Time.
- WorkManager is best-effort; its 15-minute timing is not guaranteed. Do not add exact alarms to the current Phase 7 branch.
- Never expose private task details in notifications or claim platform acceptance means the user saw one.
- Never blindly retry ambiguous persistence or notification delivery outcomes.
- Keep changes small, milestone-scoped, and tested. Do not expand into speculative personalization.
- AlarmManager migration has not started; do not begin it until after this checkpoint is verified on the separate feature branch.
