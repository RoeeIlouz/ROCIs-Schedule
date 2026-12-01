import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rocis_schedule/features/courses/course_provider.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';
import 'package:rocis_schedule/shared/services/event_collision_service.dart';
import 'package:rocis_schedule/shared/theme/theme_provider.dart';
import 'package:rocis_schedule/shared/widgets/app_button.dart';
import 'package:rocis_schedule/shared/widgets/app_text_field.dart';
import 'package:rocis_schedule/shared/widgets/color_swatch_picker.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/utils/bidi.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:go_router/go_router.dart';

part 'add_event_sections.dart';

class AddEventScreen extends StatefulWidget {
  /// The event to edit; null to create a new one.
  final ScheduleEvent? eventToEdit;

  /// Pre-fills a new event's date and start hour (e.g. a tapped grid slot).
  final DateTime? initialStart;

  /// Optional pre-selected course ID
  final String? initialCourseId;

  /// Optional pre-selected event type
  final EventType? initialType;

  /// Optional pre-filled title
  final String? initialTitle;

  const AddEventScreen({
    super.key,
    this.eventToEdit,
    this.initialStart,
    this.initialCourseId,
    this.initialType,
    this.initialTitle,
  });

  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  /// setState for the builders in the part files (extensions may not call
  /// the protected setState directly).
  void _rebuild(VoidCallback fn) => setState(fn);

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  EventDomain _selectedDomain = EventDomain.academic;
  Color? _customColor;

  static const List<Color> _workColorPalette = [
    Color(0xFF0284C7), // Sky Blue (Default Work)
    Color(0xFF0D9488), // Teal
    Color(0xFF2563EB), // Royal Blue
    Color(0xFF4F46E5), // Indigo
    Color(0xFF0891B2), // Cyan
    Color(0xFF475569), // Slate
  ];

  /// Swatches for giving a school event its own color.
  static const List<Color> _academicColorPalette = [
    Color(0xFFEF4444), // Red (exams)
    Color(0xFFF59E0B), // Amber
    Color(0xFF10B981), // Emerald
    Color(0xFF0EA5E9), // Sky Blue
    Color(0xFF8B5CF6), // Violet
  ];

  static const List<Color> _personalColorPalette = [
    Color(0xFF8B5CF6), // Purple (Default Personal)
    Color(0xFFEC4899), // Pink
    Color(0xFFF59E0B), // Amber
    Color(0xFF10B981), // Emerald
    Color(0xFFE11D48), // Rose
    Color(0xFFF97316), // Orange
  ];

  /// Academic events pick a semester first, then one of its courses.
  String? _selectedSemesterId;
  String? _selectedCourseId;
  final _locationFocus = FocusNode();
  EventType _selectedType = EventType.classType;
  DateTime _eventDate = DateTime.now();

  /// Last day of a one-time event; later than [_eventDate] for multi-day
  /// events such as holidays or trips.
  DateTime _endDate = DateTime.now();
  bool _allDay = false;
  TimeOfDay _startTimeOfDay = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTimeOfDay = const TimeOfDay(hour: 10, minute: 30);
  final List<int> _selectedDays = [];
  bool _recurring = true;
  bool _isLoading = false;

  bool get _isEditing => widget.eventToEdit != null;

  @override
  void initState() {
    super.initState();
    final event = widget.eventToEdit;
    if (event != null) {
      _titleController.text = event.title;
      _locationController.text = event.location;
      _notesController.text = event.notes;
      _selectedDomain = event.domain;
      _customColor = event.color;
      _selectedCourseId = event.courseId.isEmpty ? null : event.courseId;
      _selectedType = event.type;
      _eventDate = event.startTime;
      _endDate = event.recurring ? event.startTime : event.endTime;
      _allDay = event.allDay;
      if (!event.allDay) {
        _startTimeOfDay = TimeOfDay.fromDateTime(event.startTime);
        _endTimeOfDay = TimeOfDay.fromDateTime(event.endTime);
      }
      _selectedDays.addAll(event.daysOfWeek);
      _recurring = event.recurring;
      return;
    }

    if (widget.initialTitle != null) {
      _titleController.text = widget.initialTitle!;
    }
    if (widget.initialCourseId != null) {
      _selectedCourseId = widget.initialCourseId;
    }
    if (widget.initialType != null) {
      _selectedType = widget.initialType!;
      if (widget.initialType == EventType.study) {
        _recurring = false;
      }
    }

    final start = widget.initialStart;
    if (start != null) {
      _eventDate = start;
      _endDate = start;
      _startTimeOfDay = TimeOfDay.fromDateTime(start);
      _endTimeOfDay = TimeOfDay(hour: (start.hour + 1) % 24, minute: 0);
      _selectedDays.add(start.weekday % 7);
      return;
    }
    final now = DateTime.now();
    _startTimeOfDay = TimeOfDay(
      hour: now.hour,
      minute: (now.minute ~/ 15) * 15,
    );
    _endTimeOfDay = TimeOfDay(
      hour: (now.hour + 1) % 24,
      minute: (now.minute ~/ 15) * 15,
    );
    _selectedDays.add(now.weekday % 7);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    _locationFocus.dispose();
    super.dispose();
  }

