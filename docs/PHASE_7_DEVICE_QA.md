# Phase 7 Physical Android Device QA

## 2026-12-19 handover update

This adds the latest OnePlus CPH2613 reminder evidence and the installed
execution-observability build state. It does not replace earlier forensic
records; confirmed evidence and hypotheses remain separately identified.

Device: OnePlus CPH2613, Android 16/API 36, timezone `Asia/Kolkata`,
package `com.rahulyadav.momentum`.

### December 19 natural-window evidence

| Window | Confirmed result | Evidence boundary |
|---|---|---|
| 09:00 `morning_overview` | No notification received. | A target was prepared December 18. No matching WorkSpec remained in the inspected WorkManager database. No durable attempt or eligibility record existed. Android recorded an Oplus system-process kill around 09:00:24. Settings were updated at 10:57, so 09:00 reminder state is unknown. Root cause is unknown. |
| 14:00 `afternoon_progress` | No notification received. | WorkSpec was enqueued at 10:57:30.209 with calculated due time 13:59:59.209. WorkManager SUCCESS had one run attempt, but no durable reservation or eligibility-ledger record existed. Strong hypothesis: start occurred after 14:15 expiry and before reservation. Worker start is unavailable; root cause unconfirmed. |
| 18:00 `evening_progress` | User received notification. | Displayed task count was two and matched task records. Eligibility 18:02:03.364, attempt claim 18:02:04.106, platform acceptance 18:02:04.217, WorkManager success. Screenshot evidence supplied. |
| 22:00 `day_wrap_up` | User received notification. | User-confirmed title: `A quick Momentum check-in`. User-confirmed body: `You have 2 tasks left. Review them and plan tomorrow`. Wording is confirmed appropriate for end of day. |

Do not attribute the 22:00 notification to the newly instrumented build unless
installed build identity and execution evidence establish it. The user later
confirmed installing the latest debug build containing execution observability;
this confirms installation, not natural delivery validation.

### Required inspection for the next natural window

For each future opportunity, use local date and window to retrieve:

- opportunity diagnostic events;
- WorkManager WorkSpec state and run-attempt count;
- actual worker-start timestamp;
- dependency initialization;
- eligibility and explicit reason;
- attempt reservation result;
- content provider/category;
- platform submission and acceptance;
- final worker result and elapsed duration.

Classify the result as scheduled-but-not-executed, worker-started-but-expired,
legitimate skip, reservation failure, submission failure, platform accepted,
or work never scheduled. Never trigger an artificial job or alter settings to
manufacture evidence.

This checklist is the physical-device QA authority for Phase 7. **Automated Phase 7.6 regression evidence is recorded at the end of this document. No physical-device result is claimed unless explicitly recorded there.** Notification delivery is implemented; device-specific cases still require execution on an actual Android device.

## Record for every run

- Tester, date/time, and test build/Git SHA.
- Device manufacturer/model, Android version/API level, target SDK, and whether physical device or emulator.
- App install type (clean install or upgrade), permission state, app notification state, and `Momentum check-ins` channel state.
- Device timezone/IANA ID, automatic date/time and timezone settings, battery optimization/power mode, and network state.
- For each case: setup, exact steps and time, observed UI/notification/ledger outcome, screenshots/logcat if useful, and pass/fail/blocked. Do not include real private task details in artifacts.

## Mandatory checks

