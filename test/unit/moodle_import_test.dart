import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_schedule/features/assignments/moodle/moodle_import.dart';
import 'package:rocis_schedule/features/calendar_sync/models/feed_entry.dart';
import 'package:rocis_schedule/features/calendar_sync/services/feed_parser.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';

Course _c(String id, String name, String code) => Course(
  id: id,
  name: name,
  code: code,
  instructor: '',
  color: Colors.blue,
  credits: 3,
);

FeedEntry _e(
  String uid,
  String summary,
  DateTime at, {
  String categories = '',
}) => FeedEntry(
  uid: uid,
  summary: summary,
  start: at,
  end: at,
  categories: categories,
);

void main() {
  final now = DateTime(2026, 11, 4, 10);
  final courses = [
    _c('calc', 'Calculus 1', 'MATH101'),
    _c('ds', 'מבני נתונים', '10123'),
    _c('phys', 'Physics', ''),
  ];

  List<MoodleCandidate> run(
    List<FeedEntry> entries, {
    List<Assignment> assignments = const [],
    Set<String> dismissed = const {},
  }) => MoodleImport.candidates(
    entries: entries,
    courses: courses,
    assignments: assignments,
    dismissed: dismissed,
    now: now,
  );

  test('parses CATEGORIES from a Moodle export', () {
    const ics =
        'BEGIN:VCALENDAR\r\n'
        'BEGIN:VEVENT\r\n'
        'UID:42@moodle.example.ac.il\r\n'
        'SUMMARY:Exercise 3 is due\r\n'
        'DTSTART:20261110T215900Z\r\n'
        'DTEND:20261110T215900Z\r\n'
        'CATEGORIES:MATH101\r\n'
        'END:VEVENT\r\n'
        'END:VCALENDAR\r\n';
    final e = FeedParser.parse(ics).single;
    expect(e.uid, '42@moodle.example.ac.il');
    expect(e.categories, 'MATH101');
  });

  test('new upcoming events become candidates with a clean title', () {
    final r = run([
      _e(
        '1',
        'Exercise 3 is due',
        DateTime(2026, 11, 10, 23, 59),
        categories: 'MATH101',
      ),
    ]);
    expect(r.single.title, 'Exercise 3');
    expect(r.single.courseId, 'calc');
    expect(r.single.isDeadline, isTrue);
  });

  test('Hebrew titles and course by short name', () {
    final r = run([
      _e(
        '2',
        'תרגיל 4 להגשה',
        DateTime(2026, 11, 12, 23, 59),
        categories: 'מבני נתונים 2027א',
      ),
    ]);
    expect(r.single.title, 'תרגיל 4');
    expect(r.single.courseId, 'ds');
    expect(r.single.isDeadline, isTrue);
  });

  test('"opens" notices are offered but not ticked', () {
    final r = run([
      _e('3', 'Quiz 2 opens', DateTime(2026, 11, 8, 8), categories: 'MATH101'),
    ]);
    expect(r.single.isDeadline, isFalse);
  });

  test('past, imported and turned-down events are left out', () {
    final imported = Assignment(
      courseId: 'calc',
      title: 'x',
      dueDate: DateTime(2026, 11, 20),
      externalId: 'imp',
    );
    final r = run(
      [
        _e('past', 'Old is due', DateTime(2026, 11, 1)),
        _e('imp', 'Imported is due', DateTime(2026, 11, 20)),
        _e('no', 'Declined is due', DateTime(2026, 11, 20)),
        _e('yes', 'Fresh is due', DateTime(2026, 11, 20)),
      ],
      assignments: [imported],
      dismissed: {'no'},
    );
    expect(r.map((c) => c.uid), ['yes']);
  });

  test('unknown course stays unmatched', () {
    final r = run([
      _e('4', 'Essay is due', DateTime(2026, 11, 20), categories: 'HIST200'),
    ]);
    expect(r.single.courseId, isNull);
  });

  test('a moved Moodle deadline updates the imported assignment', () {
    final a = Assignment(
      courseId: 'calc',
      title: 'Exercise 3',
      dueDate: DateTime(2026, 11, 10, 23, 59),
      externalId: '1',
    );
    final done = a.copyWith(isCompleted: true);
    final changes = MoodleImport.dueChanges(
      entries: [_e('1', 'Exercise 3 is due', DateTime(2026, 11, 12, 23, 59))],
      assignments: [a],
    );
    expect(changes.single.newDue, DateTime(2026, 11, 12, 23, 59));
    expect(
      MoodleImport.dueChanges(
        entries: [_e('1', 'x', DateTime(2026, 11, 12))],
        assignments: [done],
      ),
      isEmpty,
    );
  });

  group('Afeka-style events', () {
    final afeka = [
      _c('phys', 'פיזיקה מכניקה', ''),
      _c('calc', 'חשבון דיפרנציאלי ואינטגרלי 1', ''),
      _c('prog', 'מבוא לתכנות', '271082600'),
    ];
    const physA = 'פיזיקה-מכניקה - מרוכז - 279090300-0-20271';
    const physB = 'פיזיקה-מכניקה - 279090304-1-20271';

    List<MoodleCandidate> runA(
      List<FeedEntry> entries, {
      Set<String> dismissed = const {},
      Map<String, String> learned = const {},
    }) => MoodleImport.candidates(
      entries: entries,
      courses: afeka,
      assignments: const [],
      dismissed: dismissed,
      now: now,
      learned: learned,
    );

    test('titles lose Moodle wording', () {
      expect(
        MoodleImport.cleanTitle('תאריך הגשה תרגיל בית 10- גרביטציה'),
        'תרגיל בית 10- גרביטציה',
      );
      expect(MoodleImport.cleanTitle("יש להגיש את 'מטלה 3'"), 'מטלה 3');
      expect(
        MoodleImport.cleanTitle("יש להגיש את 'הגשה 4 ליום ד', 25.11.2026'"),
        "הגשה 4 ליום ד', 25.11.2026",
      );
      expect(
        MoodleImport.cleanTitle('נפתח ב תרגיל 04 - מטריצות הפיכות'),
        'תרגיל 04 - מטריצות הפיכות',
      );
      expect(MoodleImport.cleanTitle('שאלה 1 submission is due'), 'שאלה 1');
    });

    test('"יש להגיש" is a deadline, "נפתח ב" is not', () {
      final r = runA([
        _e(
          'a',
          "יש להגיש את 'מטלה 3'",
          DateTime(2026, 11, 20),
          categories: physB,
        ),
        _e('b', 'נפתח ב תרגיל 9', DateTime(2026, 11, 21), categories: physB),
      ]);
      expect(r[0].isDeadline, isTrue);
      expect(r[1].isDeadline, isFalse);
    });

    test('the same activity in two sections is offered once', () {
      final at = DateTime(2026, 11, 21, 6, 40);
      final r = runA([
        _e('s1', 'תאריך הגשה תרגיל בית 10', at, categories: physA),
        _e('s2', 'תאריך הגשה תרגיל בית 10', at, categories: physB),
      ]);
      expect(r.length, 1);
      expect(r.single.courseHint, 'פיזיקה-מכניקה');
      expect(r.single.courseId, 'phys');
      // Turning down one copy hides both.
      expect(
        runA(
          [
            _e('s1', 'תאריך הגשה תרגיל בית 10', at, categories: physA),
            _e('s2', 'תאריך הגשה תרגיל בית 10', at, categories: physB),
          ],
          dismissed: {'s1'},
        ),
        isEmpty,
      );
    });

    test('course by number, and remembered choices win', () {
      final r = runA(
        [
          _e(
            'p',
            'שאלה 1 submission is due',
            DateTime(2026, 11, 24, 23, 59),
            categories: 'מבוא לתכנות - מרוכז - 271082600-0-20271',
          ),
          _e(
            'c',
            "יש להגיש את 'הגשה 4'",
            DateTime(2026, 11, 25, 23, 59),
            categories: 'חשבון דיפרנציאלי אינטגרלי1 - 279090109-1-20271',
          ),
        ],
        learned: {'חשבון דיפרנציאלי אינטגרלי1': 'calc'},
      );
      expect(r[0].courseId, 'prog');
      expect(r[1].courseId, 'calc');
    });

    test('Moodle calculus matches a course named חדו"א', () {
      final r = MoodleImport.candidates(
        entries: [
          _e(
            'c',
            "יש להגיש את 'הגשה 4'",
            DateTime(2026, 11, 25, 23, 59),
            categories: 'חשבון דיפרנציאלי אינטגרלי1 - 279090109-1-20271',
          ),
        ],
        courses: [_c('hedva', 'חדו"א 1', ''), _c('phys', 'פיזיקה', '')],
        assignments: const [],
        dismissed: const {},
        now: now,
      );
      expect(r.single.courseId, 'hedva');
    });
  });

  test('externalId round-trips and survives copyWith', () {
    final a = Assignment(
      courseId: 'calc',
      title: 't',
      dueDate: DateTime(2026, 11, 10),
      externalId: 'u1',
    );
    expect(Assignment.fromMap(a.toMap()).externalId, 'u1');
    expect(Assignment.fromMap(a.toDbMap()).externalId, 'u1');
    expect(a.copyWith(title: 'n').externalId, 'u1');
  });
}