  /// The semester shown and the course chosen within it. Until the user
  /// picks, the semester is the edited course's, else the one the event's
  /// date falls in, else the first that has courses.
  ({
    List<Semester> semesters,
    String? semesterId,
    List<Course> courses,
    String? courseId,
  })
  _resolveCourse(CourseProvider provider) {
    final semesters = provider.semestersWithCourses;
    bool offered(String? id) => semesters.any((s) => s.id == id);
    final chosenCourse = provider.courses
        .where((c) => c.id == _selectedCourseId)
        .firstOrNull;
    final semesterId = offered(_selectedSemesterId)
        ? _selectedSemesterId
        : chosenCourse != null
        ? CourseProvider.semesterIdOf(chosenCourse)
        : offered(provider.semesterOn(_eventDate)?.id)
        ? provider.semesterOn(_eventDate)!.id
        : semesters.firstOrNull?.id;
    final courses = provider.courses
        .where((c) => CourseProvider.semesterIdOf(c) == semesterId)
        .toList();
    final courseId = courses.any((c) => c.id == _selectedCourseId)
        ? _selectedCourseId
        : courses.firstOrNull?.id;
    return (
      semesters: semesters,
      semesterId: semesterId,
      courses: courses,
      courseId: courseId,
    );
  }

  String _semesterName(Semester semester, AppLocalizations l10n) {
    switch (semester.id) {
      case 'semester_1':
        return l10n.translate('first_semester');
      case 'semester_2':
        return l10n.translate('second_semester');
      case 'semester_summer':
        return l10n.translate('summer_semester');
      default:
        return semester.name;
    }
  }