| ID | Steps | Expected result |
|---|---|---|
| M1 — Clean install/defaults | Install the debug build on a clean app data set. Open Momentum and Settings without opting in. | App starts; global reminders are off; notification permission is not prompted on startup. Database defaults are quiet hours on (23:00–08:00) and four enabled windows at 09:00, 14:00, 18:00, and 22:00. |
| M2 — Explicit permission grant | On Android 13+, enable Daily reminders and confirm the in-app prompt, then grant notification permission. On older Android, complete the same opt-in flow without a runtime permission prompt. | Global opt-in is saved only after notification capability is usable. Status reflects permission/app/channel. No notification is guaranteed merely because permission was granted. |
| M3 — Permission denial | Clear app data or revoke permission, try enabling reminders, and deny the Android prompt. | Reminders remain off; the app explains that notifications are unavailable and offers system settings where applicable. No crash, silent enablement, or notification. |
| M4 — App/channel settings | With reminders opted in, disable app notifications and then the `Momentum check-ins` channel in Android settings. Return to Momentum/resume it; repeat after re-enabling. | Capability status refreshes on resume. While blocked, no delivery is attempted. Re-enabling permits future eligible opportunities and only catch-up still within the approved horizon. |
| M5 — Global off/on | With future WorkManager work present, turn Daily reminders off, wait through an opportunity, then opt in again. | Off cancels relevant pending work and creates no ledger claim while globally disabled. Re-enabling reconciles future work and may process only same-day opportunities still inside the approved catch-up horizon. |
| M6 — Eligible vs ineligible tasks | Create pending tasks planned today, planned in the past, planned in the future, and without a planned date; then repeat with completed, archived, and soft-deleted tasks. Keep task details private/generic. | A pending, non-archived, non-deleted task qualifies if unplanned or planned for today/earlier. Future-planned, completed, archived, and deleted tasks do not qualify. No task or Goal is changed automatically. |
| M7 — Delivery privacy and usefulness | After 7.5.4, with permission and channel enabled, allow an eligible window to run. Inspect lock-screen and notification shade content. | At most one generic check-in is accepted for the local date/window. Notification title/body/channel reveal no task title, Goal name, or other private task detail. Platform acceptance is not evidence that the user saw it. |
| M8 — Grace and missed window | Allow a scheduled opportunity to run within its 15-minute original interval. Separately delay a worker past original expiry while keeping it within the approved horizon. | Original start/expiry remain immutable and half-open. Late work may catch up for at most six hours from original start, within the same local date and before quiet-hours start. Revalidate tasks/preferences before delivery; coalesce multiple missed windows. Outside the effective deadline, skip. WorkManager is not exact-minute. |
| M9 — Duplicate/foreground-background overlap | Arrange for foreground resume/evaluation while the matching WorkManager job is eligible; repeat app resume/start events around the same window. | Foreground and worker share the same date/window ledger key. At most one decision is claimed and no duplicate delivery is accepted. A test that cannot reliably force real overlap is blocked for device QA, not counted as passed. |
| M10 — Process termination | Schedule a future opportunity, background the app, then terminate its process without force-stopping the package. Wait through a valid opportunity. Reopen and inspect results. | WorkManager may run independently of the UI process and should reconcile future work. No duplicate decision/delivery after reopen. Record OEM battery restrictions or delayed execution. |
| M11 — Force-stop distinction | Force-stop the app through Android settings, wait through a window, then explicitly launch it again. | Do not assume WorkManager can run while the package is force-stopped. On relaunch, process only opportunities still inside the approved same-day catch-up horizon; preserve preferences and do not send a burst. Record device-specific behavior. |
| M12 — Reboot and upgrade | Schedule future work, reboot the device; separately install an upgrade over an existing installation with pending work and database rows. | WorkManager should restore eligible pending work after reboot/update, subject to Android/OEM scheduling. No duplicate work or data loss. Confirm reminders, task/Goal/history data, preferences, and ledger survive. |
| M13 — Quiet hours | Using a supported test setup, make an otherwise eligible opportunity fall inside quiet hours and another outside them. | The inside opportunity is suppressed, not delivered; the outside opportunity may qualify. Respect local time and the configured quiet-hours interval. Current Settings UI does not expose quiet-hour editing; use a controlled test fixture until such UI exists. |
| M14 — Timezone/date change | Schedule a future opportunity, change the device timezone/date, then resume/reconcile. Include a date-line change if available. | The current IANA timezone is resolved again. A stale input cannot claim an unrelated local date/window; valid opportunities are reconciled for the new local date. Catch-up must remain on the original local date; no duplicate local-date/window decision. |
| M15 — Disable one window | Disable one window through a supported test fixture/repository state, leave another enabled, and let both times pass. | Disabled window is not scheduled for background work; if evaluated by the decision pass it is recorded as suppressed. Other enabled windows remain eligible. The current Settings UI has no per-window toggle, so this is not a user-facing UI test yet. |

## Additional investigations

| ID | Steps | Expected result |
|---|---|---|
| A1 — DST spring gap | Use an emulator/device with a controllable clock/timezone to test a configured wall time that does not exist during spring-forward. | Resolver follows the unit-tested policy: first valid instant after the gap. If Android cannot reliably simulate this, rely on `iana_timezone_resolver_test.dart` and record device QA as not practical. |
| A2 — DST repeated time | Test a wall time that occurs twice during fall-back. | Only the first occurrence is used, matching the unit test; no second notification/ledger decision. |
| A3 — Retry/restart | Cause a known-safe worker failure in a controlled debug/test build, restart the process between attempts, and observe durable attempt state. | No more than three total executions; original UTC expiry is unchanged; known-safe retries stay inside the approved catch-up deadline. An ambiguous platform submission is not retried. Do not inject ambiguous persistence outcomes on a user-data device. |
| A4 — Battery/OEM behavior | Repeat eligible windows under battery saver, doze, and vendor background restrictions. | WorkManager remains best-effort and may be delayed or deferred. Record variance; do not add exact alarms or battery-exemption requests to make the test pass. |
| A5 — App update/database migration | Upgrade a populated pre-v10 test database to the current build. | Forward migration succeeds and preserves Tasks, Goals, task/Goal history, preferences, and existing reminder ledger. Verify on a disposable test install/database. |

## Not reliably established by a device alone

- Exact grace-boundary instants and attempt-count races need deterministic unit/database tests. Real devices cannot reliably schedule at an exact millisecond.
- DST gap/repeated-time behavior is primarily covered by the IANA resolver tests; physical testing depends on time-change controls and calendar timing.
- A physical foreground/background overlap is timing-sensitive. Exercise it when practical, but retain automated concurrency/idempotency tests as the deterministic evidence.
- Android/OEM scheduling is intentionally inexact. A notification not appearing at a wall-clock minute is not by itself a code defect; establish whether WorkManager ran and whether the opportunity was still valid.

