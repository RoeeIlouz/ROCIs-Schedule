import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_schedule/features/courses/class_reminder_service.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';

String _t(String key) =>
    const {
      'class_reminder_title': '{title} in {minutes}',
      'exam_reminder_title': 'Exam {title} in {minutes}',
      'class_reminder_room': 'Room {room}',
    }[key] ??
    key;

bool _weekly(ScheduleEvent e, DateTime day) => e.recurring
    ? e.daysOfWeek.contains(day.weekday % 7)
    : DateUtils.isSameDay(e.startTime, day);

ScheduleEvent _event(
  String id, {
  EventType type = EventType.classType,
  required DateTime start,
  List<int> days = const [],
  bool allDay = false,
  String location = '',
}) => ScheduleEvent(
  id: id,
  title: 'Event $id',
  courseId: 'c1',
  type: type,
  startTime: start,
  endTime: start.add(const Duration(hours: 1)),
  daysOfWeek: days,
  recurring: days.isNotEmpty,
  allDay: allDay,
  location: location,
);

void main() {
  final course = Course(
    id: 'c1',
    name: 'Physics',
    code: 'P1',
    instructor: '',
    color: Colors.blue,
    credits: 3,
  );
  // Monday 2026-12-07 08:00.
  final now = DateTime(2026, 12, 7, 8);

  List<ClassReminder> plan(List<ScheduleEvent> events, {int lead = 15}) =>
      ClassReminderService.plan(
        events: events,
        courses: {'c1': course},
        occursOn: _weekly,
        now: now,
        leadMinutes: lead,
        translate: _t,
      );

  test('weekly class reminds before each occurrence in the window', () {
    // Monday (weekday 1) at 10:00, weekly.
    final e = _event('a', start: DateTime(2026, 9, 7, 10), days: [1]);
    final plans = plan([e]);
    expect(plans.map((p) => p.when), [DateTime(2026, 12, 7, 9, 45)]);
    expect(plans.single.title, 'Event a in 15');
    expect(plans.single.body, 'Physics');
  });

  test('skips classes already started and all-day events', () {
    final early = _event('a', start: DateTime(2026, 9, 7, 8, 5), days: [1]);
    final allDay = _event('b', start: DateTime(2026, 12, 8), allDay: true);
    final plans = plan([early, allDay]);
    // The Monday 08:05 class is 10 min away (< 15 lead) today; next week is
    // outside the 7-day window.
    expect(plans, isEmpty);
  });

  test('exams and rooms use their own text; ids are sequential', () {
    final exam = _event(
      'x',
      type: EventType.exam,
      start: DateTime(2026, 12, 9, 9),
      location: '101',
    );
    final cls = _event('c', start: DateTime(2026, 9, 8, 12), days: [2]);
    final plans = plan([exam, cls], lead: 30);
    expect(plans.map((p) => p.title), ['Event c in 30', 'Exam Event x in 30']);
    expect(plans.last.body, 'Physics · Room 101');
    expect(plans.map((p) => p.id), [
      ClassReminderService.idBase,
      ClassReminderService.idBase + 1,
    ]);
  });

  test('study and other events do not remind', () {
    final study = _event(
      's',
      type: EventType.study,
      start: DateTime(2026, 12, 8, 12),
    );
    expect(plan([study]), isEmpty);
  });

  test('caps the number of notices', () {
    final many = [
      for (var h = 0; h < 24; h++)
        for (var d = 0; d < 7; d++)
          _event('$h-$d', start: DateTime(2026, 9, 6, h), days: [d]),
    ];
    expect(plan(many).length, ClassReminderService.maxReminders);
  });
}
