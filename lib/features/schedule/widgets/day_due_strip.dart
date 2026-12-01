import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';
import 'package:rocis_schedule/shared/models/synced_task_model.dart';
import 'package:rocis_schedule/shared/services/cross_app_bridge_service.dart';
import 'package:rocis_schedule/shared/utils/bidi.dart';
import 'package:rocis_schedule/shared/widgets/glass_container.dart';

/// What is due on the selected day, above its classes: unfinished
/// assignments and, for a user signed in to ROCIs Tasks too, that app's
/// unfinished tasks. Nothing is drawn on a day with nothing due.
class DayDueStrip extends StatelessWidget {
  const DayDueStrip({
    super.key,
    required this.day,
    required this.assignments,
    required this.tasks,
    required this.courses,
  });

  final DateTime day;
  final List<Assignment> assignments;
  final List<SyncedTask> tasks;
  final Map<String, Course> courses;

  /// Rows shown before "+N more".
  static const maxRows = 3;

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Unfinished assignments due on [day], soonest first.
  static List<Assignment> assignmentsDueOn(List<Assignment> all, DateTime day) =>
      all.where((a) => !a.isCompleted && _sameDay(a.dueDate, day)).toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

  /// Unfinished ROCIs Tasks tasks due on [day], soonest first.
  static List<SyncedTask> tasksDueOn(List<SyncedTask> all, DateTime day) =>
      all
          .where(
            (t) =>
                !t.isCompleted && t.dueDate != null && _sameDay(t.dueDate!, day),
          )
          .toList()
        ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

  @override
  Widget build(BuildContext context) {
    final dueAssignments = assignmentsDueOn(assignments, day);
    final dueTasks = tasksDueOn(tasks, day);
    final total = dueAssignments.length + dueTasks.length;
    if (total == 0) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isToday = _sameDay(day, DateTime.now());

    final rows = <Widget>[
      for (final a in dueAssignments)
        _row(
          context,
          icon: Icons.assignment_outlined,
          color: courses[a.courseId]?.color ?? theme.colorScheme.primary,
          title: a.title,
          subtitle: courses[a.courseId]?.name,
          onTap: () => context.go('/assignments'),
        ),
      for (final t in dueTasks)
        _row(
          context,
          icon: Icons.check_circle_outline_rounded,
          color: theme.colorScheme.tertiary,
          title: t.title,
          subtitle: l10n.translate('from_rocis_tasks'),
          onTap: CrossAppBridgeService.openRocisTasks,
        ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: GlassContainer(
        tintColor: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.flag_outlined,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  l10n.translate(isToday ? 'due_today' : 'due_this_day'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const Spacer(),
                Text(
                  '$total',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ...rows.take(maxRows),
            if (rows.length > maxRows)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 26, bottom: 4),
                child: Text(
                  l10n
                      .translate('due_more')
                      .replaceAll('{count}', '${rows.length - maxRows}'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTap,
    String? subtitle,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: BidiText(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (subtitle != null && subtitle.isNotEmpty) ...[
              const SizedBox(width: 8),
              Flexible(
                child: BidiText(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