Record each result in the release QA record with evidence; do not edit this checklist to imply a test passed before it is run.

## Phase 7.6 verification record

### Automated verification

- Run date/time: 2026-12-12 12:24 IST (the QA handoff timestamp).
- Repository: `RahulYadav194/momentum`.
- Branch: `main`; upstream: `origin/main`.
- Git SHA: `2aad5ae9abd6c205c7594588418f163a05b68fa0`.
- Schema version inspected: 10.
- `fvm flutter test`: **PASS**, process exit code 0; 370 tests passed.
- `fvm flutter analyze`: **PASS**, no issues found.
- `fvm dart format --output=none --set-exit-if-changed lib test`: **PASS after formatting** the one reported file, `test/features/reminders/reminder_work_scheduler_test.dart`. The protected `test/app/theme_behavior_test.dart` was not formatted or modified for this QA run.
- `fvm flutter build apk --debug`: **PASS**. APK: `build\app\outputs\flutter-apk\app-debug.apk` (179,279,208 bytes).
- `git diff --check`: **PASS**; Git printed line-ending normalization warnings for existing modified files, not whitespace errors.
- Merged manifest inspected at `build\app\intermediates\merged_manifests\debug\processDebugManifest\AndroidManifest.xml`.
  - `POST_NOTIFICATIONS` is present.
  - WorkManager `SystemJobService`, `SystemForegroundService`, force-stop handling, and its standard rescheduling/diagnostics components are present. `RescheduleReceiver` is disabled in this manifest.
  - No `SCHEDULE_EXACT_ALARM` or `USE_EXACT_ALARM` permission is present.
  - No `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` permission is present.
  - No `flutter_local_notifications` scheduling receiver is present. Other receivers in the merged manifest are standard WorkManager or AndroidX profile-install components.
### Physical-device run record

- Test time: 2026-12-12, approximately 12:36–12:40 IST; device timezone `Asia/Kolkata`.
- Device: OnePlus CPH2613, Android 16 / API 36, arm64 physical handset. ADB reported state `device`; Flutter listed it as a mobile device. It was not an emulator (`ro.kernel.qemu` empty).
- ADB: `C:\Users\LENOVO\AppData\Local\Android\Sdk\platform-tools\adb.exe`, version 1.0.41 (36.0.2-14143358). One authorized USB device was listed.
- App ID: `com.rahulyadav.momentum`.
- Build: `fvm flutter build apk --debug` **PASS**. `build\app\outputs\flutter-apk\app-debug.apk`, 179,279,208 bytes, timestamp 2026-12-12 07:05:39 UTC (12:35:39 IST), Git SHA `2aad5ae9abd6c205c7594588418f163a05b68fa0`.
- Install: **PASS** using `adb -s <physical-serial> install -r <APK path>`; output `Success`. No uninstall, data clear, database reset, reboot, clock change, or task/Goal edits were performed. Package `firstInstallTime` remained 2026-10-21 19:26:42; `lastUpdateTime` changed to 2026-12-12 12:36:05. Existing database contents were not queried or exposed.
- Startup/navigation: **PASS**. `monkey -p com.rahulyadav.momentum 1` injected one launch event; `MainActivity` was resumed and the app process was present. Settings opened, and the reminder controls/capability status were visible in the UI hierarchy. No permission prompt appeared on startup.
- Database/WorkManager startup: **PASS for startup smoke only**. Reminder preferences loaded in Settings; logs included `WM-WrkMgrInitializer: Initializing WorkManager with default configuration.` No matching Flutter, AndroidRuntime fatal, Drift, WorkManager failure, or migration-error markers were found in the filtered launch log. Device `PRAGMA user_version` was not independently queried.
- Notification state before user opt-in: `POST_NOTIFICATIONS` denied; app op `POST_NOTIFICATION: ignore`; `Momentum check-ins` channel existed at importance 3 (enabled); Daily reminders switch was off.
- Permission flow: **PASS**. The user enabled Daily reminders and granted the Android prompt through the actual phone UI. ADB then showed `POST_NOTIFICATIONS: granted=true` and app-op default mode `allow`; Settings displayed “Notifications are ready.”
- WorkManager registration/cancellation: **PASS for the observed scheduling/cancellation path**. While reminders were enabled, JobScheduler showed seven Momentum `SystemJobService` jobs (IDs 0–6); the earliest had approximately 1h20m minimum latency, consistent with the next 14:00 local window. This establishes registration only, not execution. After turning Daily reminders off in Settings, the switch read off and there were zero Momentum `SystemJobService` `JobStatus` entries. Twenty-nine selected unrelated WorkManager `JobStatus` entries remained scheduled. No worker was in flight during opt-out. The app-level preference was restored to off. The user-granted Android permission remains granted.
- Boot/rescheduling components: **PASS**. Installed package inspection showed WorkManager `SystemJobService` and `RescheduleReceiver`.
- Crash/log review: **PASS for the filtered launch window**. No matching fatal/crash, Flutter initialization, Drift migration, or WorkManager failure markers. No screenshot was captured; evidence is from ADB/Flutter device output and sanitized UI hierarchy labels.
- Device integration tests: **NOT APPLICABLE / none available**. No `integration_test/` directory or Android-specific device test harness exists. Unit/widget tests were not represented as physical-device tests.
- Actual notification delivery: **BLOCKED by timing and eligibility setup**. At the observed device time (~12:38 IST), the next configured window was 14:00 and had not started; no current opportunity was within its grace interval. The test did not wait for it, inspect or create a task, alter the clock, or fabricate an eligible decision. No notification was claimed delivered or displayed.
- Follow-up actual-delivery attempt: **BLOCKED BY TIMING** at 2026-12-12 12:46 IST on the same authorized OnePlus handset. ADB reconfirmed package `com.rahulyadav.momentum`, `POST_NOTIFICATIONS` granted, app-op default mode allow, and channel `momentum_check_ins` at importance 3. The Settings UI showed Daily reminders **ON**, contrary to the earlier 12:42 IST observation that it was off. No preference change was made. The next default window is 14:00 IST and had not started, so no QA task was created and no delivery attempt was made, as required by the timing stop condition. Existing task/Goal data was not inspected or changed.

