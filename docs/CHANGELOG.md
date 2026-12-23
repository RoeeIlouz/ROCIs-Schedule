# Changelog

All notable user-facing changes to ROCIs Schedule are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.0.10+21] - 2026-12-23 (Patch 1)

### Fixed
- Status bar icons (clock, battery, signal) are now dark on light screens, so you can see them. They stay light in the dark and AMOLED themes.

## [0.0.10+21] - 2026-12-22

### Added
- Courses have 24 new icons, from headphones and a paintbrush to a rocket, and 24 colors to pick from instead of 8. The same set is in ROCIs Tasks.
- A "ROCIs Tasks integration" switch in Settings hides your Tasks to-dos and the Tasks buttons if you don't use them.

### Fixed
- Clearing a course's grade now removes it and updates your GPA.
- A grade can be typed with a decimal comma, and an invalid one shows an error.

## [0.0.10+20] - 2026-12-11 (Patch 9)

### Added
- Sort assignments by due date, priority, course or title, in normal or reverse order. Your choice is remembered.

### Fixed
- Changes made on another device, and assignments marked done in ROCIs Tasks, now appear without signing in again.

## [0.0.10+20] - 2026-12-02 (Patch 8)

### Added
- New installs start on a "Bring in your school calendar" screen: paste your link (or import the file on the web), or start from Moodle.
- Class reminders now notify before each class and exam (off when Google Calendar sync already reminds).
- Assignments suggests ROCIs Tasks for other to-dos. Countdown images and course QR codes show the app's link.

### Fixed
- Another account on the same phone no longer sees or syncs your school calendar link.

## [0.0.10+20] - 2026-12-01 (Patch 7)

### Added
- Calendar sync works with any school system: a guide shows where to find your link in Canvas, Moodle, Classroom, Blackboard, Brightspace, Google, Outlook and iCloud; webcal links work.
- Share a countdown image for an upcoming exam, and share course links with one tap.
- The day view lists what is due, including ROCIs Tasks tasks.

### Fixed
- Lecture links from ROCIs Tasks open that lecture. Reminders skip assignments done in Tasks.

## [0.0.10+20] - 2026-11-21 (Patch 6)

### Fixed
- Afeka sign-in now shows a clear message naming the server it couldn't reach, with Try again and Edit link, instead of the browser's raw error page.
- Your calendar link stays hidden in both sync modes; tap the eye button to show it.

## [0.0.10+20] - 2026-11-19 (Patch 5)

### Added
- Moodle assignments: paste your Moodle calendar link and new assignments show up for you to import or skip. Imported ones follow due date changes on Moodle. On web, import the downloaded calendar file.

### Fixed
- The desktop Assignments header no longer overflows on narrower windows.

## [0.0.10+20] - 2026-11-19 (Patch 4)

### Added
- Quick add: + opens a small panel with the course already guessed and date chips (Tomorrow, In 3 days, Next week). Or type one line like "calc homework friday" or "תרגיל חדו"א מחר" and the course and date fill in.

### Fixed
- The "due today" countdown notice now fires for dates picked from the calendar.

## [0.0.10+20] - 2026-11-19 (Patch 3)

### Added
- Automatic priority: new assignments start low, turn medium a week before the due date and high 2 days before. Pick Low, Medium or High to set it yourself.
- Due date countdown (Settings, off by default): notices 1 week, 2 days and 1 day before an assignment is due, and on the day.

## [0.0.10+20] - 2026-11-06 (Patch 2)

### Added
- Daily reminder at 09:00 while you have unfinished assignments, such as "3 unfinished assignments" with the one due soonest. Turn it off in Settings, Notifications.

## [0.0.10+20] - 2026-11-06 (Patch 1)

### Added
- Open a class to see the assignments given in it and add a new one with the course and lecture already filled in.

## [0.0.10+20] - 2026-11-05

### Added
- Assignments can now have photos and files attached (compressed to fit) and be linked to the lecture they were given in. Both show up in ROCIs Tasks.

## [0.0.10+19] - 2026-11-04

### Fixed
- Calendar sync fixes: Hebrew text decoding, match existing courses without creating duplicates or changing your course data

## [0.0.10+18] - 2026-11-04

### Added
- Calendar sync: Afeka sign-in and public ICS feeds, auto-applied timetable changes with notifications

## [0.0.10+17] - 2026-10-21

### Added
- Course notes export: per-course notebook PDF with RTL cover to Goodnotes or Notability via share sheet, plus notes folder with a subfolder per course

## [0.0.10+16] - 2026-10-14

### Added
- Exam countdown & study plan, timetable conflict detector, smart GPA simulator, Android home screen widget, on-device OCR timetable scanner, and specular glassmorphism

## [0.0.9+15] - 2026-10-13 (Patch 1)

### Added
- Multi-day and all-day events (holidays, trips), shown as bars above the week grid
- New school events: pick the semester, then a course from it; past locations are suggested
- More colors for courses and events, and school events can have their own color
- Hover an event in the web week view to preview it

### Fixed
- Text mixing Hebrew or Arabic with English now reads in the right direction
- Event popup buttons fit on phones

## [0.0.9+15] - 2026-10-05

### Added
- Week view: event icons with optional per-course icon, start time and location on tall blocks, press and hold to preview an event

## [0.0.8+14] - 2026-10-03 (Patch 2)

### Added
- Week view on phones: a button in the top bar switches between the day list and a week grid. Swipe to change weeks, tap a day to open it. The app remembers your choice.

## [0.0.8+14] - 2026-09-30 (Patch 1)

### Fixed
- Month titles, weekday names and dates now appear in the app language instead of always in English.