  void _cancelOrClose() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/schedule');
    }
  }

  DateTime _buildDateTime(DateTime baseDate, TimeOfDay time) {
    return DateTime(
      baseDate.year,
      baseDate.month,
      baseDate.day,
      time.hour,
      time.minute,
    );
  }

  /// Start and end of the event as entered. All-day events run from the
  /// first day's midnight to the last day's 23:59.
  ({DateTime start, DateTime end}) _eventRange() {
    if (_recurring) {
      return (
        start: _buildDateTime(_eventDate, _startTimeOfDay),
        end: _buildDateTime(_eventDate, _endTimeOfDay),
      );
    }
    if (_allDay) {
      return (
        start: DateUtils.dateOnly(_eventDate),
        end: _buildDateTime(_endDate, const TimeOfDay(hour: 23, minute: 59)),
      );
    }
    return (
      start: _buildDateTime(_eventDate, _startTimeOfDay),
      end: _buildDateTime(_endDate, _endTimeOfDay),
    );
  }

  Future<void> _pickDate({bool isEnd = false}) async {
    final current = isEnd ? _endDate : _eventDate;
    final yearAgo = DateTime(DateTime.now().year - 1);
    // Editing an old event must not start before the picker's range.
    final earliest = current.isBefore(yearAgo) ? current : yearAgo;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: isEnd ? DateUtils.dateOnly(_eventDate) : earliest,
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked == null) return;
    setState(() {
      if (isEnd) {
        _endDate = picked;
      } else {
        // Moving the start keeps the event's length in days.
        final days = DateTime.utc(_endDate.year, _endDate.month, _endDate.day)
            .difference(
              DateTime.utc(_eventDate.year, _eventDate.month, _eventDate.day),
            )
            .inDays;
        _eventDate = picked;
        _endDate = DateUtils.addDaysToDate(picked, days.clamp(0, 365));
      }
    });
  }

  Future<void> _pickTime(bool isStart) async {
    final initial = isStart ? _startTimeOfDay : _endTimeOfDay;
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTimeOfDay = picked;
          final startMinutes = picked.hour * 60 + picked.minute;
          final endMinutes = _endTimeOfDay.hour * 60 + _endTimeOfDay.minute;
          final sameDay =
              _recurring || DateUtils.isSameDay(_eventDate, _endDate);
          if (sameDay && endMinutes <= startMinutes) {
            _endTimeOfDay = TimeOfDay(
              hour: (picked.hour + 1) % 24,
              minute: picked.minute,
            );
          }
        } else {
          _endTimeOfDay = picked;
        }
      });
    }
  }

  Future<void> _saveEvent() async {
    final l10n = AppLocalizations.of(context)!;
    final isAcademic = _selectedDomain == EventDomain.academic;
    final effectiveCourseId = _resolveCourse(
      context.read<CourseProvider>(),
    ).courseId;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (isAcademic && effectiveCourseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.translate('select_course_error'))),
      );
      return;
    }

    if (_recurring && _selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.translate('select_days_error'))),
      );
      return;
    }

    final range = _eventRange();
    final startDateTime = range.start;
    final endDateTime = range.end;

    if (endDateTime.isBefore(startDateTime) ||
        endDateTime.isAtSameMomentAs(startDateTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.translate('invalid_time_range'))),
      );
      return;
    }

    setState(() => _isLoading = true);
    HapticFeedback.lightImpact();
    try {
      final event = ScheduleEvent(
        id: widget.eventToEdit?.id ?? const Uuid().v4(),
        title: _titleController.text.trim(),
        courseId: isAcademic ? (effectiveCourseId ?? '') : '',
        type: isAcademic ? _selectedType : EventType.other,
        startTime: startDateTime,
        endTime: endDateTime,
        location: _locationController.text.trim(),
        notes: _notesController.text.trim(),
        recurring: _recurring,
        daysOfWeek: _selectedDays,
        domain: _selectedDomain,
        color: _customColor,
        allDay: !_recurring && _allDay,
      );

      await context.read<CourseProvider>().addEvent(event);
      if (mounted) {
        _cancelOrClose();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getEventTypeName(EventType type, AppLocalizations l10n) {
    switch (type) {
      case EventType.classType:
        return l10n.translate('class_type');
      case EventType.exam:
        return l10n.translate('exam');
      case EventType.lab:
        return l10n.translate('lab');
      case EventType.study:
        return l10n.translate('study');
      case EventType.other:
        return l10n.translate('other');
    }
  }

  String _formatTimeOfDay(BuildContext context, TimeOfDay time) {
    bool use24 = false;
    try {
      use24 = Provider.of<ThemeProvider>(
        context,
        listen: false,
      ).use24HourFormat;
    } catch (_) {
      use24 = MediaQuery.maybeOf(context)?.alwaysUse24HourFormat ?? false;
    }
    final dt = DateTime(2026, 1, 1, time.hour, time.minute);
    if (use24) {
      return DateFormat.Hm().format(dt);
    }
    return DateFormat.jm().format(dt);
  }

  String _getWeekdayName(int index) {
    final l10n = AppLocalizations.of(context)!;
    if (l10n.locale.languageCode == 'he') {
      const days = ['א\'', 'ב\'', 'ג\'', 'ד\'', 'ה\'', 'ו\'', 'ש\''];
      return days[index % 7];
    }
    // 2023-01-01 was a Sunday.
    return DateFormat.E().format(DateTime(2023, 1, 1 + index % 7));
  }

  @override
  Widget build(BuildContext context) {
    final courseProvider = context.watch<CourseProvider>();
    final courses = courseProvider.courses;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isWide = MediaQuery.of(context).size.width >= 768;

    final courseChoice = _resolveCourse(courseProvider);
    final initialCourseId = courseChoice.courseId;

    final coursesMap = {for (var c in courses) c.id: c};

    // Construct candidate event for live collision detection
    final range = _eventRange();
    final candidateEvent = ScheduleEvent(
      id: '',
      title: _titleController.text.trim(),
      courseId: _selectedDomain == EventDomain.academic
          ? (initialCourseId ?? '')
          : '',
      type: _selectedDomain == EventDomain.academic
          ? _selectedType
          : EventType.other,
      startTime: range.start,
      endTime: range.end,
      location: _locationController.text.trim(),
      notes: _notesController.text.trim(),
      recurring: _recurring,
      daysOfWeek: _selectedDays,
      domain: _selectedDomain,
      color: _customColor,
      allDay: !_recurring && _allDay,
    );

    final otherEvents = courseProvider.events
        .where((e) => e.id != widget.eventToEdit?.id)
        .toList();
    final detectedConflicts = EventCollisionService.findConflicts(
      candidate: candidateEvent,
      existingEvents: otherEvents,
    );
    final hasWorkAcademic = EventCollisionService.hasWorkAcademicConflict(
      candidate: candidateEvent,
      existingEvents: otherEvents,
    );

    final semesterDropdown = DropdownButtonFormField<String>(
      // Rebuilt when the default semester changes before the user picks.
      key: ValueKey('semester_${courseChoice.semesterId}'),
      isExpanded: true,
      initialValue: courseChoice.semesterId,
      decoration: InputDecoration(
        labelText: l10n.translate('semester'),
        prefixIcon: const Icon(Icons.calendar_month_rounded, size: 20),
      ),
      items: [
        for (final semester in courseChoice.semesters)
          DropdownMenuItem(
            value: semester.id,
            child: Text(
              _semesterName(semester, l10n),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (v) => setState(() {
        _selectedSemesterId = v;
        // The previous course belongs to another semester.
        _selectedCourseId = null;
      }),
    );

    final courseDropdown = DropdownButtonFormField<String>(
      // A new semester brings a new list, so start the field over.
      key: ValueKey('course_${courseChoice.semesterId}'),
      isExpanded: true,
      initialValue: initialCourseId,
      decoration: InputDecoration(
        labelText: l10n.translate('course'),
        prefixIcon: const Icon(Icons.school_outlined, size: 20),
      ),
      items: [
        for (final c in courseChoice.courses)
          DropdownMenuItem(
            value: c.id,
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsetsDirectional.only(end: 8),
                  decoration: BoxDecoration(
                    color: c.color,
                    shape: BoxShape.circle,
                  ),
                ),
                Flexible(
                  child: BidiText(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
      onChanged: (v) => setState(() => _selectedCourseId = v),
    );

    final typeDropdown = DropdownButtonFormField<EventType>(
      isExpanded: true,
      initialValue: _selectedType,
      decoration: InputDecoration(
        labelText: l10n.translate('type'),
        prefixIcon: const Icon(Icons.category_outlined, size: 20),
      ),
      items: EventType.values.map((v) {
        return DropdownMenuItem(
          value: v,
          child: Text(_getEventTypeName(v, l10n)),
        );
      }).toList(),
      onChanged: (v) {
        if (v != null) setState(() => _selectedType = v);
      },
    );

    // Places from earlier events, this course's first.
    final locationField = RawAutocomplete<String>(
      textEditingController: _locationController,
      focusNode: _locationFocus,
      optionsBuilder: (value) => courseProvider.locationSuggestions(
        courseId: initialCourseId,
        query: value.text,
      ),
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
          AppTextField(
            label: l10n.translate('location'),
            hint: l10n.translate('hint_location'),
            controller: controller,
            focusNode: focusNode,
            prefixIcon: Icons.location_on_outlined,
          ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: AlignmentDirectional.topStart,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240, maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              shrinkWrap: true,
              children: [
                for (final place in options)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined, size: 18),
                    title: BidiText(place),
                    onTap: () => onSelected(place),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    final formContent = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Domain Segmented Button
          Center(
            child: SegmentedButton<EventDomain>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<EventDomain>(
                  value: EventDomain.academic,
                  icon: const Icon(Icons.school_outlined, size: 16),
                  label: Text(l10n.translate('domain_academic')),
                ),
                ButtonSegment<EventDomain>(
                  value: EventDomain.work,
                  icon: const Icon(Icons.work_outline_rounded, size: 16),
                  label: Text(l10n.translate('domain_work')),
                ),
                ButtonSegment<EventDomain>(
                  value: EventDomain.personal,
                  icon: const Icon(Icons.person_outline_rounded, size: 16),
                  label: Text(l10n.translate('domain_personal')),
                ),
              ],
              selected: {_selectedDomain},
              onSelectionChanged: (newSelection) {
                HapticFeedback.selectionClick();
                setState(() {
                  _selectedDomain = newSelection.first;
                  // Each kind starts from its own default: school events
                  // follow the course, the others take their first swatch.
                  _customColor = switch (_selectedDomain) {
                    EventDomain.academic => null,
                    EventDomain.work => _workColorPalette.first,
                    EventDomain.personal => _personalColorPalette.first,
                  };
                });
              },
            ),
          ),
          const SizedBox(height: 20),

          // Live Collision Detection Banner
          if (detectedConflicts.isNotEmpty) ...[
            _buildConflictBanner(
              conflicts: detectedConflicts,
              hasWorkAcademic: hasWorkAcademic,
              coursesMap: coursesMap,
              l10n: l10n,
              theme: theme,
            ),
          ],

          if (_selectedDomain == EventDomain.academic && courses.isEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.school_outlined,
                    size: 32,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.translate('no_courses_add_event_hint'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/courses/add'),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.translate('add_course_first')),
                  ),
                ],
              ),
            ),

          // Title Field
          AppTextField(
            label: l10n.translate('event_title'),
            hint: _selectedDomain == EventDomain.academic
                ? l10n.translate('hint_event_academic')
                : (_selectedDomain == EventDomain.work
                      ? l10n.translate('hint_event_work')
                      : l10n.translate('hint_event_personal')),
            controller: _titleController,
            validator: (v) => (v != null && v.trim().isNotEmpty)
                ? null
                : l10n.translate('field_required'),
          ),
          const SizedBox(height: 16),

          // Domain-specific fields
          if (_selectedDomain == EventDomain.academic) ...[
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: semesterDropdown),
                  const SizedBox(width: 16),
                  Expanded(flex: 3, child: courseDropdown),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: typeDropdown),
                ],
              )
            else ...[
              semesterDropdown,
              const SizedBox(height: 16),
              courseDropdown,
              const SizedBox(height: 16),
              typeDropdown,
            ],
            const SizedBox(height: 16),
            Text(
              l10n.translate('event_color'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            // Follows the course unless the event gets a color of its own.
            ColorSwatchPicker(
              presets: _academicColorPalette,
              selected: _customColor,
              autoColor:
                  courseChoice.courses
                      .where((c) => c.id == initialCourseId)
                      .firstOrNull
                      ?.color ??
                  theme.colorScheme.primary,
              autoLabel: l10n.translate('follow_course_color'),
              sheetTitle: l10n.translate('event_color'),
              onChanged: (c) => setState(() => _customColor = c),
            ),
          ] else if (_selectedDomain == EventDomain.work) ...[
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: AppTextField(
                      label: l10n.translate('workplace'),
                      hint: l10n.translate('workplace_hint'),
                      controller: _locationController,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.translate('event_color'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ColorSwatchPicker(
                          presets: _workColorPalette,
                          selected: _customColor,
                          sheetTitle: l10n.translate('event_color'),
                          onChanged: (c) => setState(() => _customColor = c),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              AppTextField(
                label: l10n.translate('workplace'),
                hint: l10n.translate('workplace_hint'),
                controller: _locationController,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.translate('event_color'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ColorSwatchPicker(
                presets: _workColorPalette,
                selected: _customColor,
                sheetTitle: l10n.translate('event_color'),
                onChanged: (c) => setState(() => _customColor = c),
              ),
            ],
          ] else ...[
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: AppTextField(
                      label: l10n.translate('location'),
                      hint: l10n.translate('hint_place'),
                      controller: _locationController,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.translate('event_color'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ColorSwatchPicker(
                          presets: _personalColorPalette,
                          selected: _customColor,
                          sheetTitle: l10n.translate('event_color'),
                          onChanged: (c) => setState(() => _customColor = c),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            else ...[
              AppTextField(
                label: l10n.translate('location'),
                hint: l10n.translate('hint_place'),
                controller: _locationController,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.translate('event_color'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ColorSwatchPicker(
                presets: _personalColorPalette,
                selected: _customColor,
                sheetTitle: l10n.translate('event_color'),
                onChanged: (c) => setState(() => _customColor = c),
              ),
            ],
          ],
          const SizedBox(height: 20),

          // Date & Time Container
          _buildDateTimeCard(l10n, theme, isWide),
          const SizedBox(height: 20),

          // Location Field (for academic mode)
          if (_selectedDomain == EventDomain.academic) ...[
            locationField,
            const SizedBox(height: 16),
          ],

          // Notes Field
          AppTextField(
            label: l10n.translate('notes'),
            hint: l10n.translate('hint_event_notes'),
            controller: _notesController,
            maxLines: 3,
          ),
          const SizedBox(height: 32),

          // Action Buttons
          if (isWide)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _cancelOrClose,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(l10n.translate('cancel')),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 170,
                  child: AppButton(
                    text: l10n.translate('save_event'),
                    isLoading: _isLoading,
                    onPressed: _saveEvent,
                  ),
                ),
              ],
            )
          else
            AppButton(
              text: l10n.translate('save_event'),
              isLoading: _isLoading,
              onPressed: _saveEvent,
            ),
        ],
      ),
    );

    if (isWide) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surfaceContainerLowest,
          elevation: 0,
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _cancelOrClose,
          ),
          title: Text(
            l10n.translate(_isEditing ? 'edit_event' : 'add_event'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Material(
                color: theme.colorScheme.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.calendar_month_rounded,
                              color: theme.colorScheme.onPrimaryContainer,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.translate(
                                    _isEditing ? 'edit_event' : 'add_event',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Schedule academic classes, work shifts, or personal appointments',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Divider(height: 1),
                      const SizedBox(height: 24),
                      formContent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.translate(_isEditing ? 'edit_event' : 'add_event'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: formContent,
      ),
    );
  }
}