### Physical-device checklist status

| Case | Result | Evidence / remaining work |
|---|---|---|
| M1 — Clean install/defaults | BLOCKED | This was an update install, not clean install. Daily reminders was observed off; four default windows and quiet-hour values were not read from device data. Update startup is recorded as a smoke-test pass above. |
| M2 — Explicit permission grant | PASS | User completed the in-app opt-in and Android permission prompt; ADB confirmed granted and app-op allow. |
| M3 — Permission denial | BLOCKED | Initial permission was denied, but the in-app denial flow was not newly exercised. |
| M4 — App/channel settings | BLOCKED | Capability status refreshed to “Notifications are ready” after grant. App-level/channel disable and later revocation were not tested. |
| M5 — Global off/on | BLOCKED | Scheduling and cancellation subchecks passed: seven jobs appeared while enabled, zero Momentum jobs remained after opt-out, and unrelated jobs remained. No worker was running during opt-out; worker recheck is covered by automated regression tests. No opportunity was allowed to expire, so no-catch-up behavior was not physically observed. |
| M6 — Eligible vs ineligible tasks | BLOCKED | No real task or Goal data was inspected or modified. |
| M7 — Delivery privacy/usefulness | BLOCKED by timing | No valid current opportunity was available during the run; no notification was sent or inspected. |
| M8 — Grace/missed window | BLOCKED | No clock manipulation or exact-boundary test was performed. |
| M9 — Foreground/background overlap | BLOCKED | No reliable real-device overlap was arranged. |
| M10 — Process termination | BLOCKED | Not tested. |
| M11 — Force-stop distinction | BLOCKED | Not tested. |
| M12 — Reboot and upgrade | BLOCKED | Update install succeeded and `firstInstallTime` stayed unchanged. Reboot and direct comparison of task/Goal/history/ledger rows were not done. |
| M13 — Quiet hours | BLOCKED | Not physically exercised. |
| M14 — Timezone/date change | BLOCKED | Device timezone/date was not changed. |
| M15 — Disable one window | BLOCKED | The device UI has no per-window toggle; no supported device fixture was used. |
| A1-A5 | BLOCKED on device | DST clock control, retry/restart observation, battery/OEM restrictions, and populated pre-v9 database upgrade were not exercised. Automated tests remain separate evidence. |

### Remaining mandatory device work

M1 clean-install/default values; M3 denial UX; M4 app/channel disable and permission revocation; M5 catch-up bounds after re-enable; M6/M7 eligible-task notification delivery and privacy; M8 original-expiry/catch-up boundaries; M9 overlap; M10 process termination; M11 force-stop; M12 reboot and data-integrity assertions; M13 quiet hours; M14 timezone change; M15 individual-window suppression; and A1-A5 remain unverified or blocked as marked above.

### Known reliability limitation

Retain the Phase 7.5.3 known risk: a WorkManager worker may outlive the 12-minute reservation lease if process/worker shutdown is delayed and system-clock behavior differs from assumptions. Lease expiry permits recovery only within the persisted effective deadline. Atomic coalescing and submission-state checks reduce overlap risk but do not certify Android delivery or visibility.

### Forensic follow-up — missed 2026-12-12 windows

