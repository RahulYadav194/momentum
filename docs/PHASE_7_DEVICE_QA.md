# Phase 7 Physical Android Device QA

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
| M4 — App/channel settings | With reminders opted in, disable app notifications and then the `Momentum check-ins` channel in Android settings. Return to Momentum/resume it; repeat after re-enabling. | Capability status refreshes on resume. While blocked, no delivery is attempted. Re-enabling permits future eligible opportunities; it must not cause an expired catch-up. |
| M5 — Global off/on | With future WorkManager work present, turn Daily reminders off, wait through an opportunity, then opt in again. | Off cancels relevant pending work and creates no ledger claim while globally disabled. Re-enabling reconciles future work; it does not replay a missed window. |
| M6 — Eligible vs ineligible tasks | After 7.5.4, create one pending task planned for today, then repeat with no eligible task, a completed task, an archived task, and a soft-deleted task. Keep task details private/generic. | Only a pending, non-archived, non-deleted task planned for today can make a check-in eligible. Completed/archived/deleted tasks never trigger it. No task or Goal is changed automatically. Before delivery exists, assert the decision/ledger outcome only and expect no notification. |
| M7 — Delivery privacy and usefulness | After 7.5.4, with permission and channel enabled, allow an eligible window to run. Inspect lock-screen and notification shade content. | At most one generic check-in is accepted for the local date/window. Notification title/body/channel reveal no task title, Goal name, or other private task detail. Platform acceptance is not evidence that the user saw it. |
| M8 — Grace and missed window | Allow a scheduled opportunity to run within its 15-minute grace interval. Separately let another opportunity expire before the app/worker can evaluate it. | In-window work may evaluate only while `start <= now < expiry`. Expired work is skipped; there is no catch-up. Do not require WorkManager to fire at an exact minute. |
| M9 — Duplicate/foreground-background overlap | Arrange for foreground resume/evaluation while the matching WorkManager job is eligible; repeat app resume/start events around the same window. | Foreground and worker share the same date/window ledger key. At most one decision is claimed and no duplicate delivery is accepted. A test that cannot reliably force real overlap is blocked for device QA, not counted as passed. |
| M10 — Process termination | Schedule a future opportunity, background the app, then terminate its process without force-stopping the package. Wait through a valid opportunity. Reopen and inspect results. | WorkManager may run independently of the UI process and should reconcile future work. No duplicate decision/delivery after reopen. Record OEM battery restrictions or delayed execution. |
| M11 — Force-stop distinction | Force-stop the app through Android settings, wait through a window, then explicitly launch it again. | Do not assume WorkManager can run while the package is force-stopped. No expired catch-up on relaunch; startup/resume reconciliation handles only still-valid/future opportunities. Record device-specific behavior. |
| M12 — Reboot and upgrade | Schedule future work, reboot the device; separately install an upgrade over an existing installation with pending work and database rows. | WorkManager should restore eligible pending work after reboot/update, subject to Android/OEM scheduling. No duplicate work or data loss. Confirm reminders, task/Goal/history data, preferences, and ledger survive. |
| M13 — Quiet hours | Using a supported test setup, make an otherwise eligible opportunity fall inside quiet hours and another outside them. | The inside opportunity is suppressed, not delivered; the outside opportunity may qualify. Respect local time and the configured quiet-hours interval. Current Settings UI does not expose quiet-hour editing; use a controlled test fixture until such UI exists. |
| M14 — Timezone/date change | Schedule a future opportunity, change the device timezone/date, then resume/reconcile. Include a date-line change if available. | The current IANA timezone is resolved again. A stale input cannot claim an unrelated local date/window; valid future opportunities are reconciled for the new local date. No expired catch-up or duplicate local-date/window decision. |
| M15 — Disable one window | Disable one window through a supported test fixture/repository state, leave another enabled, and let both times pass. | Disabled window is not scheduled for background work; if evaluated by the decision pass it is recorded as suppressed. Other enabled windows remain eligible. The current Settings UI has no per-window toggle, so this is not a user-facing UI test yet. |

## Additional investigations

| ID | Steps | Expected result |
|---|---|---|
| A1 — DST spring gap | Use an emulator/device with a controllable clock/timezone to test a configured wall time that does not exist during spring-forward. | Resolver follows the unit-tested policy: first valid instant after the gap. If Android cannot reliably simulate this, rely on `iana_timezone_resolver_test.dart` and record device QA as not practical. |
| A2 — DST repeated time | Test a wall time that occurs twice during fall-back. | Only the first occurrence is used, matching the unit test; no second notification/ledger decision. |
| A3 — Retry/restart | Cause a known-safe worker failure in a controlled debug/test build, restart the process between attempts, and observe durable attempt state. | No more than three total executions for the original opportunity; original UTC expiry is unchanged; no retry at or after expiry. Do not inject ambiguous persistence outcomes on a user-data device. |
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

M1 clean-install/default values; M3 denial UX; M4 app/channel disable and permission revocation; M5 no-catch-up after expiry; M6/M7 eligible-task notification delivery and privacy; M8 grace expiry; M9 overlap; M10 process termination; M11 force-stop; M12 reboot and data-integrity assertions; M13 quiet hours; M14 timezone change; M15 individual-window suppression; and A1-A5 remain unverified or blocked as marked above.

### Known reliability limitation

Retain the Phase 7.5.3 known risk: a WorkManager worker may outlive the 12-minute reservation lease if process/worker shutdown is delayed and system-clock behavior differs from assumptions. Lease expiry permits recovery within the immutable opportunity expiry; overlap risk is not certified away by this verification.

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
- The diagnostic does not run the real reminder scheduler, eligibility/quiet-hours decision, persisted ready-ledger path, or atomic reminder delivery claim. Its success proves headless notification submission only; the complete natural reminder path remains unverified.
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

- WorkManager dispatch within the 15-minute opportunity is **NOT ESTABLISHED**. WorkManager is deferrable; the grace period is an eligibility bound, not a dispatch guarantee.
- The natural `afternoon_progress` reminder for 14:00 Asia/Kolkata on 2026-12-13 has **NOT BEEN TESTED**. No eligible task/setup or natural delivery result is claimed here.
- The successful diagnostic smoke test and emulator registration test do not count as natural reminder acceptance. Phase 7 physical acceptance and release review remain incomplete.

### Headless notification capability registration fix — 2026-12-12

- The 22:00 `day_wrap_up` WorkManager run persisted an eligible `ready` decision and one durable work-attempt reservation, then returned `FAILURE`. The delivery ledger remained at attempt count 0, so the notification platform API was not reached. The user observed no notification.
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
