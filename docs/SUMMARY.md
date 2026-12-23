## Readable Status Bar Icons - 2026-12-23 (Patch 1 on 0.0.10+21)

#### Problems & User Requirements
* Status bar icons were white on the light theme's background and hard to see.

#### Solutions Applied
* **Cause:** AppBars have a transparent background, which Flutter's `AppBar` reads as black, so it always picked light icons. Screens without an AppBar set no style.
* **Fix:** `AppTheme.statusBarStyle` is set on both `AppBarTheme`s and, through `AppTheme.statusBarBuilder` in `main.dart`, on every other screen. The QR scanner keeps light icons over the camera.
* Tests in `status_bar_style_test.dart`. Dart-only. Not checked on a device.

## New Course Icons And Colors, ROCIs Tasks Switch, Clearable Grades - 2026-12-22 (0.0.10+21, Internal Testing)

#### Problems & User Requirements
* Courses had few colors, and the icons were all school subjects. Request: more of both, matching ROCIs Tasks.
* There was no way to turn off the ROCIs Tasks features for people who don't use that app.
* Emptying a course's grade and pressing Set Grade kept the old grade, so the GPA stayed wrong. Text that isn't a number was ignored without a message.

#### Solutions Applied
* **Icons and colors:** `CourseIcons` gained 24 icons (now 48), matching the ones added to ROCIs Tasks. The course form offers 24 colors instead of 8, and "More colors" offers 36.
* **ROCIs Tasks integration switch** (Settings, ROCIs Suite Ecosystem; on by default): when off, Tasks to-dos are not fetched or shown and the Tasks banner and send buttons are hidden. Saved as `rocis_tasks_link_enabled`; the hidden beta switch still controls the send buttons. Strings in all 8 languages.
* **Grades:** `Course.copyWith(clearGrade: true)` really clears the grade; `grade: null` had meant "keep". Shared courses no longer carry the sender's grade for the same reason. The field accepts a decimal comma and shows an error for invalid input.
* New icons are not in the previous release's icon font, so this is a full release, not a Shorebird patch.

#### Errors Encountered
* The first version of the color change replaced 12 of the 20 "More colors" presets while reporting that all were kept. A comparison with the original file caught it, and they were restored next to the new ones.
* Checked on an emulator with a release build: every icon draws, the new color is saved on a course, and the Tasks switch and grade field respond. All 412 tests pass. The event form still has its earlier color swatches.

## Live Sync On Every Launch, Assignment Sorting - 2026-12-11 (Patch 9 on 0.0.10+20)

#### Problems & User Requirements
* Assignments added on the phone never reached the web, and assignments marked done in ROCIs Tasks never checked off in Schedule.
* Users wanted more ways to sort assignments, a reverse order, a remembered choice and a sort control that's easy to find.

#### Solutions Applied
* **Sync**: `SyncService` was a lazy `ProxyProvider3` read only by the login, register and Settings sync screens, so a launch with a saved session never started the live Firestore mirror. Now `lazy: false` in `main.dart`.
* **Sorting**: `assignment_sort.dart` (`AssignmentSortField` due date, priority, course, title; `reversed`; saved in prefs; ties by due date, unknown courses last). One labeled sort button for phone and desktop, icons from the release font.
* New strings in all 8 languages. Dart-only.

## First-Launch Calendar Screen, Class Reminders, Calendar Link Isolation - 2026-12-02 (Patch 8 on 0.0.10+20)

#### Problems & User Requirements
* New users met an empty timetable; the calendar link import was buried in Settings. Web users had no first-run path.
* The Class reminders switch did nothing: `scheduleEventReminder` was never called.
* The school calendar feed config was device-wide, so a second account on the phone saw the first account's private feed link.
* Shared images and QR codes didn't carry the app's name or link; Schedule never pointed non-school to-dos to Tasks.