- Investigation time: 2026-12-12, approximately 19:27–19:33 IST. Device: authorized physical OnePlus CPH2613, Android 16/API 36, serial `54fa99e3`, package `com.rahulyadav.momentum`, timezone `Asia/Kolkata`.
- Current capability state: `POST_NOTIFICATIONS` granted; `POST_NOTIFICATION` app-op default mode `allow`; app notifications enabled (`importance=DEFAULT`); channel `momentum_check_ins` exists at importance 3. No active or archived Momentum notification record was present when inspected. The app was not on the device-idle whitelist; standby bucket query returned `10`, and background app-ops were default `allow`.
- Read-only app database snapshot reported schema v10, Daily reminders enabled, all four windows enabled, quiet hours 23:00–08:00, and three eligible pending tasks planned for local date `2026-12-12`. No task content or identifiers were read.
- The reminder ledger contained zero rows for `2026-12-12`. The durable work-attempt rows for the 14:00 and 18:00 windows both had `attempt_count=0` and `in_progress=0`; their original UTC expiries were 08:45Z and 12:45Z respectively. Thus neither window has a persisted decision or a successful durable reservation.
- Read-only WorkManager database snapshot contained the corresponding unique work names. Both were `CANCELLED` with `run_attempt_count=2` and raw `stop_reason=1`; the stored initial delays were consistent with their 14:00 and 18:00 local start times. This establishes that WorkManager recorded attempts, but does not establish that the Dart dispatcher, dependency initialization, or database reservation ran. No completion/error output or execution timestamps for those attempts were retained.
- At inspection, five other Momentum jobs were queued for later opportunities. As with the earlier QA record, their presence establishes scheduling only, not execution.
- Retained logcat covered approximately 19:23:59–19:31:54 IST on the investigation date and contained no entries from either requested window (13:50–14:30 or 17:50–18:30). The requested-period logs had rotated out; no worker, Flutter initialization, database, or notification-call trace for those windows can be recovered from this buffer.
- `dumpsys notification` showed no active or archived Momentum notification record. Since the expected delivery path requires a persisted eligible ledger record and none exists, the normal delivery service could not have reached its platform `show()` call from either window. There is no evidence that Android accepted a notification request.
- **Forensic classification: I — evidence is insufficient to identify the precise failure point.** WorkManager recorded two attempts per missed job, but the evidence cannot distinguish a native worker/Flutter startup failure, dependency/database initialization failure, a late attempt rejected as expired, or another stop before durable reservation. The failure is before any persisted decision/delivery state, not task eligibility, ledger suppression, or an observed Android notification block.
- No production code or task/Goal data was changed. No source defect or OEM/battery restriction was established; no code fix, exact alarm, or battery-exemption request is justified by this evidence. To distinguish the remaining cases, repeat one naturally timed eligible opportunity with logcat capture started before the window and inspect WorkManager and the read-only ledger immediately afterward, before expiry reconciliation can remove the work record.
- This follow-up does not mark physical delivery QA complete. Actual notification delivery, worker callback/evaluation, and the remaining mandatory cases above remain unverified.

### WorkManager cancellation investigation and diagnostic build

- Source call-site review found no Momentum calls to `cancelAll`, `cancelWorkById`, `cancelAllWork`, or `ExistingWorkPolicy.replace`.
- `ReminderWorkScheduler` has two cancellation branches when reminders are OFF: with no running worker it cancels the dedicated `momentum.reminder.evaluation` tag; during worker reconciliation it cancels stored Momentum unique names except the current worker. Neither path is selected unless the persisted global preference is OFF.
- With reminders ON, reconciliation cancels prior stored unique names omitted from the desired schedule, except `runningUniqueName`. Expired opportunities are omitted, so a later startup/resume, evaluation-result/error, settings reconciliation, or another worker’s final reconciliation can cancel their stale work. The worker passes its own unique name and is excluded from that cancellation loop.
- The read-only device snapshot showed reminders enabled with the preference last updated at 2026-12-12 07:14:08Z, before both missed windows. The most likely source for the two `CANCELLED` states is therefore ON-state stale-name cleanup after expiry. Retained device evidence does not establish which reconciliation trigger called it or its exact cancellation time; this remains a likely source path, not a proven event trace. This cancellation is cleanup and does not by itself explain why no decision was persisted.
- Reconciliation with reminders ON is serialized and idempotent for a still-active job whose stored start matches the desired start: it skips registration. Existing scheduler tests exercise repeated reconciliation, opt-out, opt-in, history preservation, unrelated jobs, and changed timezone/window inputs. A new focused test verifies global opt-out reconciliation excludes its currently running worker.
- The app adapter requests `ExistingWorkPolicy.update` only when an active work item’s stored start differs. The cached `workmanager_android` 0.10.9 implementation maps that policy to Android `APPEND_OR_REPLACE`, not `REPLACE`; this is not an explicit cancellation call and there is no evidence it caused the missed-window records. It remains a separate changed-target policy concern and was not changed in this diagnostic build.
- The prior device logcat had no retained entries for either missed window. WorkManager `run_attempt_count=2` does not prove that `reminderWorkCallbackDispatcher` ran. Whether the Dart worker reached its dispatcher, opened dependencies, or reserved an attempt remains unknown.
- Debug-only structured tracing was added behind `kDebugMode` for lifecycle/reconciliation triggers, scheduler cancellations/enqueues/preservation, dispatcher entry, dependency initialization, reservation, coordinator evaluation, delivery service, and platform notification API return/failure. Trace fields contain no task or Goal content; retry and delivery behavior were not changed.
- Verification: scheduler tests **PASS** (6); background-worker tests **PASS** (18); `fvm flutter analyze` **PASS**; `fvm dart format --output=none --set-exit-if-changed lib test` **PASS**; `git diff --check` **PASS** (only existing line-ending warnings); debug APK build **PASS**.
- Diagnostic APK: `build\app\outputs\flutter-apk\app-debug.apk`, 179,285,693 bytes, SHA-256 `BFC5959E9F1A22180D3CB3B4070249759DA611A216061B4A9304DD2D893F8A48`, built from Git SHA `2aad5ae9abd6c205c7594588418f163a05b68fa0`. It was not installed; no device state was changed. This build is prepared for a naturally timed opportunity and does not establish physical notification delivery.
- No production behavior change was made. Physical-device delivery and the exact source event that cancelled the missed jobs remain unverified.

