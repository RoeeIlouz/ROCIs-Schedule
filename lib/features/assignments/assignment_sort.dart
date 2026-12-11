import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the assignment list is ordered by.
enum AssignmentSortField { dueDate, priority, course, title }

/// The user's sort choice for the assignment list, remembered on the device.
///
/// Each field has a natural order (soonest due, highest priority, course and
/// title A-Z); [reversed] flips it.
class AssignmentSort {
  final AssignmentSortField field;
  final bool reversed;

  const AssignmentSort(this.field, {this.reversed = false});

  static const AssignmentSort initial = AssignmentSort(
    AssignmentSortField.dueDate,
  );

  static const fieldKey = 'assignment_sort_field';
  static const reversedKey = 'assignment_sort_reversed';

  AssignmentSort copyWith({AssignmentSortField? field, bool? reversed}) =>
      AssignmentSort(field ?? this.field, reversed: reversed ?? this.reversed);

  static Future<AssignmentSort> load() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(fieldKey);
    final field = AssignmentSortField.values
        .where((f) => f.name == name)
        .firstOrNull;
    return AssignmentSort(
      field ?? initial.field,
      reversed: prefs.getBool(reversedKey) ?? false,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(fieldKey, field.name);
    await prefs.setBool(reversedKey, reversed);
  }
}

/// A sorted copy of [assignments].
///
/// Ties fall back to the soonest due date, then title, whatever the direction,
/// and assignments whose course is unknown ([courseName] returns '') stay last
/// when sorting by course.
List<Assignment> sortAssignments(
  List<Assignment> assignments,
  AssignmentSort sort, {
  required String Function(String courseId) courseName,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  final names = <String, String>{};
  String nameOf(Assignment a) =>
      names[a.courseId] ??= courseName(a.courseId).toLowerCase();

  int primary(Assignment a, Assignment b) {
    switch (sort.field) {
      case AssignmentSortField.dueDate:
        return a.dueDate.compareTo(b.dueDate);
      case AssignmentSortField.priority:
        return b
            .effectivePriority(at)
            .index
            .compareTo(a.effectivePriority(at).index);
      case AssignmentSortField.course:
        return nameOf(a).compareTo(nameOf(b));
      case AssignmentSortField.title:
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    }
  }

  int compare(Assignment a, Assignment b) {
    if (sort.field == AssignmentSortField.course) {
      final aUnknown = nameOf(a).isEmpty;
      if (aUnknown != nameOf(b).isEmpty) return aUnknown ? 1 : -1;
    }
    final byField = primary(a, b);
    if (byField != 0) return sort.reversed ? -byField : byField;
    final byDue = a.dueDate.compareTo(b.dueDate);
    if (byDue != 0) return byDue;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  }

  return assignments.toList()..sort(compare);
}
