import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_schedule/features/assignments/assignment_sort.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

Assignment _a(
  String id, {
  String title = 'x',
  String courseId = 'c1',
  required DateTime due,
  AssignmentPriority priority = AssignmentPriority.medium,
}) => Assignment(
  id: id,
  courseId: courseId,
  title: title,
  dueDate: due,
  priority: priority,
  autoPriority: false,
);

List<String> _ids(List<Assignment> list) => list.map((a) => a.id).toList();

void main() {
  final now = DateTime(2026, 12, 11);
  const names = {'c1': 'Physics', 'c2': 'algebra', 'c3': 'Calculus'};
  String courseName(String id) => names[id] ?? '';

  final items = [
    _a('a', title: 'beta', courseId: 'c1', due: DateTime(2026, 12, 20)),
    _a(
      'b',
      title: 'Alpha',
      courseId: 'c2',
      due: DateTime(2026, 12, 14),
      priority: AssignmentPriority.high,
    ),
    _a(
      'c',
      title: 'gamma',
      courseId: 'c3',
      due: DateTime(2026, 12, 12),
      priority: AssignmentPriority.low,
    ),
  ];

  List<String> sorted(AssignmentSortField field, {bool reversed = false}) =>
      _ids(
        sortAssignments(
          items,
          AssignmentSort(field, reversed: reversed),
          courseName: courseName,
          now: now,
        ),
      );

  group('sortAssignments', () {
    test('due date: soonest first, reversed latest first', () {
      expect(sorted(AssignmentSortField.dueDate), ['c', 'b', 'a']);
      expect(sorted(AssignmentSortField.dueDate, reversed: true), [
        'a',
        'b',
        'c',
      ]);
    });

    test('priority: highest first, reversed lowest first', () {
      expect(sorted(AssignmentSortField.priority), ['b', 'a', 'c']);
      expect(sorted(AssignmentSortField.priority, reversed: true), [
        'c',
        'a',
        'b',
      ]);
    });

    test('course and title: A-Z ignoring case', () {
      expect(sorted(AssignmentSortField.course), ['b', 'c', 'a']);
      expect(sorted(AssignmentSortField.title), ['b', 'a', 'c']);
      expect(sorted(AssignmentSortField.title, reversed: true), [
        'c',
        'a',
        'b',
      ]);
    });

    test('ties fall back to the soonest due date in either direction', () {
      final tied = [
        _a('late', due: DateTime(2026, 12, 30)),
        _a('soon', due: DateTime(2026, 12, 13)),
      ];
      for (final reversed in [false, true]) {
        final result = sortAssignments(
          tied,
          AssignmentSort(AssignmentSortField.course, reversed: reversed),
          courseName: courseName,
          now: now,
        );
        expect(_ids(result), ['soon', 'late']);
      }
    });

    test('assignments without a known course go last either way', () {
      final list = [
        _a('orphan', courseId: 'gone', due: DateTime(2026, 12, 12)),
        _a('known', courseId: 'c1', due: DateTime(2026, 12, 20)),
      ];
      for (final reversed in [false, true]) {
        final result = sortAssignments(
          list,
          AssignmentSort(AssignmentSortField.course, reversed: reversed),
          courseName: courseName,
          now: now,
        );
        expect(_ids(result), ['known', 'orphan']);
      }
    });

    test('does not modify the input list', () {
      final input = items.toList();
      sortAssignments(
        input,
        const AssignmentSort(AssignmentSortField.title),
        courseName: courseName,
        now: now,
      );
      expect(_ids(input), ['a', 'b', 'c']);
    });
  });

  group('AssignmentSort persistence', () {
    test('defaults to due date, not reversed', () async {
      SharedPreferences.setMockInitialValues({});
      final sort = await AssignmentSort.load();
      expect(sort.field, AssignmentSortField.dueDate);
      expect(sort.reversed, isFalse);
    });

    test('saves and loads the choice', () async {
      SharedPreferences.setMockInitialValues({});
      await const AssignmentSort(
        AssignmentSortField.course,
        reversed: true,
      ).save();
      final sort = await AssignmentSort.load();
      expect(sort.field, AssignmentSortField.course);
      expect(sort.reversed, isTrue);
    });

    test('an unknown stored field falls back to the default', () async {
      SharedPreferences.setMockInitialValues({
        AssignmentSort.fieldKey: 'nonsense',
      });
      final sort = await AssignmentSort.load();
      expect(sort.field, AssignmentSortField.dueDate);
    });
  });
}
