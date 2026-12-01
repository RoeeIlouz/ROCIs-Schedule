import 'dart:io' show Platform;
import 'dart:ui' show Locale;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:rocis_schedule/features/assignments/assignment_reminder_service.dart';
import 'package:rocis_schedule/features/calendar_sync/services/sync_scheduler.dart'
    show calendarSyncDispatcher;
import 'package:rocis_schedule/firebase_options.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:rocis_schedule/shared/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

/// Keeps the scheduled assignment reminders right while the app is closed.
///
/// Reminders are planned two weeks ahead from the assignments on the device.
/// An assignment marked done elsewhere (in ROCIs Tasks, or on another device)
/// only reaches this device's cache when the app runs, so without this the
/// planned 9:00 notices would keep naming it. Every few hours this reads the
/// assignments from the cloud and plans the reminders again.
class AssignmentRefreshScheduler {
  AssignmentRefreshScheduler._();

  static const uniqueName = 'assignment-reminder-refresh';
  static const taskName = 'assignmentReminderRefresh';
  static const interval = Duration(hours: 6);
  static const _platformTimeout = Duration(seconds: 2);

  // Same keys ThemeProvider stores the settings under.
  static const _keyReminders = 'enable_assignment_reminders';
  static const _keyCountdown = 'enable_due_countdown';
  static const _keyLocale = 'locale';

  static bool get _supported => !kIsWeb && Platform.isAndroid;

  /// Registers the periodic refresh (Android only). Safe to call on every
  /// start: an existing registration is kept.
  static Future<void> registerPeriodic() async {
    if (!_supported) return;
    try {
      await Workmanager().initialize(calendarSyncDispatcher);
      await Workmanager().registerPeriodicTask(
        uniqueName,
        taskName,
        frequency: interval,
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (e) {
      debugPrint('AssignmentRefreshScheduler: register failed: $e');
    }
  }

  /// Runs in the background isolate: no UI setup. Returns true so the OS
  /// does not retry a plain failure (the next period tries again).
  static Future<bool> runBackground() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final reminders = prefs.getBool(_keyReminders) ?? true;
      final countdown = prefs.getBool(_keyCountdown) ?? false;
      if (!reminders && !countdown) return true;

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(_platformTimeout);
      // Signed-out (guest) data lives only on the device: nothing can change
      // it from elsewhere.
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return true;

      await NotificationService().init().timeout(_platformTimeout);
      // A failed read throws, leaving the planned reminders as they were.
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('assignments')
          .get(const GetOptions(source: Source.server));
      final assignments = [
        for (final doc in snapshot.docs) Assignment.fromMap(doc.data()),
      ];

      final code = prefs.getString(_keyLocale);
      await AssignmentReminderService().sync(
        assignments: assignments,
        enabled: reminders,
        countdown: countdown,
        locale: code == null ? null : Locale(code),
      );
    } catch (e) {
      debugPrint('AssignmentRefreshScheduler: background run failed: $e');
    }
    return true;
  }
}
