part of 'schedule_screen.dart';

extension _ScheduleDayList on _ScheduleScreenState {
  Widget _buildEventCard(
    BuildContext context,
    ScheduleEvent event,
    Course? course,
  ) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isDark = theme.brightness == Brightness.dark;
    final effectiveColor = event.colorFor(course) ?? theme.colorScheme.primary;

    return Dismissible(
      key: Key(event.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20.0),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
          size: 28,
        ),
      ),
      confirmDismiss: (direction) async {
        return await _showDeleteConfirmation(context, l10n, event.title);
      },
      onDismissed: (direction) {
        final provider = context.read<CourseProvider>()..deleteEvent(event.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.translate('event_deleted')),
            action: SnackBarAction(
              label: l10n.translate('undo'),
              onPressed: () => provider.addEvent(event),
            ),
          ),
        );
      },
      child: GlassContainer(
        tintColor: effectiveColor,
        margin: const EdgeInsets.only(bottom: 12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? effectiveColor.withValues(alpha: 0.25)
              : effectiveColor.withValues(alpha: 0.18),
          width: 1.0,
        ),
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: () => _showEventDetailsDialog(context, event, course, l10n),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 3.5,
                      height: 42,
                      decoration: BoxDecoration(
                        color: effectiveColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (event.domain != EventDomain.academic) ...[
                                Icon(
                                  event.domain.icon,
                                  size: 14,
                                  color: effectiveColor,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: BidiText(
                                  event.title,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (course != null) ...[
                            const SizedBox(height: 2),
                            BidiText(
                              course.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: effectiveColor,
                              ),
                            ),
                          ] else if (event.domain != EventDomain.academic) ...[
                            const SizedBox(height: 2),
                            Text(
                              event.domain == EventDomain.work
                                  ? l10n.translate('domain_work')
                                  : l10n.translate('domain_personal'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: effectiveColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (event.location.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: BidiText(
                          event.location,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _buildChip(
                            context,
                            formatEventTimeRange(
                              event,
                              l10n,
                              use24HourFormat: context
                                  .read<ThemeProvider>()
                                  .use24HourFormat,
                            ),
                            event.allDay
                                ? Icons.wb_sunny_rounded
                                : Icons.access_time_rounded,
                            effectiveColor.withValues(
                              alpha: isDark ? 0.2 : 0.12,
                            ),
                            isDark ? Colors.white : Colors.black87,
                          ),
                          if (formatDayOfSpan(event, _selectedDate, l10n)
                              case final daySpan?)
                            _buildChip(
                              context,
                              daySpan,
                              Icons.calendar_month_rounded,
                              effectiveColor.withValues(
                                alpha: isDark ? 0.2 : 0.12,
                              ),
                              isDark ? Colors.white : Colors.black87,
                            ),
                          _buildChip(
                            context,
                            _getEventTypeName(event.type, l10n),
                            Icons.label_outline_rounded,
                            theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.5),
                            theme.colorScheme.onSurface.withValues(alpha: 0.8),
                          ),
                        ],
                      ),
                    ),
                    if (context
                        .watch<ThemeProvider>()
                        .tasksSendActionsEnabled) ...[
                      IconButton(
                        icon: Icon(
                          Icons.outbox_rounded,
                          size: 18,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                        tooltip: l10n.translate('send_to_tasks'),
                        onPressed: () async {
                          HapticFeedback.selectionClick();
                          final launched =
                              await CrossAppBridgeService.sendEventToTasks(
                                event: event,
                                course: course,
                              );
                          if (context.mounted && launched) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l10n.translate('exported_to_tasks'),
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(
    BuildContext context,
    AppLocalizations l10n,
    String eventTitle,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.translate('delete_event')),
        content: Text(
          l10n
              .translate('delete_event_confirm')
              .replaceAll('{title}', eventTitle),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.translate('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10n.translate('delete')),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekStrip(
    List<ScheduleEvent> allEvents,
    Map<String, Course> courses,
    CourseProvider courseProvider,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final startOfWeek = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday % 7),
    );

    final isRtl = Directionality.of(context) == TextDirection.rtl;

    // Seven equal columns fit any phone width; swiping changes the week.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity.abs() < 200) return;
        final forward = isRtl ? velocity > 0 : velocity < 0;
        _shiftWeek(forward ? 1 : -1);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: List.generate(7, (index) {
            final date = startOfWeek.add(Duration(days: index));
            final isSelected = DateUtils.isSameDay(date, _selectedDate);
            final isToday = DateUtils.isSameDay(date, DateTime.now());
            final dayEvents = allEvents
                .where((e) => _isEventOnDate(e, date, courses, courseProvider))
                .toList();
            final hasExam = dayEvents.any((e) => e.type == EventType.exam);

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _rebuild(() => _selectedDate = date);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 76,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : (isToday
                              ? theme.colorScheme.primary.withValues(
                                  alpha: isDark ? 0.2 : 0.1,
                                )
                              : Colors.transparent),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : (isToday
                                ? theme.colorScheme.primary.withValues(
                                    alpha: 0.4,
                                  )
                                : theme.colorScheme.outlineVariant),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.4,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _getWeekdayName(date),
                        style: TextStyle(
                          color: isSelected
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface.withValues(
                                  alpha: 0.6,
                                ),
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        date.day.toString(),
                        style: TextStyle(
                          color: isSelected
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (dayEvents.isNotEmpty)
                        Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.onPrimary
                                : (hasExam
                                      ? const Color(0xFFEF4444)
                                      : theme.colorScheme.primary),
                            shape: BoxShape.circle,
                          ),
                        )
                      else
                        const SizedBox(height: 5),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildChip(
    BuildContext context,
    String label,
    IconData icon,
    Color bgColor,
    Color fgColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fgColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _getWeekdayName(DateTime date) {
    final l10n = AppLocalizations.of(context)!;
    if (l10n.locale.languageCode == 'he') {
      const days = ['א\'', 'ב\'', 'ג\'', 'ד\'', 'ה\'', 'ו\'', 'ש\''];
      return days[date.weekday % 7];
    }
    return DateFormat.E().format(date);
  }
}
