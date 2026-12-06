import 'package:shared_preferences/shared_preferences.dart';

/// Whether this is the app's first launch on this device, so the calendar
/// link welcome shows once, before the timetable.
class FirstRun {
  static const _key = 'first_run_calendar_done';

  /// True until the welcome is finished or skipped. Read synchronously by the
  /// router, so [load] runs before the app starts.
  static bool pending = false;

  /// An install that already has saved settings is an update, not a first
  /// launch: those users skip the welcome. On the web the welcome offers a
  /// file import instead of a link (browsers block the cross-site fetch).
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final done = prefs.getBool(_key);
      if (done != null) {
        pending = !done;
        return;
      }
      if (prefs.getKeys().isNotEmpty) {
        await prefs.setBool(_key, true);
        return;
      }
      pending = true;
      // Remembered, so quitting before finishing shows it again next launch.
      await prefs.setBool(_key, false);
    } catch (_) {
      pending = false;
    }
  }

  static Future<void> complete() async {
    pending = false;
    try {
      (await SharedPreferences.getInstance()).setBool(_key, true);
    } catch (_) {}
  }
}
