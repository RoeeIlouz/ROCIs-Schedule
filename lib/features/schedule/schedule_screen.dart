import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rocis_schedule/features/calendar_sync/services/sync_scheduler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rocis_schedule/features/assignments/add_assignment_screen.dart'
    show AssignmentPrefill;
import 'package:rocis_schedule/features/assignments/assignment_provider.dart';
import 'package:rocis_schedule/features/courses/course_provider.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';
import 'package:rocis_schedule/shared/theme/theme_provider.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/utils/bidi.dart';
import 'package:rocis_schedule/shared/utils/event_time_format.dart';
import 'package:rocis_schedule/shared/widgets/glass_container.dart';
import 'package:rocis_schedule/shared/widgets/command_palette_dialog.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:go_router/go_router.dart';
import 'package:rocis_schedule/shared/services/cross_app_bridge_service.dart';
import 'package:rocis_schedule/shared/services/deep_link.dart';
import 'package:rocis_schedule/features/schedule/widgets/weekly_timetable_grid.dart';
import 'package:rocis_schedule/features/schedule/widgets/schedule_empty_states.dart';
import 'package:rocis_schedule/features/schedule/widgets/exam_countdown_sheet.dart';
import 'package:rocis_schedule/features/schedule/widgets/day_due_strip.dart';
import 'package:rocis_schedule/features/tasks/synced_tasks_provider.dart';
import 'package:rocis_schedule/shared/widgets/account_button.dart';

