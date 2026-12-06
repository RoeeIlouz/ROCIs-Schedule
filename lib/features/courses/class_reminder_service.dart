import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';
import 'package:rocis_schedule/shared/services/notification_service.dart';

/// One planned "class starts soon" notice.
class ClassReminder {
  final int id;
  final DateTime when;
  final String title;
  final String body;

  const ClassReminder({
    required this.id,
    required this.when,
    required this.title,
    required this.body,
  });
}

/// Schedules phone notifications before each class and exam.
///
/// A rolling window of [windowDays] is scheduled and rebuilt whenever the
/// timetable, the setting, the lead time or the language change (and on every
/// app start). When Google Calendar sync is on, Google Calendar already
/// reminds about every synced class, so the local notices stand down to
/// avoid two alerts for the same class.
class ClassReminderService {
  static const int windowDays = 7;

  /// Upper bound on scheduled notices, to stay well under Android's alarm
  /// limits. Ids used: [idBase] .. [idBase] + [maxReminders] - 1.
  static const int maxReminders = 60;
  static const int idBase = 7500000;

  String? _lastSignature;

  /// The notices for classes starting after [now] within the window, earliest
  /// first. [occursOn] decides whether an event takes place on a given day
  /// (semester bounds included).
  static List<ClassReminder> plan({
    required List<ScheduleEvent> events,
    required Map<String, Course> courses,
    required bool Function(ScheduleEvent event, DateTime day) occursOn,
    required DateTime now,
    required int leadMinutes,
    required String Function(String key) translate,
  }) {
    final starts = <(DateTime, ScheduleEvent)>[];
    final today = DateTime(now.year, now.month, now.day);
    for (var i = 0; i < windowDays; i++) {
      final day = DateTime(today.year, today.month, today.day + i);
      for (final e in events) {
        if (e.allDay) continue;
        if (e.type != EventType.classType &&
            e.type != EventType.lab &&
            e.type != EventType.exam) {
          continue;
        }
        if (!occursOn(e, day)) continue;
        final start = DateTime(
          day.year,
          day.month,
          day.day,
          e.startTime.hour,
          e.startTime.minute,
        );
        final when = start.subtract(Duration(minutes: leadMinutes));
        if (!when.isAfter(now)) continue;
        starts.add((when, e));
      }
    }
    starts.sort((a, b) => a.$1.compareTo(b.$1));

    final plans = <ClassReminder>[];
    for (final (at, e) in starts.take(maxReminders)) {
      final key = e.type == EventType.exam
          ? 'exam_reminder_title'
          : 'class_reminder_title';
      final courseName = courses[e.courseId]?.name ?? '';
      final title = e.title.isNotEmpty ? e.title : courseName;
      final parts = <String>[
        if (courseName.isNotEmpty && courseName != title) courseName,
        if (e.location.isNotEmpty)
          translate('class_reminder_room').replaceAll('{room}', e.location),
      ];
      plans.add(
        ClassReminder(
          id: idBase + plans.length,
          when: at,
          title: translate(key)
              .replaceAll('{title}', title)
              .replaceAll('{minutes}', '$leadMinutes'),
          body: parts.join(' · '),
        ),
      );
    }
    return plans;
  }

  /// Rebuilds the schedule. With [enabled] false, or Google Calendar sync on,
  /// every class notice is cleared.
  Future<void> sync({
    required List<ScheduleEvent> events,
    required List<Course> courses,
    required bool Function(ScheduleEvent, DateTime, Map<String, Course>)
    occursOn,
    required bool enabled,
    required bool googleCalendarOn,
    required int leadMinutes,
    Locale? locale,
  }) async {
    if (kIsWeb) return;
    final active = enabled && !googleCalendarOn;
    final courseMap = {for (final c in courses) c.id: c};
    final now = DateTime.now();
    final l10n = AppLocalizations(_supported(locale));
    final plans = active
        ? plan(
            events: events,
            courses: courseMap,
            occursOn: (e, d) => occursOn(e, d, courseMap),
            now: now,
            leadMinutes: leadMinutes,
            translate: l10n.translate,
          )
        : const <ClassReminder>[];

    // Skip the notification churn when nothing changed.
    final signature = plans
        .map((p) => '${p.id}${p.when}${p.title}${p.body}')
        .join('|');
    if (signature == _lastSignature) return;
    _lastSignature = signature;

    final notifications = NotificationService();
    for (var i = 0; i < maxReminders; i++) {
      await notifications.cancelReminder(idBase + i);
    }
    for (final p in plans) {
      await notifications.scheduleClassReminder(
        id: p.id,
        title: p.title,
        body: p.body,
        when: p.when,
      );
    }
  }

  /// Forget the last schedule so the next [sync] writes it again, e.g. after
  /// something cleared every notification.
  void invalidate() => _lastSignature = null;

  static Locale _supported(Locale? chosen) {
    final locale = chosen ?? PlatformDispatcher.instance.locale;
    for (final s in AppLocalizations.supportedLocales) {
      if (s.languageCode == locale.languageCode) return s;
    }
    return const Locale('en', '');
  }
}