### Follow-up physical background notification smoke test — reported PASS

- A subsequent debug-only WorkManager notification smoke test was reported **PASS** on the physical OnePlus. This follow-up occurred after the earlier blocked attempt above; the blocked attempt remains part of the history and is not being reclassified as a pass.
- The diagnostic uses WorkManager's headless Flutter dispatcher and the isolated background dependency initializer. It checks notification capability, then submits a generic notification through the same notification service/plugin and `momentum_check_ins` channel used by the real delivery service.
- The diagnostic does not run the real reminder scheduler, eligibility/quiet-hours decision, persisted ready-ledger path, or atomic reminder delivery claim. Its success proves headless notification submission only; the separate natural reminder result is recorded below.
- The available report does not include a verified run timestamp or preserved logcat/ledger artifacts. Do not infer the natural 14:00 delivery passed from this smoke-test result.

### Current audit — 2026-12-13

#### Automated checks

- `fvm flutter test`: **PASS**, 383 tests across the full suite.
- `fvm flutter test test/features/reminders`: **PASS**, 137 tests.
- `fvm flutter analyze`: **PASS**, no issues found.
- `fvm dart format --output=none --set-exit-if-changed lib test`: **PASS**, no files changed.
- `git diff --check`: **PASS**; only pre-existing line-ending normalization warnings were printed.
- `fvm flutter build apk --debug`: **PASS**, APK produced at `build\app\outputs\flutter-apk\app-debug.apk`.
- Android capability-plugin registration instrumentation: **PASS**, 1/1 test on the Pixel 5 API 30 emulator. The primary OnePlus was not used for this current instrumentation run.

#### Physical OnePlus state read during audit

- Device: OnePlus CPH2613, Android 16/API 36, serial `54fa99e3`; date/time read as 2026-12-13 11:55 IST; timezone `Asia/Kolkata`.
- `POST_NOTIFICATIONS`: granted.
- App notifications: enabled.
- `momentum_check_ins`: present, importance 3.
- DND: off at inspection.
- Doze: `ACTIVE` at inspection (screen off); device was USB charging.
- App package state: installed, enabled, and not force-stopped at inspection.
- Standby bucket: **UNKNOWN** from this audit.
- OnePlus app battery-management / background-restriction settings: **UNKNOWN**; no user settings were changed.
- Battery Saver state: **UNKNOWN**.

#### Natural delivery and timing

- A single natural `afternoon_progress` delivery was subsequently reported and corroborated by the app and WorkManager databases. WorkManager remains deferrable; this run does not establish a dispatch-time guarantee or broader reliability.
- The diagnostic smoke test and emulator registration test remain separate from this natural delivery result.

### Successful natural reminder delivery — 2026-12-13

- Device: OnePlus CPH2613, Android 16/API 36, serial `54fa99e3`, timezone `Asia/Kolkata`. Opportunity: local date `2026-12-13`, window `afternoon_progress`, scheduled for 14:00 with original expiry at 14:15 IST.
- **Direct database evidence:** The WorkManager `WorkSpec` for `momentum.reminder.2026-12-13.afternoon_progress` is `SUCCEEDED` with `run_attempt_count=1`. The app ledger persisted decision `eligible` at **14:00:38.346 IST**, delivery claim at **14:00:39.190 IST**, and `accepted_by_platform` at **14:00:39.338 IST**. The durable work-attempt record shows one attempt, finished at **14:00:40.049 IST**, with no in-progress lease. These timestamps fall within the original 14:15 expiry.
- **User observation:** The user independently confirmed seeing the real Momentum reminder on the OnePlus at approximately 14:00. This is the evidence of visible notification; the app's platform-acceptance ledger entry alone is not treated as proof of visibility.
- **Unavailable evidence:** By the time logcat was captured, the ring buffer began around 15:05 IST, so the 13:45–14:20 interval—including 13:59–14:02—had been overwritten. No matching NotificationManager history record survived in the inspected system state. Consequently, the exact dispatcher/headless-engine timestamps and a surviving OS notification record could not be correlated.
- **Result:** This establishes one successful natural reminder delivery, not a reliability guarantee or Phase 7 release approval. Repeated natural-delivery testing across relevant device power and scheduling states remains outstanding.

### Successful natural `day_wrap_up` delivery — 2026-12-13

