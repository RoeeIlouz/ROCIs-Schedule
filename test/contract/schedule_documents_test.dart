// Contract between ROCIs Schedule and ROCIs Tasks.
//
// ROCIs Tasks reads the Firestore documents this app writes (courses, events,
// semesters, assignments) with its own parser. schedule_documents.json is what
// they look like; ROCIs Tasks keeps a copy and tests that it parses it.
//
// A failure here means the stored format changed. Update the fixture with
//   flutter test test/contract --dart-define=UPDATE_CONTRACT=true
// then copy it to ROCIs-tasks/test/contract/ and make that side pass too.
//
// The reverse direction (ROCIs Tasks tasks read by this app) is covered by
// tasks_documents.json, which ROCIs Tasks generates.

import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';
import 'package:rocis_schedule/shared/models/synced_task_model.dart';

const _update = bool.fromEnvironment('UPDATE_CONTRACT');
final _scheduleFile = File('test/contract/schedule_documents.json');
final _tasksFile = File('test/contract/tasks_documents.json');

/// Documents as stored in Firestore (JSON round trip, as the REST API sees
/// them).
Map<String, dynamic> _documents() {
  final semester = Semester(
    id: 'sem-a',
    name: 'Semester A',
    startDate: DateTime(2026, 10, 18),
    endDate: DateTime(2027, 1, 22),
  );
  final course = Course(
    id: 'c1',
    name: 'פיזיקה 1',
    code: '10234',
    instructor: 'Dr. Levi',
    color: const Color(0xFF3F51B5),
    credits: 4.5,
    semester: 'sem-a',
    icon: 'science',
  );
  final lecture = ScheduleEvent(
    id: 'e1',
    title: 'Physics lecture',
    courseId: 'c1',
    type: EventType.classType,
    startTime: DateTime(2026, 10, 19, 10),
    endTime: DateTime(2026, 10, 19, 12),
    location: 'Building 2, room 204',
    daysOfWeek: const [1, 3],
    recurring: true,
    notes: 'Bring the formula sheet',
  );
  final exam = ScheduleEvent(
    id: 'e2',
    title: 'Physics midterm',
    courseId: 'c1',
    type: EventType.exam,
    startTime: DateTime(2026, 12, 7, 9),
    endTime: DateTime(2026, 12, 7, 12),
    color: const Color(0xFFE53935),
  );
  final assignment = Assignment(
    id: 'a1',
    courseId: 'c1',
    title: 'Problem set 4',
    description: 'Questions 1-5',
    dueDate: DateTime(2026, 12, 3, 23, 59),
    priority: AssignmentPriority.high,
    autoPriority: false,
    lectureEventId: 'e1',
    lectureDate: DateTime(2026, 11, 30),
    attachments: const [
      AssignmentAttachment(
        id: 'f1',
        name: 'board.jpg',
        mime: 'image/jpeg',
        size: 654321,
      ),
    ],
    externalId: 'moodle-123',
  );
  final done = Assignment(
    id: 'a2',
    courseId: 'c1',
    title: 'Lab report',
    dueDate: DateTime(2026, 11, 20),
    isCompleted: true,
    priority: AssignmentPriority.low,
  );

  return jsonDecode(
        jsonEncode({
          'semesters': {semester.id: semester.toMap()},
          'courses': {course.id: course.toMap()},
          'events': {lecture.id: lecture.toMap(), exam.id: exam.toMap()},
          'assignments': {
            assignment.id: assignment.toMap(),
            done.id: done.toMap(),
          },
        }),
      )
      as Map<String, dynamic>;
}

/// Undoes the {"__timestamp": iso} wrapping ROCIs Tasks uses for Timestamp
/// fields in tasks_documents.json.
Object? _withTimestamps(Object? value) {
  if (value is Map) {
    if (value.length == 1 && value['__timestamp'] is String) {
      return Timestamp.fromDate(DateTime.parse(value['__timestamp'] as String));
    }
    return {
      for (final e in value.entries) e.key as String: _withTimestamps(e.value),
    };
  }
  if (value is List) return value.map(_withTimestamps).toList();
  return value;
}

void main() {
  test('stored Schedule documents match the contract ROCIs Tasks reads', () {
    final documents = _documents();
    if (_update) {
      _scheduleFile.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(documents)}\n',
      );
    }
    final contract = jsonDecode(_scheduleFile.readAsStringSync());
    expect(
      documents,
      contract,
      reason:
          'The stored format changed: update the contract (see the top of '
          'this file) and check ROCIs Tasks still reads it.',
    );
  });

  test('ROCIs Tasks tasks are read as that app stores them', () {
    final contract =
        _withTimestamps(jsonDecode(_tasksFile.readAsStringSync()))
            as Map<String, dynamic>;
    final tasks = (contract['tasks'] as Map<String, dynamic>).map(
      (id, doc) => MapEntry(
        id,
        SyncedTask.fromFirestore(Map<String, dynamic>.from(doc as Map)),
      ),
    );

    final open = tasks['t1']!;
    expect(open.title, 'Read chapter 3');
    expect(open.description, 'Pages 40-62');
    expect(open.dueDate, DateTime(2026, 12, 3, 18));
    expect(open.isCompleted, isFalse);
    expect(open.priority, SyncedTaskPriority.high);

    final done = tasks['t2']!;
    expect(done.isCompleted, isTrue);
    expect(done.dueDate, isNull);
    expect(done.priority, SyncedTaskPriority.low);
  });
}
