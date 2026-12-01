import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rocis_schedule/features/assignments/assignment_provider.dart';
import 'package:rocis_schedule/features/assignments/moodle/moodle_import.dart';
import 'package:rocis_schedule/features/calendar_sync/models/feed_entry.dart';
import 'package:rocis_schedule/features/calendar_sync/services/calendar_source.dart';
import 'package:rocis_schedule/features/calendar_sync/services/feed_parser.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Why the last check failed, as an l10n key.
enum MoodleError { notCalendar, network }

/// Finds new assignments in the user's Moodle calendar export and imports
/// the ones they accept. The export link carries a personal token, so it is
/// kept in secure storage and never logged.
class MoodleImportProvider extends ChangeNotifier {
  static const _urlKey = 'moodle.feedUrl';
  static const _dismissedKey = 'moodle.dismissed';
  static const _maxDismissed = 1000;

  /// Moodle course name -> app course id, learned from the user's choices.
  static const _courseMapKey = 'moodle.courseMap';

  final FlutterSecureStorage _secure;
  final Future<FetchResult> Function(Uri url)? _fetchOverride;

  MoodleImportProvider({
    FlutterSecureStorage? secure,
    @visibleForTesting Future<FetchResult> Function(Uri url)? fetch,
  }) : _secure = secure ?? const FlutterSecureStorage(),
       _fetchOverride = fetch;

  List<FeedEntry> _entries = const [];
  Set<String> _dismissed = {};
  final Map<String, String> _learned = {};
  bool _loadedPrefs = false;
  bool _hasUrl = false;
  bool _checking = false;
  bool _autoChecked = false;
  bool _checkedOnce = false;
  MoodleError? _error;
  int _lastDueUpdates = 0;

  bool get hasUrl => _hasUrl;
  bool get checking => _checking;
  bool get checkedOnce => _checkedOnce;
  MoodleError? get error => _error;
  int get lastDueUpdates => _lastDueUpdates;

  /// What is still waiting for a yes or no, given the current data.
  List<MoodleCandidate> pending(
    List<Course> courses,
    List<Assignment> assignments,
  ) => MoodleImport.candidates(
    entries: _entries,
    courses: courses,
    assignments: assignments,
    dismissed: _dismissed,
    now: DateTime.now(),
    learned: _learned,
  );

  Future<void> _ensureLoaded() async {
    if (_loadedPrefs) return;
    _loadedPrefs = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _dismissed = (prefs.getStringList(_dismissedKey) ?? const []).toSet();
      for (final line in prefs.getStringList(_courseMapKey) ?? const []) {
        final tab = line.indexOf('\t');
        if (tab > 0) _learned[line.substring(0, tab)] = line.substring(tab + 1);
      }
    } catch (_) {}
    _hasUrl = (await _readUrl()) != null;
  }

  Future<String?> _readUrl() async {
    try {
      final v = await _secure.read(key: _urlKey);
      return v == null || v.isEmpty ? null : v;
    } catch (_) {
      debugPrint('MoodleImport: secure read failed');
      return null;
    }
  }

  /// Saves the export link (null removes it) and checks it.
  Future<bool> setUrl(String? url, AssignmentProvider assignments) async {
    await _ensureLoaded();
    final clean = url?.trim();
    try {
      if (clean == null || clean.isEmpty) {
        await _secure.delete(key: _urlKey);
        _hasUrl = false;
        _entries = const [];
        _error = null;
        _checkedOnce = false;
        notifyListeners();
        return true;
      }
      await _secure.write(key: _urlKey, value: clean);
    } catch (_) {
      debugPrint('MoodleImport: secure write failed');
    }
    _hasUrl = true;
    return check(assignments);
  }

  /// Once per app run, when a link is saved and the assignments are loaded.
  Future<void> autoCheck(AssignmentProvider assignments) async {
    if (_autoChecked || kIsWeb || assignments.isLoading) return;
    _autoChecked = true;
    await _ensureLoaded();
    if (_hasUrl) await check(assignments);
  }

  /// Fetches the saved link. True on success.
  Future<bool> check(AssignmentProvider assignments) async {
    await _ensureLoaded();
    final raw = await _readUrl();
    final url = raw == null ? null : Uri.tryParse(raw);
    if (url == null || !url.hasScheme) return false;
    _checking = true;
    _error = null;
    notifyListeners();
    final result = await (_fetchOverride ?? _fetch)(url);
    _checking = false;
    switch (result) {
      case FetchOk(:final body):
        await _apply(FeedParser.parse(body), assignments);
        return true;
      case FetchNeedsLogin():
        _error = MoodleError.notCalendar;
      case FetchFailed(:final reason):
        _error = reason == 'response is not a calendar'
            ? MoodleError.notCalendar
            : MoodleError.network;
    }
    notifyListeners();
    return false;
  }

  /// Web, or a downloaded file: the calendar text itself.
  Future<bool> checkFile(String body, AssignmentProvider assignments) async {
    await _ensureLoaded();
    if (!FeedParser.looksLikeCalendar(body)) {
      _error = MoodleError.notCalendar;
      notifyListeners();
      return false;
    }
    _error = null;
    await _apply(FeedParser.parse(body), assignments);
    return true;
  }

  static Future<FetchResult> _fetch(Uri url) => PublicIcsSource(url).fetch();

  Future<void> _apply(
    List<FeedEntry> entries,
    AssignmentProvider assignments,
  ) async {
    _entries = entries;
    _checkedOnce = true;
    final changes = MoodleImport.dueChanges(
      entries: entries,
      assignments: assignments.assignments,
    );
    for (final c in changes) {
      await assignments.addAssignment(c.assignment.copyWith(dueDate: c.newDue));
    }
    _lastDueUpdates = changes.length;
    notifyListeners();
  }

  /// Imports [accepted] (uid -> course id) and turns the rest of [offered]
  /// down so they are not suggested again. Returns how many were added.
  Future<int> decide({
    required List<MoodleCandidate> offered,
    required Map<String, String> accepted,
    required AssignmentProvider assignments,
  }) async {
    await _ensureLoaded();
    var added = 0;
    for (final c in offered) {
      final courseId = accepted[c.uid];
      if (courseId == null) {
        _dismissed.add(c.uid);
        continue;
      }
      if (c.courseHint.isNotEmpty) _learned[c.courseHint] = courseId;
      await assignments.addAssignment(
        Assignment(
          courseId: courseId,
          title: c.title,
          dueDate: c.due,
          externalId: c.uid,
        ),
      );
      added++;
    }
    await _saveDismissed();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_courseMapKey, [
        for (final e in _learned.entries) '${e.key}\t${e.value}',
      ]);
    } catch (_) {}
    notifyListeners();
    return added;
  }

  /// Offers everything that was turned down again.
  Future<void> resetDismissed() async {
    await _ensureLoaded();
    _dismissed.clear();
    await _saveDismissed();
    notifyListeners();
  }

  Future<void> _saveDismissed() async {
    var list = _dismissed.toList();
    if (list.length > _maxDismissed) {
      list = list.sublist(list.length - _maxDismissed);
      _dismissed = list.toSet();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_dismissedKey, list);
    } catch (_) {}
  }

  /// For screens that need [hasUrl] before the first check.
  Future<void> load() async {
    final before = _loadedPrefs;
    await _ensureLoaded();
    if (!before) notifyListeners();
  }
}