#### Solutions Applied
* **First run**: `FirstRun` (prefs flag; existing installs skip) routes `/schedule` to `/welcome` (`calendar_welcome_screen.dart`): link field with the 8-platform guide, file import on web, Moodle import, Afeka sign-in (Hebrew).
* **Class reminders**: `ClassReminderService` schedules a 7-day window (max 60) at the lead time, exact with inexact fallback; skipped when Google Calendar sync is on.
* **Isolation**: `SyncConfig` owner check in the settings screen and `SyncScheduler`; `transferOwner` on guest sign-in.
* **Reach**: `TasksPromoBanner`, link on countdown images, QR watermark.
* New strings in all 8 languages. Dart-only.

## Any School Calendar, Sharing And Tasks Integration - 2026-12-01 (Patch 7 on 0.0.10+20)

#### Problems & User Requirements
* Calendar sync led with Afeka; the apps should appeal to everyone. Sharing should bring in new users, measurably.
* Tasks to Schedule links did nothing; Send to Tasks duplicated assignments; reminders ignored completions made in Tasks while Schedule was closed.

#### Solutions Applied
* **Calendar sync**: public link first and default, a guide for 8 platforms (`calendar_link_guide_sheet.dart`), `webcal://` normalized (`normalizeFeedUrl`).
* **Sharing**: course Share button with a Play link tagged `utm_source=course_share`; 9:16 countdown image for one-off events (`countdown_share_card.dart`).
* **Cross-app**: `rocisschedule://event` deep links, Day due strip, 6-hour background assignment refresh, `assignmentId` in Send to Tasks, data contract tests, large screens split into parts.
* New strings in all 8 languages. Dart-only.

## Readable Afeka Sign-In Errors - 2026-11-21 (Patch 6 on 0.0.10+20)

#### Problems & User Requirements
* Afeka sign-in showed Android's raw `net::ERR_NAME_NOT_RESOLVED` page, which also exposed the full feed link (it carries a personal token). Switching to the public-link tab revealed the link too.
* Root cause was outside the app: Afeka's nameservers answer A but not AAAA/HTTPS queries for yedion/sso.afeka.ac.il (SERVFAIL, EDE 22), so lookups on IPv6 networks fail.

#### Solutions Applied
* **Sign-in screen (`afeka_login_screen.dart`)**: main-frame load errors (`onReceivedError`) replace the page with a message naming only the host, tailored to server not found, offline, timeout or other, plus Try again and Edit link. Logs the host only.
* **Settings**: the feed link is hidden in both modes with a show/hide eye button.
* New strings in all 8 languages. Dart-only. A first build failed the Shorebird asset check: `Icons.cloud_off_rounded` appears in `lib` but only in unreachable code, so it was absent from the release font; swapped for `error_outline_rounded`, and `SelectableText` became plain `Text`.

## Moodle Assignment Import - 2026-11-19 (Patch 5 on 0.0.10+20)

#### Problems & User Requirements
* The user wanted the app to find assignments on Moodle and ask whether to import each one.

#### Solutions Applied
* **Source**: Moodle's personal calendar export link (Calendar, Export calendar, Get calendar URL), fetched with the existing `PublicIcsSource`; kept in secure storage. Web cannot fetch it (CORS), so it imports the downloaded .ics instead.
* **Logic (`moodle/moodle_import.dart`)**: upcoming events not yet imported or turned down become candidates; titles lose "is due"/"להגשה" wording; deadlines (due, closes, הגשה, נסגר) start ticked, "opens" do not; course matched from `CATEGORIES` (now parsed into `FeedEntry.categories`) by code or name, else from title words. Imported assignments keep the event UID in the new `Assignment.externalId` (Firestore + SQLite v11), so they are never offered twice and their due date follows Moodle.
* **UI**: `MoodleImportScreen` at `/assignments/moodle` (link setup, check now, per-item checkbox and course picker, "Import N"); banner on the Assignments screen when a check (once per run, after assignments load) finds new ones; entries in the app bar, desktop header and Settings. Turned-down UIDs are kept per device in SharedPreferences.
* **Fix**: desktop header filter tabs are capped at 320 px instead of fixed, so the extra button doesn't overflow at 1200 px.
* Dart-only, icon set unchanged. Covered by `moodle_import_test.dart`.

## Quick Add Assignments - 2026-11-19 (Patch 4 on 0.0.10+20)

