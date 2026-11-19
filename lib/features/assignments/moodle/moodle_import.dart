import 'package:rocis_schedule/features/assignments/quick_add_parser.dart';
import 'package:rocis_schedule/features/calendar_sync/models/feed_entry.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';

/// One Moodle calendar event the user hasn't decided on yet.
class MoodleCandidate {
  final String uid;
  final String title;
  final DateTime due;

  /// The course short name Moodle gave (CATEGORIES), for display.
  final String courseHint;

  /// The matched app course, if one was found.
  final String? courseId;

  /// Reads like a deadline ("is due", "closes", "להגשה") rather than, say,
  /// an "opens" notice. Deadlines start ticked.
  final bool isDeadline;

  const MoodleCandidate({
    required this.uid,
    required this.title,
    required this.due,
    required this.courseHint,
    required this.courseId,
    required this.isDeadline,
  });
}

/// An imported assignment whose Moodle due date has moved.
class MoodleDueChange {
  final Assignment assignment;
  final DateTime newDue;

  const MoodleDueChange(this.assignment, this.newDue);
}

class MoodleImport {
  static final _deadlineRe = RegExp(
    r'(\bdue\b|\bcloses?\b|deadline|submission|להגשה|הגשה|הגשת|נסגר|מועד אחרון|תאריך יעד)',
    caseSensitive: false,
  );
  static final _opensRe = RegExp(
    r'(\bopens?\b|נפתח|נפתחת|פתיחת)',
    caseSensitive: false,
  );

  /// Wording Moodle wraps around the activity name.
  static final _suffixRe = RegExp(
    r'\s*[-:]?\s*(is due|due|closes|should be completed|להגשה|תאריך הגשה|מועד הגשה|נסגר|נסגרת|נסגרים)\s*$',
    caseSensitive: false,
  );
  static final _prefixRe = RegExp(
    r'^\s*(due|deadline|הגשת|הגשה|מועד הגשה)\s*[:\-]\s*',
    caseSensitive: false,
  );

  /// Upcoming events from [entries] that are not imported yet (no assignment
  /// has their UID) and were not turned down before, soonest first.
  static List<MoodleCandidate> candidates({
    required List<FeedEntry> entries,
    required List<Course> courses,
    required List<Assignment> assignments,
    required Set<String> dismissed,
    required DateTime now,
  }) {
    final imported = {
      for (final a in assignments)
        if (a.externalId != null) a.externalId!,
    };
    final seen = <String>{};
    final out = <MoodleCandidate>[];
    for (final e in entries) {
      final uid = e.uid.trim();
      if (uid.isEmpty || !seen.add(uid)) continue;
      if (imported.contains(uid) || dismissed.contains(uid)) continue;
      if (!e.start.isAfter(now)) continue;
      final title = cleanTitle(e.summary);
      if (title.isEmpty) continue;
      out.add(
        MoodleCandidate(
          uid: uid,
          title: title,
          due: e.start,
          courseHint: e.categories.trim(),
          courseId: matchCourse(e, courses),
          isDeadline:
              _deadlineRe.hasMatch(e.summary) && !_opensRe.hasMatch(e.summary),
        ),
      );
    }
    out.sort((a, b) => a.due.compareTo(b.due));
    return out;
  }

  /// Imported assignments, not finished, whose event now has another time.
  static List<MoodleDueChange> dueChanges({
    required List<FeedEntry> entries,
    required List<Assignment> assignments,
  }) {
    final byUid = {for (final e in entries) e.uid.trim(): e};
    final out = <MoodleDueChange>[];
    for (final a in assignments) {
      final uid = a.externalId;
      if (uid == null || a.isCompleted) continue;
      final e = byUid[uid];
      if (e != null && e.start != a.dueDate) {
        out.add(MoodleDueChange(a, e.start));
      }
    }
    return out;
  }

  /// "Exercise 3 is due" -> "Exercise 3".
  static String cleanTitle(String summary) {
    var t = summary.trim();
    t = t.replaceFirst(_prefixRe, '');
    t = t.replaceFirst(_suffixRe, '');
    return t.trim();
  }

  /// The course named by the event's category (Moodle's course short name),
  /// else one named in its title.
  static String? matchCourse(FeedEntry e, List<Course> courses) {
    final hint = QuickAddParser.normalize(e.categories).trim();
    if (hint.isNotEmpty) {
      final compact = hint.replaceAll(' ', '');
      final hits = <String>{};
      for (final c in courses) {
        final code = QuickAddParser.normalize(c.code).replaceAll(' ', '');
        final name = QuickAddParser.normalize(c.name).trim();
        if ((code.isNotEmpty &&
                (compact == code ||
                    compact.contains(code) ||
                    code.contains(compact))) ||
            (name.isNotEmpty && (hint == name || hint.contains(name)))) {
          hits.add(c.id);
        }
      }
      if (hits.length == 1) return hits.first;
      for (final word in hint.split(RegExp(r'\s+'))) {
        if (word.length < 2) continue;
        final id = QuickAddParser.matchCourse(word, courses);
        if (id != null) return id;
      }
    }
    for (final word in e.summary.split(RegExp(r'\s+'))) {
      final w = QuickAddParser.normalize(word);
      if (w.length < 3) continue;
      final id = QuickAddParser.matchCourse(w, courses);
      if (id != null) return id;
    }
    return null;
  }
}
