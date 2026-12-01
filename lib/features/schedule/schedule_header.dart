part of 'schedule_screen.dart';

extension _ScheduleHeader on _ScheduleScreenState {
  Widget _buildDesktopHeader(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme, {
    required bool showFilters,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    final weekDays = _getWeekDays(_selectedDate);
    final weekRangeText =
        '${DateFormat.MMMd().format(weekDays.first)} – ${DateFormat.yMMMd().format(weekDays.last)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F1015) : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.25),
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, headerConstraints) {
          final toolbar = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: headerConstraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        tooltip: l10n.translate('previous_week'),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _rebuild(
                            () => _selectedDate = _selectedDate.subtract(
                              const Duration(days: 7),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        tooltip: l10n.translate('next_week'),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _rebuild(
                            () => _selectedDate = _selectedDate.add(
                              const Duration(days: 7),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      Text(
                        weekRangeText,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.today_rounded, size: 16),
                        label: Text(l10n.translate('today')),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _rebuild(() => _selectedDate = DateTime.now());
                        },
                      ),
                      const SizedBox(width: 16),
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                        ),
                        segments: [
                          ButtonSegment<bool>(
                            value: true,
                            icon: const Icon(
                              Icons.calendar_view_week_rounded,
                              size: 16,
                            ),
                            label: Text(l10n.translate('week')),
                          ),
                          ButtonSegment<bool>(
                            value: false,
                            icon: const Icon(
                              Icons.view_agenda_outlined,
                              size: 16,
                            ),
                            label: Text(
                              l10n.translate('academic_overview'),
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                        ],
                        selected: {_isTimetableGridView},
                        onSelectionChanged: (newSelection) {
                          HapticFeedback.selectionClick();
                          _rebuild(
                            () => _isTimetableGridView = newSelection.first,
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(l10n.translate('add_event')),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => context.push('/schedule/add-event'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
          if (!showFilters) return toolbar;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              toolbar,
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _buildDesktopFilterChips(l10n),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDesktopFilterChips(AppLocalizations l10n) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilterChip(
          visualDensity: VisualDensity.compact,
          label: Text(l10n.translate('filter_all')),
          selected: _selectedDomainFilter == null && _selectedFilter == null,
          onSelected: (_) {
            HapticFeedback.selectionClick();
            _rebuild(() {
              _selectedDomainFilter = null;
              _selectedFilter = null;
            });
          },
        ),
        const SizedBox(width: 6),
        FilterChip(
          visualDensity: VisualDensity.compact,
          avatar: const Icon(Icons.school_outlined, size: 14),
          label: Text(l10n.translate('filter_academic')),
          selected: _selectedDomainFilter == EventDomain.academic,
          onSelected: (selected) {
            HapticFeedback.selectionClick();
            _rebuild(() {
              _selectedDomainFilter = selected ? EventDomain.academic : null;
            });
          },
        ),
        const SizedBox(width: 6),
        FilterChip(
          visualDensity: VisualDensity.compact,
          avatar: const Icon(Icons.work_outline_rounded, size: 14),
          label: Text(l10n.translate('filter_work')),
          selected: _selectedDomainFilter == EventDomain.work,
          onSelected: (selected) {
            HapticFeedback.selectionClick();
            _rebuild(() {
              _selectedDomainFilter = selected ? EventDomain.work : null;
            });
          },
        ),
        const SizedBox(width: 6),
        FilterChip(
          visualDensity: VisualDensity.compact,
          avatar: const Icon(Icons.person_outline_rounded, size: 14),
          label: Text(l10n.translate('filter_personal')),
          selected: _selectedDomainFilter == EventDomain.personal,
          onSelected: (selected) {
            HapticFeedback.selectionClick();
            _rebuild(() {
              _selectedDomainFilter = selected ? EventDomain.personal : null;
            });
          },
        ),
        const SizedBox(width: 6),
        FilterChip(
          visualDensity: VisualDensity.compact,
          label: Text(l10n.translate('filter_classes')),
          selected: _selectedFilter == EventType.classType,
          onSelected: (selected) {
            HapticFeedback.selectionClick();
            _rebuild(
              () => _selectedFilter = selected ? EventType.classType : null,
            );
          },
        ),
        const SizedBox(width: 6),
        FilterChip(
          visualDensity: VisualDensity.compact,
          label: Text(l10n.translate('filter_exams')),
          selected: _selectedFilter == EventType.exam,
          onSelected: (selected) {
            HapticFeedback.selectionClick();
            _rebuild(() => _selectedFilter = selected ? EventType.exam : null);
          },
        ),
      ],
    );
  }
}