#### Problems & User Requirements
* Adding an assignment took about 7 taps (open form, course list, date picker, save). The user wanted far fewer, plus typing it as one line.

#### Solutions Applied
* **Panel (`quick_add_assignment_sheet.dart`)**: bottom sheet with an autofocused title, course chips (guess: class now or ended in the last 2 h, else last used, else first) and date chips (tomorrow, 3 days, next week, calendar). Enter saves; "More details" opens the full form through the extended `AssignmentPrefill` (title, due date). Wired to the list FAB, desktop header button, add menus and command palette.
* **Parser (`quick_add_parser.dart`)**: English and Hebrew date words (today, tomorrow, weekdays, in N days/weeks, next week, d/m dates, מחר, מחרתיים, יום חמישי, בעוד שבוע) and courses by code or name-word prefix (Hebrew prefixes and quote marks handled, ambiguous matches ignored). Typed matches update the chips until the user taps one.
* **Fix**: picked due dates are stored at 23:59, and the countdown treats midnight due dates as end of day, so the "due today" notice is no longer skipped.
* Dart-only, icon set unchanged. Covered by `quick_add_parser_test.dart` and `assignment_priority_countdown_test.dart`.

## Automatic Priority And Due Date Countdown - 2026-11-19 (Patch 3 on 0.0.10+20)

#### Problems & User Requirements
* Priority had to be set by hand and defaulted to medium; it should start low and rise as the due date nears unless the user picks one.
* Optional notices counting down to each due date (1 week, 2 days, ...).

#### Solutions Applied
* **Model (`assignment_model.dart`)**: `autoPriority` flag (default true) and `effectivePriority()`: low, medium within 7 days, high within 2 days or overdue. Records saved before this follow the due date only if they were medium (the old default). Stored in Firestore and a new SQLite column (DB v10).
* **UI**: "Auto" segment in the priority picker; list badge, priority sort and the ROCIs Tasks bridge use the effective priority.
* **Countdown (`assignment_reminder_service.dart`)**: per-assignment notices at 09:00 on 7, 2, 1 and 0 days before, skipped when past, after the deadline or over 30 days ahead. Stable FNV ids; scheduled ids kept in SharedPreferences so stale ones are cancelled. Setting `dueCountdown` in `ThemeProvider`, default off.
* Dart-only, icon set unchanged, shipped as a Shorebird patch. Covered by `assignment_priority_countdown_test.dart`.

## Unfinished Assignment Reminders - 2026-11-06 (Patch 2 on 0.0.10+20)

#### Problems & User Requirements
* Nothing reminded the user about assignments they had not finished.

#### Solutions Applied
* **Planner (`assignment_reminder_service.dart`)**: one notice per day at 09:00 for the next 14 days while any assignment is not done (overdue ones included). Text names the count and the soonest-due assignment (today, tomorrow, in N days, overdue). Rebuilt when assignments, the setting or the language change, and on launch.
* **Wiring**: `ProxyProvider2` in `main.dart`; `NotificationService.scheduleAssignmentDigest` uses inexact alarms (no exact-alarm permission) and `requestPermission` asks for the Android 13 notification permission when the switch is turned on. Setting `assignmentReminders` in `ThemeProvider`, default on, switch under Settings, Notifications.
* Dart-only, no new dependencies or icons, so it shipped as a Shorebird patch. Covered by `assignment_reminder_test.dart`.

## Assignments From The Lecture Page - 2026-11-06 (Patch 1 on 0.0.10+20)

#### Problems & User Requirements
* Assignments could only be created from the Assignments tab, so linking one to the lecture it was given in meant picking the lecture by hand.

#### Solutions Applied
* **Lecture dialog (`schedule_screen.dart`)**: academic classes with a course list the assignments given in that session (matched on event id and session date) and have an Add assignment button.
* **Prefill (`add_assignment_screen.dart`, `router.dart`)**: new `AssignmentPrefill` passed as the route extra sets the course, lecture and session date. A recurring class uses the selected day, a one-off event its own date.
* Dart-only, no new dependencies or icons, so it shipped as a Shorebird patch. Covered by a widget test in `form_validation_test.dart`.