## [0.0.8+14] - 2026-09-29

### Changed
- New ROCIs Schedule app icon and in-app logo: the ROCIs R on a calendar page with a green today, with themed (monochrome) icon support on Android 13+.

## [0.0.7+13] - 2026-09-29 (Patch 2)

### Changed
- New default "ROCIs Ocean" theme in the logo's blue, teal and green; wallpaper (dynamic) colors are now optional.

## [0.0.7+13] - 2026-09-28 (Patch 1)

### Changed
- The version in Settings and About now shows the running patch (e.g. v0.0.7 P1).

## [0.0.7+13] - 2026-09-28

### Added
- Share courses by QR code or link: https://schedule.rocisapps.com/share links open the app (web fallback), offline or 7-day cloud links, import preview with semester picker

## [0.0.6+12] - 2026-09-27 (Patch 3)

### Changed
- Better screen reader support: back, close, clear and show/hide password buttons are labeled, and color choices and assignment filters announce themselves and whether they're selected.

## [0.0.6+12] - 2026-09-27 (Patch 2)

### Fixed
- Your open ROCIs Tasks tasks now show up in Schedule. Signing in also connects your ROCIs Tasks account (same Google account or email), and signing out disconnects it.

## [0.0.6+12] - 2026-09-27 (Patch 1)

### Fixed
- Google Calendar sync no longer creates a duplicate calendar when turned off and on, and classes land on the same dates the schedule shows. Sync errors now explain what went wrong.

## [0.0.6+12] - 2026-09-26

### Added
- Google Calendar sync (classes with room, instructor and course details in a dedicated ROCIs Schedule calendar), in-app account deletion, privacy policy link

## [0.0.5+11] - 2026-09-26 (Patch 2)

### Fixed
- Guest data now stays entirely on your device until you sign in (no cloud requests as a guest). Desktop and web: new users see the welcome card, and the schedule filters get their own row so nothing is cut off.

## [0.0.5+11] - 2026-09-26 (Patch 1)

### Changed
- No login wall: the app opens on your schedule and signing in is optional. Anything you add before signing in moves into your account. New welcome screen, swipeable week strip, tap-to-open events, edit events and assignments, undo deletes, and a smarter desktop timetable (overlaps, all hours, 12/24h).

## [0.0.5+11] - 2026-09-24

### Fixed
- Your schedule now syncs live across all your devices (edits and deletions included), semester dates are kept in sync, calendar export starts classes at the semester start, redesigned Add Course/Assignment/Event screens, and faster schedule views.

## [0.0.4+10] - 2026-09-17

### Added
- **Student-Worker Hybrid Calendar**: Multi-domain event classification (Academic, Work, Personal) with dedicated properties, custom color palettes, and domain icons.
- **Real-Time Schedule Collision Engine**: Live conflict detection warning when work shifts or appointments collide with lectures, labs, or exams.
- **Desktop & Web Workspace UX**: Full responsive layout with sidebar navigation rail, KPI summary metrics, and desktop Command Palette (`Ctrl+K`).
- **Database Schema v6**: Seamless local SQLite migration supporting custom event colors and domains with backwards compatibility.
- **Localization Parity**: 100% string coverage across 8 languages (English, Hebrew, Spanish, German, French, Arabic, Hindi, Swedish) with dynamic RTL support.

### Fixed & Hardened
- **Firestore Security Rules**: Fully authenticated and UID-isolated access control across courses, events, and assignments.
- **Web UI Clean-Up**: Removed redundant mobile glassmorphism and Material You artifacts for a crisp, responsive web experience.

## [0.0.3+9] - 2026-09-13

### Fixed
- Automatic Firestore sync for timetable events, enabling live integration with ROCIs Tasks.

## [0.0.3+8] - 2026-09-12

### Added
- Course management: edit and delete courses directly from cards and detail sheet.
- Semester filters: filter courses by semester with start/end date bounds and dynamic GPA tracking.
- Timetable bounds: recurring schedule events automatically align with semester dates.
- Persistent session: retain user authentication and guest mode on app launch.

## [0.0.2+7] - 2026-09-12

### Added
- ROCIs Tasks synergy: export assignments and timetable events directly to your task list with one tap.
- Real-time cloud sync with ROCIs Tasks to view active tasks within Schedule.
- Secret beta features toggle in the About screen.
- Fresh frosted glass UI refinements, dynamic color themes, and quick command shortcuts.

## [0.0.1+6] - 2026-09-05

### Fixed
- Preserve Google Sign-In and Play Services Auth classes in R8/ProGuard, add profile scopes, and clear stale auth sessions

## [0.0.1+5] - 2026-09-05

### Fixed
- Configured Google Sign-In with explicit `serverClientId` (Firebase Web Client ID) for reliable authentication and token retrieval.

## [0.0.1+4] - 2026-09-04

### Fixed
- Fixed release crash by enabling MultiDex, keep rules, and notification receivers.
- Added safe locale resolution fallback on launch.

## [0.0.1+3] - 2026-09-04

### Fixed
- Fixed Android startup crash on Google Play release installs.
- Synchronized Firebase configuration with official application package identifier.

## [0.0.1+1] - 2026-08-20

### Added

- Complete academic timetable management with course color coding.
- Smart class notifications & location alerts 15 minutes before lectures.
- Live exam countdown carousel for upcoming assessments.
- Academic GPA tracker and credit hours overview.
- University `.ics` calendar importer (Canvas, Moodle, Google Calendar).
- Premium glassmorphic interface with AMOLED dark mode support.
- Deep linking & 1-tap assignment export to ROCIs Tasks.