- Device: OnePlus CPH2613, Android 16/API 36, serial `54fa99e3`, timezone `Asia/Kolkata`. Opportunity: local date `2026-12-13`, window `day_wrap_up`, scheduled for 22:00 with original expiry at **22:15 IST**.
- **WorkManager and app database evidence:** WorkSpec `bccb132d-d8da-4787-a673-553502639340`, unique name `momentum.reminder.2026-12-13.day_wrap_up`, finished `SUCCEEDED` with `run_attempt_count=1`. The ledger persisted `eligible` at **22:00:11.520 IST**, delivery claim at **22:00:12.284**, and `accepted_by_platform` at **22:00:12.433**. Its single durable attempt finished at **22:00:13.079**. All delivery events occurred before the original expiry.
- **WorkManager recovery:** Android started `SystemJobService` at **22:00:07.211**; WorkManager logged `onStartJob` at **22:00:07.599**. At **22:00:07.737**, `ForceStopRunnable` logged “Application was force-stopped, rescheduling.” The initial processor attempt was stopped/rescheduled; `BackgroundWorker` subsequently started at **22:00:08.150** and returned `SUCCESS` at **22:00:13.194**. The execution logs identify Android JobScheduler ID **9**. The force-stop message does not establish who or when caused the earlier force-stop state.
- **NotificationManager evidence:** Android recorded notification ID **81044855** on channel `momentum_check_ins` (importance 3). The post time was **22:00:12.408**; `notification_enqueue` was logged at **22:00:12.432** and `notification_alert` at **22:00:12.455**. System visibility events were recorded at **22:01:01.694** and **22:12:29.869**; it was no longer visible at **22:01:07.015**. Android logged `notification_clicked` at **22:12:33.309** and cancellation at **22:12:33.338**. A later read-only NotificationManager dump showed the canceled record in its archive, not among active notifications.
- **Structured Dart trace unavailable:** No `momentum.reminders.trace`, `momentum.reminders.background`, or `momentum.reminders.delivery` records were found. None of these source-defined events was captured: `dispatcher_entry`, `worker_entry`, `worker_dependencies_start`, `worker_dependencies_ready`, `work_attempt_reservation_start`, `work_attempt_reservation_result`, `worker_coordinator_evaluation_start`, `worker_coordinator_evaluation_result`, `delivery_service_entry`, `delivery_service_result`, `notification_capability_bridge_invoke`, `notification_capability_bridge_return`, `platform_notification_api_invoke`, or `platform_notification_api_return`. WorkManager logs and app database records corroborate worker execution, evaluation, and delivery, but the per-step Dart trace timeline cannot be reconstructed.
- **Raw evidence:** Unfiltered logcat: `C:\Users\LENOVO\AppData\Local\Temp\momentum_day_wrap_logcat_20261213_215830.txt`; SHA-256 `d1c7268b0490c987eba9a1912ba5051c8631ef592c2589f8b6539f2c7e2216d7`. Capture ran from **21:58:30.316** to **22:23:26.965 IST**. Its initial all-buffer output begins at **21:34:25.860**, covering the requested pre-window interval. The filtered 21:55–22:20 extract is `C:\Users\LENOVO\AppData\Local\Temp\momentum_day_wrap_20261213_2155-2220_filtered.txt`.
- **Visibility evidence boundary:** Android recorded visibility and a subsequent click. No separate verbal user confirmation of visibility was recorded in this report; the system events are reported as device evidence, not as a user statement.
- No production source code or database schema was changed for this capture.
- **Result and architecture:** This is a successful natural WorkManager reminder execution with Android notification creation, visibility, and click evidence, completed within the original 15-minute opportunity. It does not establish broad scheduling reliability. Retain WorkManager as the current primary scheduler; AlarmManager migration remains deferred, and repeated natural-delivery reliability testing remains outstanding.

### Headless notification capability registration fix — 2026-12-12

- The earlier 2026-12-12 22:00 `day_wrap_up` WorkManager run persisted an eligible `ready` decision and one durable work-attempt reservation, then returned `FAILURE`. The delivery ledger remained at attempt count 0, so the notification platform API was not reached. The user observed no notification. This is distinct from the successful 2026-12-13 natural delivery documented above.
- Historical finding before the fix: source review confirmed the capability method channel had been attached only in `MainActivity.configureFlutterEngine`. `workmanager_android` 0.10.9 creates its worker engine with `FlutterEngine(applicationContext)`, which automatically registers generated Flutter plugins; it does not create a `MainActivity`. The bridge was subsequently moved into a `FlutterPlugin` and registered through Flutter's generated plugin registrant, as recorded below.
- Moved the capability handler into a local Android Flutter plugin. Flutter's generated registrant now includes it, so normal and WorkManager-created engines attach the same handler. Runtime permission status remains separate from the existing notification-plugin checks for app notification availability and channel importance.
- Delivery claiming, expiry validation, result-unknown handling, retry policy, and generic notification content were not changed.
- Automated verification: `fvm flutter test` **PASS** (378 tests); `fvm flutter analyze` **PASS**; Dart formatting check **PASS**; Android headless/foreground plugin registration instrumentation test **compiled**, not executed because that requires installing test APKs on a device.
- Debug APK build **PASS**: `build\app\outputs\flutter-apk\app-debug.apk`, 179,285,559 bytes, SHA-256 `971536E946125E606DD200BB9F048951BCE6ACFFA29FC420DAF87CE468F62370`, package `com.rahulyadav.momentum` version 1.0.0. It has not been installed. A naturally timed physical-device delivery test is still required.