## Multi-day Events, Semester Picker, Colors, Bidi Text - 2026-10-13 (Patch 1 on 0.0.9+15)

#### Problems & Root Causes
* One-time events were tied to a single day (`occursOn` compared only `startTime`'s date), so holidays and trips could not span days.
* Text widgets and fields used the app's direction, so Hebrew mixed with English (or the reverse) was reordered.
* The event details dialog had three full buttons that stacked on phones; the week grid preview was touch-only.
* The event form listed every course with no semester, school events could not have their own color, and only fixed swatches existed.

#### Solutions Applied
* `ScheduleEvent.allDay` (local DB v8) plus `coversDay`/`spansDays`; spanning events go to an all-day band (`layoutSpanRows`) and export as date-only ICS / Google Calendar events.
* `textDirectionOf` / `BidiText` / `BidiFieldBuilder` (`lib/shared/utils/bidi.dart`) use the first strong character's direction.
* Dialog: close X, delete icon, compact edit button. `_EventBlock` shows the preview on mouse hover after 450 ms.
* Semester dropdown before course (`semestersWithCourses`, `semesterOn`); location `RawAutocomplete` from `locationSuggestions`.
* `ScheduleEvent.colorFor` (own color, else course/category); `ColorSwatchPicker` with a More colors swatch opening `AppColorPickerSheet`. Shared-course imports and course recolors no longer freeze copies of the course color on events.
* The Material icon set is kept identical to the release (no icon added or dropped, `edit_calendar_rounded` stays on the phone date tiles): the tree-shaken `MaterialIcons-Regular.otf` is an asset, and patches cannot change it.

## Week Grid Details & Course Icons - 2026-10-05 (Internal release 0.0.9+15)

#### Problems & Root Causes
* Compact (phone) `WeeklyTimetableGrid` blocks showed only the title, so time, place and event kind needed a tap into the details dialog.
* Shipping as a Shorebird patch was not possible: the new icons change the tree-shaken `MaterialIcons-Regular.otf`, an asset patches cannot carry.

#### Solutions Applied
* Event blocks moved into `_EventBlock`: an inline icon (`ScheduleEvent.iconFor`: course icon, else `EventType.icon`, else domain icon), start time from ~75 min and location from ~100 min on phones, and a press-and-hold `_EventPeek` overlay card.
* Optional `Course.icon` stored as a `CourseIcons.byKey` key (keeps icon tree shaking), picker in `AddCourseScreen`, local DB v7 adds `courses.icon`.

## Phone Week View - 2026-10-03 (Patch 2 on 0.0.8+14)

#### Problems & Root Causes
* `WeeklyTimetableGrid` was only built in the desktop branch of `ScheduleScreen` (width >= 850), so phones had no way to see the whole week.

#### Solutions Applied
* Added a `compact` mode to `WeeklyTimetableGrid` (narrow time axis, single-letter weekdays, wrapped titles) and an app bar toggle on phones, saved as the `schedule_mobile_week_view` pref. Swipe changes the week; a day header tap opens that day's list.

## Localized Dates - 2026-09-30 (Patch 1 on 0.0.8+14)

#### Problems & Root Causes
* `DateFormat` calls without a locale used Intl's English default, so the schedule header, day strip and date labels stayed English in every language; two weekday lists were hardcoded English for all non-Hebrew languages.

#### Solutions Applied
* `AppLocalizationsDelegate.load` awaits `initializeDateFormatting(languageCode)` and sets `Intl.defaultLocale`; the weekday fallbacks use `DateFormat.E()`. `ScreenshotSeed` demo data now follows the saved `locale` pref (8-language Play set).

## Brand Theme - 2026-09-29 (Patch 2 on 0.0.7+13)

#### Problems & Root Causes
* Dynamic color was the default, so the logo's colors never showed on Android 12+; the fallback seed was indigo.

#### Solutions Applied
* `AppTheme.brandScheme` (ocean 0E6FA8 fidelity primary, teal 16B5C9 secondary, green 3CC44A tertiary); `ThemeProvider.brandSeed`, new first preset `rocis` ("ROCIs Ocean"); `use_dynamic_color` defaults to false; main.dart uses the brand scheme when the seed is the brand seed.

## Store & README Graphics Redesign - 2026-09-29 (assets only, no app change)

#### Problems & Root Causes
* Old store images were AI/HTML mockups of screens that do not exist, at wrong sizes (768x1376 screenshots, 1376x768 feature graphic).

#### Solutions Applied
* New set from real web captures with demo data (`--dart-define=SCREENSHOT_SEED=true`, see `lib/core/dev/screenshot_seed.dart`; off in release builds) and the in-app teal accent: `assets/images/play_store/en/{feature.jpg, phone/01-07.jpg}` plus `icon-512.png`. Deck lives in ROCIs-tasks `tools/store-screenshots/projects/schedule.json`.
* README points at the new set. Old files (`assets/images/play_store/*.jpg`, `docs/marketing/playstore/`) removed.

## Patch Number in Version - v0.0.7+13 Patch 1 - 2026-09-28

#### Problems & Root Causes
* The app showed only the release version, so there was no way to tell which Shorebird patch a device runs.

#### Solutions Applied
* `AppVersionService.label()` reads the running patch via `shorebird_code_push` (`ShorebirdUpdater.readCurrentPatch`); `AppVersionText` shows `v0.0.7 P1` in Settings and the About dialog, plain version in debug/web/tests. The package is pure Dart (FFI into the engine), so it ships in a patch.

## Accessibility Labels & Hosting Security Headers - v0.0.6+12 Patch 3 - 2026-09-27

#### Problems & Root Causes
* 10 icon-only buttons (back, close, clear, apply, password visibility) had no tooltip, so screen readers announced just "button".
* Color swatches in Add Event and the assignment filter tabs were bare `GestureDetector`s with no role, label or selected state.
* Firebase Hosting sent no security headers.

#### Solutions Applied
* Tooltips from `MaterialLocalizations` (back/close) or new keys `show_password`, `hide_password`, `apply`, `clear`, `color` in all 8 languages.
* `Semantics(button, selected, label)` around the swatches and filter tabs; color picker label and hints no longer hardcoded English.
* `firebase.json`: HSTS, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, `Permissions-Policy` (no framing headers: the Firebase auth iframe shares the hosting site).

## ROCIs Tasks Sync Sign-In & Friend Request Rules - v0.0.6+12 Patch 2 - 2026-09-27

#### Problems & Root Causes
* Synced tasks were always empty: the `rocis-todo` secondary app was never signed in, so ROCIs Tasks' owner-only rules denied every read. The email fallback query was denied too.
* `friend_requests` allowed any signed-in user to create documents under any user, for a feature that doesn't exist yet.

#### Solutions Applied
* `AuthService` signs in to `rocis-todo` after each Schedule sign-in (Google access token; email/password retried), restores it silently on Android for existing sessions, and signs out of it on sign-out and account deletion. Failures only leave synced tasks empty.
* `TasksFirestoreService` reads as the `rocis-todo` user; `SyncedTasksProvider` reloads on `rocis-todo` auth changes. Email lookup removed.
* `friend_requests` is owner-only (rules deployed 2026-09-27). Web redeployed.

## Google Calendar Sync & Account Deletion - v0.0.6+12 Internal Release - 2026-09-26

#### Added
* **Google Calendar sync (Android)**: Settings > Google Calendar mirrors the schedule into a dedicated "ROCIs Schedule" calendar using the narrow `calendar.app.created` scope. `GoogleCalendarEventBuilder` formats each event (title "Course · Session", room as location, course/code, instructor, type, credits, semester, notes, nearest Google colour, popup reminder from settings, weekly RRULE bounded by the semester, device IANA time zone via `flutter_timezone`). `GoogleCalendarSyncService` reconciles the whole calendar with content hashes and hex-encoded stable event ids (idempotent; only changed events are written).
* Calendar-scoped Google Sign-In client: Android tokens only carry the scopes a client was configured with, so `requestScopes` alone never yields a usable Calendar token.
* In-app account deletion and privacy policy link (previously held for Patch 3).

#### Notes
* Released with `shorebird release` (not `auto_cycle.py`, which builds with plain Flutter and runs `git add .`), so 0.0.6+12 can receive Shorebird patches.
* Needs `calendar.app.created` on the OAuth consent screen before public use.

## Guest Cloud Isolation & Web Verification - v0.0.5+11 Patch 2 - 2026-09-26

#### Problems & Root Causes
* Guests (`effectiveUserId == 'guest'`) sent every edit to Firestore at `users/guest/...`; owner-only rules rejected them (`permission-denied`), but the writes should never have left the device.
* Desktop/web first run showed an empty week grid (the welcome card was phone-only); the desktop header's filter chips overflowed at 1280px.
* Web hosting had not been deployed since 2026-09-17.

#### Solutions Applied
* `FirestoreService._dbFor(uid)` returns null for the guest id, so all 14 read/write/listen paths no-op for guests.
* Desktop schedule shows `ScheduleWelcome` on first run; header split into a toolbar row and a filter row.
* Verified the web build in headless Chromium at 1280px and 400px: add course → reload → persisted, all tabs, sign-in page, no console errors.

## Guest-First Launch, Guest Data Migration & UX Overhaul - v0.0.5+11 Patch 1 - 2026-09-26

#### Problems & Root Causes
* **Login wall**: `AuthGate` sent every new user to `/login` before they could see the app.
* **Guest data lost on sign-in**: guests write to a separate `guest` SQLite DB; signing in switched providers to the account DB, orphaning everything made before. A first provider-level fix raced on the assignments→courses foreign key.
* **Phone schedule**: 7-day strip was 444px (clipped on phones), no way to change weeks, event cards not tappable, first-run screen was a grey "No events" and the + led to a red "no courses" error.
* **No editing** of events/assignments; adding an assignment with no courses dead-ended.
* **Desktop grid**: dropped events outside 08:00–20:00, drew overlaps on top of each other, ignored the 12/24h setting, slot taps ignored date/time. Screens chose phone/desktop by their own width while the shell used window width, so 850–1110px windows showed phone layouts in the desktop shell.

#### Solutions Applied
* Router opens `/schedule`; guest-session flag removed; sign-in via app-bar `AccountButton`, welcome card and settings; sign-out returns to guest mode.
* `GuestDataMigrator` (called from `AuthService._setUser` before the user switches) copies semesters → courses → events → assignments into the account DB, keeps the account's version on id clashes, uploads new records, deletes the guest DB.
* `ScheduleWelcome` / `FreeDayState`, equal-width swipeable week strip (RTL-aware), month-title date picker, tappable event cards with time range, undo on deletes.
* Edit routes `/schedule/edit-event`, `/assignments/edit`; `AddAssignmentScreen` shows an add-course prompt without courses.
* Grid: dynamic hour range, `layoutEventLanes` side-by-side overlaps, 12/24h labels, slot tap pre-fills the new event. Pages use the shell's window-width breakpoint.
* Shared ICS import dialog (paste button, localized, disposes its controller), Rubik fallback for Hebrew, glass tint capped at 18%, 44–48px touch targets, RTL swipe backgrounds, theme colors for course stats, 33 new strings × 8 languages.

#### Impact / Notes
* 174 tests pass (new: guest migration, lane layout, edit modes, FAB position, welcome state).

## Security: Owner-Only Firestore Rules - 2026-09-24

#### Problem
* `firestore.rules` (deployed, committed in `f822430`) allowed `read: if true` on `users/{uid}` and its courses, events, assignments and semesters so ROCIs Tasks could read schedules via unauthenticated REST — anyone with the public web API key could read any user's profile (incl. email), classes and assignments, and look users up by email.

#### Solution
* ROCIs Tasks now signs in to this project (its rocis-todo OAuth client IDs were safelisted under Authentication → Google → external client IDs) and reads with the owner's ID token (Tasks Patch 13).
* Rules restored to owner-only (`isOwner(userId)`) for the user doc and all subcollections; deployed and verified: anonymous event reads and email queries now return 403.

#### Impact / Notes
* ROCIs Tasks clients that haven't launched since Patch 13 lose schedule data until they open the app.
* Schedule accounts created with email+password are no longer readable by ROCIs Tasks (it signs in with Google).
* Rollback: `git show f822430:firestore.rules > firestore.rules && firebase deploy --only firestore:rules`.

## Live Cloud Sync, Semester-Bounded Export & v0.0.5+11 Internal Release - 2026-09-24

#### Problems & Root Causes
* **Changes never reached other devices**: `SyncService.performInitialSync` downloaded only when the device was empty, then never again; the Settings full sync never uploaded (`syncData()` returned early because `fullSync` had already set `_isSyncing`).
* **Semester dates lost/missing**: semesters were never downloaded but were re-uploaded on every `loadData`, so a fresh install's date-less defaults could overwrite dates set elsewhere; released builds never uploaded them at all (ROCIs Tasks had to hard-code Oct 25).
* **Exported calendars started classes on their creation date** with unbounded weekly RRULEs; TEXT fields were unescaped (commas/newlines corrupted events).
* **AddCourseScreen overflowed by 17px** on ~411dp phones (semester dropdown), hidden by tests that ran at the 1080dp wide layout.
* Every edit reloaded and re-uploaded all courses/events/semesters; awaited Firestore commits could hang saves offline; per-day occurrence checks rebuilt local DateTimes and scanned semesters for every event on every visible day.

#### Solutions Applied
* **Live cloud mirror** (`sync_service.dart`, `mirror_reconciler.dart`): Firestore is the source of truth, SQLite an instant-start cache reconciled per snapshot (cloud wins; local records missing from the cloud are deleted if previously server-confirmed, uploaded otherwise; cache snapshots never delete). Semesters mirrored too.
* Single-document, unawaited cloud writes; batched remote application (one notification); 500-write batch chunking; course deletion also removes its events locally; `SyncedTasksProvider` no longer recreated on every auth notification.
* ICS export bounded by semester start/end with RFC 5545 escaping.
* `CourseProvider.occursOn` with cached yyyymmdd semester bounds shared by the schedule screen and weekly grid.
* `AppConfig.appVersion` (synced by `bump_version.py`) replaces the stale hard-coded `v0.0.3` label.
* Committed the previously uncommitted Add Course/Assignment/Event redesign (`f822430`).

#### Known Issue
* `firestore.rules` allow public reads of user schedule data (for ROCIs Tasks' unauthenticated REST reads). To be closed after ROCIs Tasks authenticates to this project (its web secondary sign-in currently returns 400; likely an unsafelisted OAuth client ID).

#### Deployment
* `flutter analyze` 0 issues; 164/164 tests passing (16 new). `flutter build apk --debug` succeeds.
* No Shorebird release existed for 0.0.4+10 (it was built with plain `flutter build appbundle`), so this ships as an internal release built with `shorebird release android` — future Dart-only fixes can be Shorebird patches.

## Semester System, Course Management & v0.0.3+8 Release - 2026-09-12

#### Features & Architecture Implemented
* **Course Editing & Deletion**:
  - Full course editing via `AddCourseScreen` with pre-filled fields (`name`, `code`, `instructor`, `credits`, `color`, `semester`).
  - 3-dots popup menus on course cards and action buttons in course details sheet.
* **Semester Filtering & Custom Dates**:
  - `Semester` model and SQLite database upgrade to **Version 5** (`semesters` table, `courses.semester` column).
  - `SemesterDatesSheet` modal for setting custom start and end date ranges per semester.
  - Horizontal filter chips with dynamic credit hour and GPA recalculation.
  - Recurring schedule events bounded strictly to active semester dates.
* **Persistent Session & Launch Routing**:
  - `AuthGate` prevents unexpected sign-outs on app restart, honoring active Firebase and Guest sessions.
* **Google Play Internal Release**:
  - Bumped version to `v0.0.3+8`, built signed Android App Bundle (`app-release.aab`), and published to Google Play Console Internal Testing track.

## ROCIs Tasks Synergy & v0.0.2+7 Release - 2026-09-12

#### Features & Architecture Implemented
* **ROCIs Tasks Synergy (Beta)**:
  - Enabled two-way cross-app synergy with ROCIs Tasks.
  - Secret Easter Egg in `AboutAppDialog` (5 taps on version text) unlocks Beta Features and reveals "ROCIs Tasks Synergy (Beta)" toggle.
  - State persisted via `ThemeProvider` (`beta_features_unlocked` and `beta_tasks_integration`).
* **Cross-App Export**:
  - `CrossAppBridgeService`: 1-tap export from courses, assignments, and timetable events directly into ROCIs Tasks via deep link (`rocistasks://add_task`).
* **Firestore Cloud Sync**:
  - `TasksFirestoreService` & `SyncedTasksProvider`: Connects to `rocis-todo` secondary Firebase instance to fetch and synchronize active tasks.
* **UI Polish & Quality**:
  - Frosted glass styling, BouncyCheckbox micro-interactions, and Command Palette dialog.
  - Version bumped to `v0.0.2+7` in `pubspec.yaml`, `docs/CHANGELOG.md`, and Settings/About dialogs.

## 8-Language Localization Suite Parity - 2026-08-20

#### Goals / Requirements
* **8 Languages Fully Supported**: Added complete localized dictionaries for English (`en`), Hebrew (`he`), Spanish (`es`), German (`de`), French (`fr`), Arabic (`ar`), Hindi (`hi`), and Swedish (`sv`).
* **Settings Language Modal**: Integrated full language switcher with native titles and auto system default detection.
* **Testing**: Added `test/unit/l10n_test.dart` (36/36 tests passing, 0 analyzer issues).
## Authentication Suite & Guest Mode Parity - 2026-08-20

#### Goals / Requirements
* **Keystore signing fix**: Removed trailing whitespace in `key.properties` causing `Keystore was tampered with, or password was incorrect` during bundle compilation.
* **Email & Password Authentication**: Added email login, account registration (`/register`), and password reset email handling in `AuthService`.
* **Guest Mode Support**: Added "Skip for now" / Guest mode to `LoginScreen`, allowing users to use the timetable, assignments, and courses fully offline without forced login.
* **Profile & Settings Enhancements**: Handled guest states gracefully with prompt cards encouraging account creation for cloud sync.
* **Automated Tests**: 26/26 unit and widget tests passing with 0 analyzer issues.
# ROCIs Schedule - Project Errors & Changes Summary

This file summarizes errors encountered and changes made to the codebase, ensuring new sessions can quickly align on the project's state.

## Version 1.0.0 Initial Release & Ecosystem Architecture - 2026-08-20

#### Features Implemented
* **Timetable & Events Engine**: Weekly schedule viewer with day filter pills, recurring class slots, exams, labs, and study sessions.
* **Smart Notification Service**: Pre-class alerts (15m before), classroom locations, instructor alerts, and assignment due date reminders via `flutter_local_notifications` and `timezone`.
* **Exam Countdown**: Pinned horizontal carousel on `ScheduleScreen` for exams in the next 30 days with live countdown pills.
* **Academic GPA & Credit Calculator**: Added `grade` field to `Course` model, SQLite database migration v3, and glassmorphic **Academic Overview** cards in `CourseListScreen`.
* **ICS Calendar Importer**: `IcsImportService` parsing standard iCalendar `.ics` exports from Canvas/Moodle, extracting weekly rules, locations, and events.
* **Glassmorphism Design System**: `GlassContainer` with Gaussian blur, dynamic 10–18% course color tints, and dark/AMOLED theme modes.
* **Cross-App Synergy & Deep Linking**:
  - URL schemes: `rocisschedule://` and `https://schedule.rocisapps.com`.
  - `CrossAppBridgeService`: 1-tap export of assignments into `ROCIs Tasks` via `rocistasks://add_task`.
  - Ecosystem launcher tile in `SettingsScreen`.
* **Bi-directional Sync**: Offline SQLite database per user (`rocis_schedule_<uid>.db`) with remote Firestore synchronization for courses, schedule events, and assignments.
* **Automated Tests**: 22/22 unit and widget tests passing, 0 analyzer issues found.

