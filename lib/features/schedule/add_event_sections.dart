part of 'add_event_screen.dart';

extension _AddEventSections on _AddEventScreenState {
  Widget _wideField({
    required String label,
    required IconData icon,
    required String value,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
      ),
      child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
    ),
  );

  Widget _phoneTile({
    required String label,
    required IconData icon,
    required String value,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: theme.colorScheme.surface,
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(label),
      subtitle: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _buildDateTimeCard(
    AppLocalizations l10n,
    ThemeData theme,
    bool isWide,
  ) {
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                l10n.translate('recurring_event'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              value: _recurring,
              onChanged: (v) => _rebuild(() => _recurring = v),
            ),
            const SizedBox(height: 12),

            // If one-time event vs recurring
            if (!_recurring) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.translate('all_day'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                value: _allDay,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  _rebuild(() => _allDay = v);
                },
              ),
              const SizedBox(height: 8),
              if (isWide) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: _wideField(
                        label: l10n.translate('start_date'),
                        icon: Icons.calendar_today_rounded,
                        value: DateFormat.yMMMEd().format(_eventDate),
                        onTap: _pickDate,
                      ),
                    ),
                    if (!_allDay) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _wideField(
                          label: l10n.translate('start_time'),
                          icon: Icons.schedule_rounded,
                          value: _formatTimeOfDay(context, _startTimeOfDay),
                          onTap: () => _pickTime(true),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: _wideField(
                        label: l10n.translate('end_date'),
                        icon: Icons.event_rounded,
                        value: DateFormat.yMMMEd().format(_endDate),
                        onTap: () => _pickDate(isEnd: true),
                      ),
                    ),
                    if (!_allDay) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _wideField(
                          label: l10n.translate('end_time'),
                          icon: Icons.timer_off_outlined,
                          value: _formatTimeOfDay(context, _endTimeOfDay),
                          onTap: () => _pickTime(false),
                        ),
                      ),
                    ],
                  ],
                ),
              ] else ...[
                _phoneTile(
                  label: l10n.translate('start_date'),
                  icon: Icons.calendar_today_rounded,
                  value: DateFormat.yMMMMEEEEd().format(_eventDate),
                  onTap: _pickDate,
                  trailing: const Icon(Icons.edit_calendar_rounded),
                ),
                const SizedBox(height: 10),
                _phoneTile(
                  label: l10n.translate('end_date'),
                  icon: Icons.event_rounded,
                  value: DateFormat.yMMMMEEEEd().format(_endDate),
                  onTap: () => _pickDate(isEnd: true),
                  trailing: const Icon(Icons.edit_calendar_rounded),
                ),
                if (!_allDay) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _phoneTile(
                          label: l10n.translate('start_time'),
                          icon: Icons.schedule_rounded,
                          value: _formatTimeOfDay(context, _startTimeOfDay),
                          onTap: () => _pickTime(true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _phoneTile(
                          label: l10n.translate('end_time'),
                          icon: Icons.timer_off_outlined,
                          value: _formatTimeOfDay(context, _endTimeOfDay),
                          onTap: () => _pickTime(false),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ] else ...[
              // Recurring: Start & End time
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(true),
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: l10n.translate('start_time'),
                          prefixIcon: const Icon(
                            Icons.schedule_rounded,
                            size: 20,
                          ),
                        ),
                        child: Text(
                          _formatTimeOfDay(context, _startTimeOfDay),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(false),
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: l10n.translate('end_time'),
                          prefixIcon: const Icon(
                            Icons.timer_off_outlined,
                            size: 20,
                          ),
                        ),
                        child: Text(
                          _formatTimeOfDay(context, _endTimeOfDay),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l10n.translate('days_of_week'),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(7, (index) {
                  final isSelected = _selectedDays.contains(index);
                  return FilterChip(
                    label: Text(_getWeekdayName(index)),
                    selected: isSelected,
                    selectedColor: theme.colorScheme.primary.withValues(
                      alpha: 0.2,
                    ),
                    checkmarkColor: theme.colorScheme.primary,
                    onSelected: (selected) {
                      HapticFeedback.selectionClick();
                      _rebuild(() {
                        if (selected) {
                          _selectedDays.add(index);
                        } else {
                          _selectedDays.remove(index);
                        }
                      });
                    },
                  );
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConflictBanner({
    required List<ScheduleEvent> conflicts,
    required bool hasWorkAcademic,
    required Map<String, Course> coursesMap,
    required AppLocalizations l10n,
    required ThemeData theme,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: (hasWorkAcademic ? Colors.red : Colors.orange).withValues(
          alpha: 0.12,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (hasWorkAcademic ? Colors.red : Colors.orange).withValues(
            alpha: 0.4,
          ),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: hasWorkAcademic ? Colors.red : Colors.orange.shade800,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.translate('collision_warning'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: hasWorkAcademic
                        ? Colors.red
                        : Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.translate('collision_warning_desc'),
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 8),
          ...conflicts.take(3).map((c) {
            return Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 6,
                    color: hasWorkAcademic ? Colors.red : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      EventCollisionService.formatConflictSummary(
                        c,
                        course: coursesMap[c.courseId],
                      ),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