### Immediate headless notification smoke-test attempt — blocked

- Test time: 2026-12-12, approximately 23:32–23:38 IST. Device: OnePlus CPH2613, Android 16/API 36, serial `54fa99e3`, timezone `Asia/Kolkata`.
- A debug-only one-off WorkManager diagnostic was added. It uses a unique diagnostic task/tag and notification ID, checks the existing capability service, and submits only the generic content `Momentum Diagnostic Test` / `Background notification delivery is working!`. It does not invoke reminder evaluation or access reminder ledger/attempt stores.
- Built APK: `build\app\outputs\flutter-apk\app-debug.apk`, 179,293,013 bytes, SHA-256 `716A3998B3A07579E1E2F16AA11FE31E9197F7EE51114211C3EB02227B373D6B`, package `com.rahulyadav.momentum` version 1.0.0. `adb install -r` reported success and the pulled installed APK hash matched. No explicit `adb uninstall`, `pm clear`, or database write command was issued.
- The Android foreground/headless plugin-registration instrumentation test first failed because the test constructed Flutter engines off the Android main thread. The test was corrected to create and destroy both engines on the main thread; `:app:connectedDebugAndroidTest` then **PASS** on the CPH2613.
- Before the instrumentation/install sequence, Settings showed Daily reminders ON and notifications ready; `POST_NOTIFICATIONS` was granted, app notifications were enabled, and `momentum_check_ins` was importance 3.
- After the sequence, `firstInstallTime` changed from the prior 2026-10-21 installation to 2026-12-12 23:36:11, and the observed app UID changed from 10346 to 10389. Android now reports `POST_NOTIFICATIONS` denied, `POST_NOTIFICATION` app-op `ignore`, and app notification importance `NONE`; `momentum_check_ins` remains importance 3. Settings shows Daily reminders OFF and “Notification permission is off.” This is evidence of an uninstall/reinstall or equivalent package-data reset during the test/install interval; the exact cause is not established. App database/history survival has not been checked.
- The failed prerequisites stopped the smoke test before logcat was cleared or captured and before any diagnostic work was enqueued. No diagnostic notification was submitted or observed. No reminder ledger or attempt records were inspected. The current Settings UI does not expose per-window state; all four windows were enabled in the earlier same-day read-only snapshot, but their current persisted state is unverified.
- This attempt is **BLOCKED**, does not establish background notification delivery, and does not count as Phase 7 physical reminder acceptance. Do not restore permissions or reminder preferences without explicit authorization; first establish whether the app database and user history survived.

## Reminder reliability investigation and approved policy

### Natural execution evidence — 2026-12-22

Device: OnePlus CPH2613, Android 16/API 36, timezone `Asia/Kolkata`,
package `com.rahulyadav.momentum`. The investigation was read-only.

- **09:00 `morning_overview`:** worker entered at 09:05:05, before its
  09:15 original expiry. Dependencies initialized, one attempt was reserved,
  the authoritative eligibility count was three, and platform submission was
  accepted at 09:05:07. Worker completed successfully at 09:05:08. No
  opportunity-correlated Android visibility record was available.
- **14:00 `afternoon_progress`:** WorkManager work had been enqueued on
  December 21. Two worker executions entered at 14:20:43 and 14:20:46, after
  the original 14:15 expiry. Both initialized background dependencies and
  validated the target, then reservation rejected it as expired. Eligibility,
  content generation, and platform submission were not reached. WorkManager
  reported SUCCESS; that did not indicate delivery. The retained WorkSpec was
  unavailable, so its native run-attempt count is unknown. The cause of the
  delay/repeated starts remains unknown.
- At the approximately 14:40 snapshot, 18:00 and 22:00 work remained
  enqueued. The inspected JobScheduler entries showed no charging, battery,
  idle, or network constraints.
- No active or archived Android notification record correlated to these
  opportunities. Aggregate posted counters do not establish visibility.

The confirmed defect for the 14:00 opportunity was the strict expiry gate:
late worker execution silently prevented eligibility and delivery while the
opportunity could still be useful. This does not establish why Android started
the worker late or guarantee future dispatch timing.

### User-approved semantics and implementation

Before semantic changes, the user approved:

- Eligibility is pending, non-archived, non-deleted tasks that are unplanned or
  planned for today/earlier. Future-planned tasks are excluded. Completed,
  archived, and soft-deleted tasks do not qualify.
- Keep the original 15-minute half-open opportunity unchanged. Persist a
  separate deadline up to six hours after original scheduled time, capped at
  the same local civil day and quiet-hours start.
- Revalidate current task eligibility, preferences, timezone/date, quiet hours,
  and notification capability before platform submission.
- Coalesce several missed windows into one useful delivery with stable original
  opportunity identities and atomic ownership. Do not blindly retry ambiguous
  platform submission.
- Keep WorkManager; do not add exact alarms, AlarmManager scheduling,
  foreground services, or battery exemptions.

The source implementation and regression tests now cover this policy. The
updated build has **not** yet been validated through a natural physical-device
execution; that remains outstanding. Android notification visibility must
continue to be distinguished from app-side platform acceptance.
