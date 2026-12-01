import 'package:rocis_schedule/features/assignments/quick_add_parser.dart';
import 'package:rocis_schedule/features/calendar_sync/models/feed_entry.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';

/// One Moodle calendar event the user hasn't decided on yet.
class MoodleCandidate {
  final String uid;
  final String title;
  final DateTime due;

  /// The course name Moodle gave (CATEGORIES without the section and number
  /// parts), for display and for remembering the user's course choice.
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
    r'(\bdue\b|\bcloses?\b|deadline|submission|להגשה|להגיש|הגשה|הגשת|נסגר|מועד אחרון|תאריך יעד)',
    caseSensitive: false,
  );
  static final _opensRe = RegExp(
    r'(\bopens?\b|נפתח|נפתחת|פתיחת)',
    caseSensitive: false,
  );

  /// Wording Moodle wraps around the activity name.
  static final _suffixRe = RegExp(
    r'\s*[-:]?\s*((submission )?is due|due|closes|opens|should be completed|להגשה|תאריך הגשה|מועד הגשה|נסגר|נסגרת|נסגרים)\s*$',
    caseSensitive: false,
  );

  /// Wording that only counts as a prefix with a colon or dash ("הגשה: X").
  static final _prefixRe = RegExp(
    r'^\s*(due|deadline|הגשת|הגשה)\s*[:\-]\s*',
    caseSensitive: false,
  );

  /// Wording that is always a prefix: "תאריך הגשה X", "נפתח ב X",
  /// "יש להגיש את 'X'".
  static final _leadRe = RegExp(
    r'^\s*(תאריך הגשה|מועד הגשה|נפתח ב|נפתח|יש להגיש את)\s*[:\-]?\s*',
  );

  static final _quotedRe = RegExp(r'''^["'״](.+)["'״]$''');

  /// "פיזיקה-מכניקה - מרוכז - 279090300-0-20271" -> "פיזיקה-מכניקה".
  static String courseName(String categories) =>
      categories.split(RegExp(r'\s+[-–]\s+')).first.trim();

  /// The course number in a category ("279090300"), if any.
  static String? _courseNumber(String categories) =>
      RegExp(r'\d{4,}').firstMatch(categories)?.group(0);

  /// Upcoming events from [entries] that are not imported yet (no assignment
  /// has their UID) and were not turned down before, soonest first.
  static List<MoodleCandidate> candidates({
    required List<FeedEntry> entries,
    required List<Course> courses,
    required List<Assignment> assignments,
    required Set<String> dismissed,
    required DateTime now,
    Map<String, String> learned = const {},
  }) {
    final imported = {
      for (final a in assignments)
        if (a.externalId != null) a.externalId!,
    };
    final courseIds = {for (final c in courses) c.id};

    // The same activity often comes once per course section (regular and
    // "מרוכז") with different UIDs: offer it once, and leave it out when any
    // copy was already imported or turned down.
    final groups = <String, List<FeedEntry>>{};
    final seen = <String>{};
    for (final e in entries) {
      final uid = e.uid.trim();
      if (uid.isEmpty || !seen.add(uid)) continue;
      if (!e.start.isAfter(now)) continue;
      final title = cleanTitle(e.summary);
      if (title.isEmpty) continue;
      final key =
          '${QuickAddParser.normalize(title)}|'
          '${e.start.toUtc().toIso8601String()}';
      (groups[key] ??= []).add(e);
    }

    final out = <MoodleCandidate>[];
    for (final group in groups.values) {
      final taken = group.any((e) {
        final uid = e.uid.trim();
        return imported.contains(uid) || dismissed.contains(uid);
      });
      if (taken) continue;
      final e = group.first;
      final hint = courseName(e.categories);
      final remembered = learned[hint];
      out.add(
        MoodleCandidate(
          uid: e.uid.trim(),
          title: cleanTitle(e.summary),
          due: e.start,
          courseHint: hint,
          courseId: remembered != null && courseIds.contains(remembered)
              ? remembered
              : matchCourse(e, courses),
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

  /// "Exercise 3 is due" -> "Exercise 3"; "יש להגיש את 'מטלה 3'" -> "מטלה 3".
  static String cleanTitle(String summary) {
    var t = summary.trim();
    t = t.replaceFirst(_leadRe, '');
    t = t.replaceFirst(_prefixRe, '');
    t = t.replaceFirst(_suffixRe, '').trim();
    final quoted = _quotedRe.firstMatch(t);
    if (quoted != null) t = quoted.group(1)!.trim();
    return t;
  }

  /// The course named by the event's category (Moodle's course short name),
  /// else one named in its title.
  static String? matchCourse(FeedEntry e, List<Course> courses) {
    // Hyphens join words here ("פיזיקה-מכניקה"): make them spaces before
    // normalize() drops them.
    String words(String s) => QuickAddParser.normalize(
      s.replaceAll(RegExp(r'[-–_]'), ' '),
    ).replaceAll(RegExp(r'\s+'), ' ').trim();

    final hint = words(courseName(e.categories));
    final number = _courseNumber(e.categories);
    if (hint.isNotEmpty || number != null) {
      final compact = hint.replaceAll(' ', '');
      final hits = <String>{};
      for (final c in courses) {
        final code = QuickAddParser.normalize(c.code).replaceAll(' ', '');
        final name = words(c.name);
        final codeHit =
            code.isNotEmpty &&
            (compact == code ||
                (number != null &&
                    code.length >= 4 &&
                    number.startsWith(code)));
        final nameHit =
            name.isNotEmpty &&
            hint.isNotEmpty &&
            (hint == name || hint.contains(name) || name.contains(hint));
        if (codeHit || nameHit) hits.add(c.id);
      }
      if (hits.length == 1) return hits.first;
      // Calculus is usually "חדו"א" in the user's own list.
      if (RegExp(r'חשבון דיפרנציאלי|אינפיניטסימלי|calculus').hasMatch(hint)) {
        final id = QuickAddParser.matchCourse('חדוא', courses);
        if (id != null) return id;
      }
      for (final word in hint.split(' ')) {
        if (word.length < 3) continue;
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
