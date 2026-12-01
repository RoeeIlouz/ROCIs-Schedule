part of 'schedule_screen.dart';

extension _SchedulePanels on _ScheduleScreenState {
  Widget _buildDesktopSidePanel(
    BuildContext context,
    List<ScheduleEvent> upcomingExams,
    Map<String, Course> courses,
    CourseProvider courseProvider,
    int todayEventsCount,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day Overview Card
          GlassContainer(
            borderRadius: BorderRadius.circular(18),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.translate('academic_overview'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  DateFormat.yMMMMEEEEd().format(_selectedDate),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.12,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$todayEventsCount ${l10n.translate('events')}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!DateUtils.isSameDay(_selectedDate, now))
                      TextButton.icon(
                        onPressed: () {
                          _rebuild(() => _selectedDate = DateTime.now());
                        },
                        icon: const Icon(Icons.restore_rounded, size: 16),
                        label: Text(
                          l10n.translate('today'),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Upcoming Exams Section Header
          Row(
            children: [
              Icon(
                Icons.assignment_late_rounded,
                size: 18,
                color: theme.colorScheme.error,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.translate('filter_exams'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (upcomingExams.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${upcomingExams.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Exams List or Empty
          if (upcomingExams.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.2,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.translate('no_events'),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...upcomingExams.map((exam) {
              final course = courses[exam.courseId];
              final diff = exam.startTime.difference(now);
              final daysLeft = diff.inDays;
              String timeText;
              if (diff.isNegative) {
                timeText = l10n.translate('in_progress');
              } else if (daysLeft == 0) {
                timeText = l10n
                    .translate('today_at')
                    .replaceAll(
                      '{time}',
                      DateFormat.Hm().format(exam.startTime),
                    );
              } else if (daysLeft == 1) {
                timeText = l10n.translate('tomorrow');
              } else {
                timeText = l10n
                    .translate('days_left')
                    .replaceAll('{days}', daysLeft.toString());
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                child: GlassContainer(
                  tintColor: theme.colorScheme.error,
                  borderRadius: BorderRadius.circular(14),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              exam.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.error.withValues(
                                alpha: isDark ? 0.2 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              timeText,
                              style: TextStyle(
                                color: theme.colorScheme.error,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (course != null)
                        Text(
                          course.name,
                          style: TextStyle(
                            color: course.color,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.5,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat.yMMMd().add_Hm().format(exam.startTime),
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildFilterChips(AppLocalizations l10n) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          FilterChip(
            label: Text(l10n.translate('filter_all')),
            selected: _selectedDomainFilter == null && _selectedFilter == null,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (_) {
              HapticFeedback.selectionClick();
              _rebuild(() {
                _selectedDomainFilter = null;
                _selectedFilter = null;
              });
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: const Icon(Icons.school_outlined, size: 14),
            label: Text(l10n.translate('filter_academic')),
            selected: _selectedDomainFilter == EventDomain.academic,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (selected) {
              HapticFeedback.selectionClick();
              _rebuild(
                () => _selectedDomainFilter = selected
                    ? EventDomain.academic
                    : null,
              );
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: const Icon(Icons.work_outline_rounded, size: 14),
            label: Text(l10n.translate('filter_work')),
            selected: _selectedDomainFilter == EventDomain.work,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (selected) {
              HapticFeedback.selectionClick();
              _rebuild(
                () =>
                    _selectedDomainFilter = selected ? EventDomain.work : null,
              );
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: const Icon(Icons.person_outline_rounded, size: 14),
            label: Text(l10n.translate('filter_personal')),
            selected: _selectedDomainFilter == EventDomain.personal,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (selected) {
              HapticFeedback.selectionClick();
              _rebuild(
                () => _selectedDomainFilter = selected
                    ? EventDomain.personal
                    : null,
              );
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(l10n.translate('filter_classes')),
            selected: _selectedFilter == EventType.classType,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (selected) {
              HapticFeedback.selectionClick();
              _rebuild(
                () => _selectedFilter = selected ? EventType.classType : null,
              );
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(l10n.translate('filter_exams')),
            selected: _selectedFilter == EventType.exam,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (selected) {
              HapticFeedback.selectionClick();
              _rebuild(
                () => _selectedFilter = selected ? EventType.exam : null,
              );
            },
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(l10n.translate('filter_labs')),
            selected: _selectedFilter == EventType.lab,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (selected) {
              HapticFeedback.selectionClick();
              _rebuild(() => _selectedFilter = selected ? EventType.lab : null);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingExamsBanner(
    List<ScheduleEvent> exams,
    Map<String, Course> courses,
    AppLocalizations l10n,
  ) {
    return SizedBox(
      height: 96,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: exams.length,
        itemBuilder: (context, index) {
          final theme = Theme.of(context);
          final errorColor = theme.colorScheme.error;
          final exam = exams[index];
          final course = courses[exam.courseId];
          final diff = exam.startTime.difference(DateTime.now());
          final daysLeft = diff.inDays;
          String timeText;
          if (diff.isNegative) {
            timeText = l10n.translate('in_progress');
          } else if (daysLeft == 0) {
            timeText = l10n
                .translate('today_at')
                .replaceAll('{time}', DateFormat.Hm().format(exam.startTime));
          } else if (daysLeft == 1) {
            timeText = l10n.translate('tomorrow');
          } else {
            timeText = l10n
                .translate('days_left')
                .replaceAll('{days}', daysLeft.toString());
          }

          return Container(
            width: 260,
            margin: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => showExamCountdownSheet(context, exam, course),
              child: GlassContainer(
                tintColor: errorColor,
                borderRadius: BorderRadius.circular(16),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: errorColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.assignment_late_rounded,
                        color: errorColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            exam.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (course != null)
                            Text(
                              course.name,
                              style: TextStyle(
                                color: course.color,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                            ),
                          const SizedBox(height: 2),
                          Text(
                            timeText,
                            style: TextStyle(
                              color: errorColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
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
}
