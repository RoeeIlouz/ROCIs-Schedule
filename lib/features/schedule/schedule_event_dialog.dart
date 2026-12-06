part of 'schedule_screen.dart';

extension _ScheduleEventDialog on _ScheduleScreenState {
  void _showEventDetailsDialog(
    BuildContext context,
    ScheduleEvent event,
    Course? course,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final effectiveColor = event.colorFor(course) ?? theme.colorScheme.primary;

    final use24Hour = context.read<ThemeProvider>().use24HourFormat;
    final secondary = theme.colorScheme.onSurface.withValues(alpha: 0.6);
    final daySpan = formatDayOfSpan(event, _selectedDate, l10n);

    // The session being viewed: a recurring class meets on the selected day,
    // a one-off event on its own date. Assignments are tied to that session.
    final lectureDay = DateUtils.dateOnly(
      event.recurring ? _selectedDate : event.startTime,
    );
    final lectureAssignments =
        context
            .read<AssignmentProvider>()
            .assignments
            .where(
              (a) =>
                  a.lectureEventId == event.id &&
                  a.lectureDate != null &&
                  DateUtils.isSameDay(a.lectureDate, lectureDay),
            )
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsetsDirectional.fromSTEB(24, 16, 8, 0),
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(12, 0, 16, 12),
        title: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: effectiveColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BidiText(
                event.title.isNotEmpty ? event.title : (course?.name ?? ''),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              tooltip: l10n.translate('close'),
              visualDensity: VisualDensity.compact,
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event.domain != EventDomain.academic) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: effectiveColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(event.domain.icon, size: 14, color: effectiveColor),
                    const SizedBox(width: 6),
                    Text(
                      event.domain == EventDomain.work
                          ? l10n.translate('domain_work')
                          : l10n.translate('domain_personal'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: effectiveColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (course != null) ...[
              BidiText(
                course.name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: effectiveColor,
                ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Icon(
                  event.allDay
                      ? Icons.wb_sunny_rounded
                      : Icons.access_time_rounded,
                  size: 16,
                  color: secondary,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    [
                      formatEventTimeRange(
                        event,
                        l10n,
                        use24HourFormat: use24Hour,
                      ),
                      ?daySpan,
                    ].join(' · '),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            if (event.location.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    event.domain == EventDomain.work
                        ? Icons.business_rounded
                        : Icons.place_outlined,
                    size: 16,
                    color: secondary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: BidiText(event.location)),
                ],
              ),
            ],
            if (event.domain == EventDomain.academic) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    event.type.icon,
                    size: 16,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 8),
                  Text(_getEventTypeName(event.type, l10n)),
                ],
              ),
            ],
            if (event.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              BidiText(
                event.notes,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                ),
              ),
            ],
            if (course != null && event.domain == EventDomain.academic) ...[
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Text(
                l10n.translate('lecture_assignments'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              for (final a in lectureAssignments)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/assignments/edit', extra: a);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          a.isCompleted
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 16,
                          color: secondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: BidiText(
                            a.title,
                            style: TextStyle(
                              fontSize: 13,
                              decoration: a.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat.MMMd().format(a.dueDate),
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              TextButton.icon(
                icon: const Icon(Icons.assignment_add, size: 16),
                label: Text(l10n.translate('add_assignment')),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push(
                    '/assignments/add',
                    extra: AssignmentPrefill(
                      courseId: course.id,
                      lectureEventId: event.id,
                      lectureDate: lectureDay,
                    ),
                  );
                },
              ),
            ],
          ],
        ),
        // Two compact actions that fit one row on a phone: delete as an
        // icon on the start side, edit on the end side. Close is the X.
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                color: Colors.red,
                tooltip: l10n.translate('delete'),
                visualDensity: VisualDensity.compact,
                onPressed: () async {
                  Navigator.pop(ctx);
                  final confirmed = await _showDeleteConfirmation(
                    context,
                    l10n,
                    event.title,
                  );
                  if (confirmed == true && context.mounted) {
                    final provider = context.read<CourseProvider>()
                      ..deleteEvent(event.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.translate('event_deleted')),
                        action: SnackBarAction(
                          label: l10n.translate('undo'),
                          onPressed: () => provider.addEvent(event),
                        ),
                      ),
                    );
                  }
                },
              ),
              // A one-off event still ahead (an exam, a deadline): share a
              // countdown image.
              if (!event.recurring &&
                  daysUntil(event.startTime, DateTime.now()) >= 0)
                IconButton(
                  icon: const Icon(Icons.ios_share_rounded),
                  tooltip: l10n.translate('countdown_share'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    Navigator.pop(ctx);
                    CountdownShareCard.show(
                      context,
                      title: event.title.isNotEmpty
                          ? event.title
                          : (course?.name ?? ''),
                      dateLabel: DateFormat.yMMMMEEEEd(
                        l10n.locale.languageCode,
                      ).format(event.startTime),
                      date: event.startTime,
                      color: effectiveColor,
                      labels: CountdownLabels(
                        daysUntil: l10n.translate('countdown_days_until'),
                        dayUntil: l10n.translate('countdown_day_until'),
                        today: l10n.translate('countdown_today'),
                        madeWith: l10n.translate('countdown_made_with'),
                        share: l10n.translate('countdown_share'),
                        link: 'rocisapps.com/schedule',
                      ),
                    );
                  },
                ),
            ],
          ),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.edit_rounded, size: 16),
            label: Text(l10n.translate('edit')),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.push('/schedule/edit-event', extra: event);
            },
          ),
        ],
      ),
    );
  }
}