import 'package:rocis_schedule/shared/widgets/countdown_share_card.dart';
part 'schedule_header.dart';
part 'schedule_event_dialog.dart';
part 'schedule_panels.dart';
part 'schedule_day_list.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  /// setState for the builders in the part files (extensions may not call
  /// the protected setState directly).
  void _rebuild(VoidCallback fn) => setState(fn);

  DateTime _selectedDate = DateTime.now();
  EventType? _selectedFilter;
  EventDomain? _selectedDomainFilter;
  bool _isTimetableGridView = true;

  /// Phone layout only: the week grid instead of the day list. Remembered
  /// across launches.
  bool _isMobileWeekView = false;
  static const _mobileWeekViewKey = 'schedule_mobile_week_view';

  @override
  void initState() {
    super.initState();
    _loadMobileViewPreference();
    ScheduleDeepLink.pendingEvent.addListener(_onPendingEvent);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || kIsWeb) return;
      SyncScheduler.syncIfDue(
        context.read<CourseProvider>(),
        AppLocalizations.of(context)!,
      );
    });
  }

  @override
  void dispose() {
    ScheduleDeepLink.pendingEvent.removeListener(_onPendingEvent);
    super.dispose();
  }

  void _onPendingEvent() {
    if (mounted) setState(() {});
  }

  /// Opens the event a rocisschedule://event link asked for, on its session's
  /// day, once the schedule has loaded.
  void _openPendingEvent(CourseProvider courseProvider) {
    final link = ScheduleDeepLink.pendingEvent.value;
    if (link == null || courseProvider.isLoading) return;
    ScheduleDeepLink.pendingEvent.value = null;

    final event = courseProvider.events
        .where((e) => e.id == link.eventId)
        .firstOrNull;
    if (event == null) return;
    final courses = {for (final c in courseProvider.courses) c.id: c};

    var day = link.day;
    if (day == null) {
      if (!event.recurring) {
        day = DateUtils.dateOnly(event.startTime);
      } else {
        // The next time the class meets, starting today.
        final today = DateUtils.dateOnly(DateTime.now());
        for (var i = 0; i < 28 && day == null; i++) {
          final d = today.add(Duration(days: i));
          if (courseProvider.occursOn(event, d, courses)) day = d;
        }
        day ??= today;
      }
    }

    setState(() => _selectedDate = day!);
    if (_isMobileWeekView) _setMobileWeekView(false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _showEventDetailsDialog(
        context,
        event,
        courses[event.courseId],
        AppLocalizations.of(context)!,
      );
    });
  }

  Future<void> _loadMobileViewPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_mobileWeekViewKey) ?? false;
    if (mounted && saved != _isMobileWeekView) {
      setState(() => _isMobileWeekView = saved);
    }
  }

  void _setMobileWeekView(bool value) {
    HapticFeedback.selectionClick();
    setState(() => _isMobileWeekView = value);
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setBool(_mobileWeekViewKey, value),
    );
  }

  bool _isEventOnDate(
    ScheduleEvent event,
    DateTime date,
    Map<String, Course> courses,
    CourseProvider courseProvider,
  ) => courseProvider.occursOn(event, date, courses);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final courseProvider = context.watch<CourseProvider>();

    if (courseProvider.isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(l10n.translate('loading')),
            ],
          ),
        ),
      );
    }

    if (ScheduleDeepLink.pendingEvent.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openPendingEvent(courseProvider);
      });
    }

    final courses = {for (var c in courseProvider.courses) c.id: c};

    // Filter events for the selected day and active domain/category filters
    final dayEvents =
        courseProvider.events.where((event) {
          if (!_isEventOnDate(event, _selectedDate, courses, courseProvider)) {
            return false;
          }
          if (_selectedDomainFilter != null &&
              event.domain != _selectedDomainFilter) {
            return false;
          }
          if (_selectedFilter != null && event.type != _selectedFilter) {
            return false;
          }
          return true;
        }).toList()..sort((a, b) {
          // Holidays and other day-long events lead the day.
          if (a.spansDays != b.spansDays) return a.spansDays ? -1 : 1;
          final timeA = a.startTime.hour * 60 + a.startTime.minute;
          final timeB = b.startTime.hour * 60 + b.startTime.minute;
          return timeA.compareTo(timeB);
        });

    final upcomingExams = courseProvider.events.where((e) {
      if (e.type != EventType.exam) return false;
      final now = DateTime.now();
      return e.startTime.isAfter(now.subtract(const Duration(hours: 2))) &&
          e.startTime.isBefore(now.add(const Duration(days: 30)));
    }).toList()..sort((a, b) => a.startTime.compareTo(b.startTime));

    return LayoutBuilder(
      builder: (context, constraints) {
        // Match the navigation shell, which decides by window width; the side
        // panel only fits when this screen itself is wide enough.
        final isDesktop = MediaQuery.sizeOf(context).width >= 850;
        final showSidePanel = constraints.maxWidth >= 900;
        final contentBottomPadding = isDesktop ? 24.0 : 100.0;
        final fabBottomPadding = isDesktop ? 16.0 : 84.0;

        final isFirstRun =
            courseProvider.courses.isEmpty && courseProvider.events.isEmpty;
        final filtersActive =
            _selectedFilter != null || _selectedDomainFilter != null;

        Widget dayBody;
        if (isFirstRun) {
          dayBody = ScheduleWelcome(bottomPadding: contentBottomPadding);
        } else if (dayEvents.isEmpty) {
          final next = filtersActive
              ? null
              : _findNextEvent(courseProvider, courses);
          dayBody = FreeDayState(
            nextEvent: next?.event,
            nextDate: next?.date,
            nextCourse: courses[next?.event.courseId],
            onJumpTo: (date) => setState(() => _selectedDate = date),
            filtersActive: filtersActive,
            onClearFilters: () => setState(() {
              _selectedFilter = null;
              _selectedDomainFilter = null;
            }),
          );
        } else {
          dayBody = ListView.builder(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 8,
              bottom: contentBottomPadding,
            ),
            itemCount: dayEvents.length,
            itemBuilder: (context, index) {
              final event = dayEvents[index];
              final course = courses[event.courseId];
              return _buildEventCard(context, event, course);
            },
          );
        }

        Widget mainTimetableContent = Column(
          children: [
            if (upcomingExams.isNotEmpty && !isDesktop)
              _buildUpcomingExamsBanner(upcomingExams, courses, l10n),
            _buildWeekStrip(courseProvider.events, courses, courseProvider),
            const SizedBox(height: 6),
            if (!isFirstRun) ...[
              _buildFilterChips(l10n),
              const SizedBox(height: 8),
              DayDueStrip(
                day: _selectedDate,
                assignments: context.watch<AssignmentProvider>().assignments,
                tasks: context.watch<SyncedTasksProvider?>()?.tasks ?? const [],
                courses: courses,
              ),
            ],
            Expanded(child: dayBody),
          ],
        );

        Widget buildWeekGrid({required bool compact}) => WeeklyTimetableGrid(
          events: courseProvider.events.where((event) {
            if (_selectedDomainFilter != null &&
                event.domain != _selectedDomainFilter) {
              return false;
            }
            if (_selectedFilter != null && event.type != _selectedFilter) {
              return false;
            }
            return true;
          }).toList(),
          courses: courses,
          selectedDate: _selectedDate,
          // On a phone, tapping a day header opens that day's list.
          onDateSelected: (day) {
            setState(() => _selectedDate = day);
            if (compact) _setMobileWeekView(false);
          },
          onEventTap: (event, course) =>
              _showEventDetailsDialog(context, event, course, l10n),
          onEmptySlotTap: (date, hour) => context.push(
            '/schedule/add-event',
            extra: DateTime(date.year, date.month, date.day, hour),
          ),
          courseProvider: courseProvider,
          use24HourFormat: context.watch<ThemeProvider>().use24HourFormat,
          compact: compact,
        );

        if (isDesktop) {
          final theme = Theme.of(context);
          final centerWorkspace = isFirstRun
              ? ScheduleWelcome(bottomPadding: contentBottomPadding)
              : _isTimetableGridView
              ? Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: buildWeekGrid(compact: false),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: mainTimetableContent,
                  ),
                );

          return Scaffold(
            body: Column(
              children: [
                _buildDesktopHeader(
                  context,
                  l10n,
                  theme,
                  showFilters: !isFirstRun,
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: centerWorkspace),
                      if (showSidePanel) ...[
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: theme.colorScheme.outlineVariant.withValues(
                            alpha: 0.2,
                          ),
                        ),
                        SizedBox(
                          width: 340,
                          child: _buildDesktopSidePanel(
                            context,
                            upcomingExams,
                            courses,
                            courseProvider,
                            dayEvents.length,
                            l10n,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final showMobileWeek = _isMobileWeekView && !isFirstRun;
        final isRtl = Directionality.of(context) == TextDirection.rtl;
        final mobileBody = showMobileWeek
            ? Column(
                children: [
                  if (upcomingExams.isNotEmpty)
                    _buildUpcomingExamsBanner(upcomingExams, courses, l10n),
                  const SizedBox(height: 6),
                  _buildFilterChips(l10n),
                  const SizedBox(height: 8),
                  Expanded(
                    // Swiping sideways changes the week, as on the day strip.
                    child: GestureDetector(
                      onHorizontalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        if (velocity.abs() < 200) return;
                        final forward = isRtl ? velocity > 0 : velocity < 0;
                        _shiftWeek(forward ? 1 : -1);
                      },
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          8,
                          0,
                          8,
                          contentBottomPadding - 8,
                        ),
                        child: buildWeekGrid(compact: true),
                      ),
                    ),
                  ),
                ],
              )
            : mainTimetableContent;

        return Scaffold(
          appBar: AppBar(
            title: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickDate,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        DateFormat('MMMM yyyy').format(_selectedDate),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 22),
                  ],
                ),
              ),
            ),
            actions: [
              if (!isFirstRun)
                IconButton(
                  icon: Icon(
                    _isMobileWeekView
                        ? Icons.view_agenda_outlined
                        : Icons.calendar_view_week_rounded,
                  ),
                  tooltip: l10n.translate(
                    _isMobileWeekView ? 'day_view' : 'week_view',
                  ),
                  onPressed: () => _setMobileWeekView(!_isMobileWeekView),
                ),
              IconButton(
                icon: const Icon(Icons.search_rounded),
                tooltip: l10n.translate('search'),
                onPressed: () => CommandPaletteDialog.show(context),
              ),
              if (!DateUtils.isSameDay(_selectedDate, DateTime.now()))
                IconButton(
                  icon: const Icon(Icons.today_rounded),
                  tooltip: l10n.translate('today'),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDate = DateTime.now());
                  },
                ),
              const AccountButton(),
              const SizedBox(width: 4),
            ],
          ),
          body: mobileBody,
          floatingActionButton: isFirstRun
              ? null
              : Padding(
                  padding: EdgeInsets.only(bottom: fabBottomPadding),
                  child: FloatingActionButton(
                    tooltip: l10n.translate('add_event'),
                    onPressed: () => context.push('/schedule/add-event'),
                    child: const Icon(Icons.add_rounded),
                  ),
                ),
        );
      },
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _selectedDate = picked);
  }

  /// Moves the selection a week back or forward.
  void _shiftWeek(int weeks) {
    HapticFeedback.selectionClick();
    setState(
      () => _selectedDate = _selectedDate.add(Duration(days: 7 * weeks)),
    );
  }

  /// The first event within a month after the selected day, for the free-day
  /// hint.
  ({ScheduleEvent event, DateTime date})? _findNextEvent(
    CourseProvider courseProvider,
    Map<String, Course> courses,
  ) {
    for (var offset = 1; offset <= 30; offset++) {
      final date = DateUtils.dateOnly(
        _selectedDate,
      ).add(Duration(days: offset));
      ScheduleEvent? earliest;
      for (final event in courseProvider.events) {
        if (!courseProvider.occursOn(event, date, courses)) continue;
        final minutes = event.startTime.hour * 60 + event.startTime.minute;
        if (earliest == null ||
            minutes <
                earliest.startTime.hour * 60 + earliest.startTime.minute) {
          earliest = event;
        }
      }
      if (earliest != null) return (event: earliest, date: date);
    }
    return null;
  }

  List<DateTime> _getWeekDays(DateTime reference) {
    final int differenceFromSunday = reference.weekday % 7;
    final sunday = reference.subtract(Duration(days: differenceFromSunday));
    return List.generate(7, (i) => sunday.add(Duration(days: i)));
  }
}
