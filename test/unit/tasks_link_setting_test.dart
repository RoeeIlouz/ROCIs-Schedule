import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rocis_schedule/features/assignments/assignment_provider.dart';
import 'package:rocis_schedule/features/assignments/moodle/moodle_import_provider.dart';
import 'package:rocis_schedule/features/auth/auth_service.dart';
import 'package:rocis_schedule/features/courses/course_provider.dart';
import 'package:rocis_schedule/features/profile/settings_screen.dart';
import 'package:rocis_schedule/features/tasks/synced_tasks_provider.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/models/synced_task_model.dart';
import 'package:rocis_schedule/shared/services/tasks_firestore_service.dart';
import 'package:rocis_schedule/shared/theme/theme_provider.dart';

class _FakeTasksService extends TasksFirestoreService {
  int fetches = 0;

  @override
  Future<List<SyncedTask>> fetchTasks() async {
    fetches++;
    return [];
  }
}

Future<ThemeProvider> _loadedTheme() async {
  final provider = ThemeProvider();
  await Future<void>.delayed(const Duration(milliseconds: 50));
  return provider;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ROCIs Tasks integration setting', () {
    test('is on by default, so current behavior is unchanged', () async {
      final provider = await _loadedTheme();
      expect(provider.tasksLinkEnabled, isTrue);
      // The beta send actions keep their own default (off).
      expect(provider.tasksSendActionsEnabled, isFalse);
    });

    test('persists when turned off and on again', () async {
      final provider = await _loadedTheme();
      await provider.setTasksLinkEnabled(false);
      expect(provider.tasksLinkEnabled, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('rocis_tasks_link_enabled'), isFalse);
      expect((await _loadedTheme()).tasksLinkEnabled, isFalse);

      await provider.setTasksLinkEnabled(true);
      expect((await _loadedTheme()).tasksLinkEnabled, isTrue);
    });

    test(
      'send-to-Tasks actions need both the switch and the beta flag',
      () async {
        final provider = await _loadedTheme();
        await provider.setEnableTasksIntegration(true);
        expect(provider.tasksSendActionsEnabled, isTrue);

        await provider.setTasksLinkEnabled(false);
        expect(provider.tasksSendActionsEnabled, isFalse);
        // The beta choice is kept for when the switch is turned back on.
        expect(provider.enableTasksIntegration, isTrue);
      },
    );
  });

  group('SyncedTasksProvider gating', () {
    test('when disabled it never listens or loads, even signed in', () async {
      final service = _FakeTasksService();
      final authChanges = StreamController<Object?>.broadcast();
      final provider = SyncedTasksProvider(
        tasksService: service,
        uid: 'u1',
        tasksAuthChanges: authChanges.stream,
        enabled: false,
      );

      expect(provider.enabled, isFalse);
      expect(authChanges.hasListener, isFalse);
      authChanges.add(Object());
      await provider.loadTasks();
      await pumpEventQueue();
      expect(service.fetches, 0);
      expect(provider.tasks, isEmpty);

      provider.dispose();
      await authChanges.close();
    });

    test('is enabled by default', () async {
      final service = _FakeTasksService();
      final authChanges = StreamController<Object?>.broadcast();
      final provider = SyncedTasksProvider(
        tasksService: service,
        uid: 'u1',
        tasksAuthChanges: authChanges.stream,
      );

      expect(provider.enabled, isTrue);
      expect(authChanges.hasListener, isTrue);
      authChanges.add(Object());
      await pumpEventQueue();
      expect(service.fetches, 1);

      provider.dispose();
      await authChanges.close();
    });
  });

  group('Settings switch', () {
    Widget wrap(ThemeProvider themeProvider) => MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: AuthService()),
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<CourseProvider>.value(
          value: CourseProvider('test_uid'),
        ),
        ChangeNotifierProvider<MoodleImportProvider>(
          create: (_) => MoodleImportProvider(),
        ),
        ChangeNotifierProvider<AssignmentProvider?>.value(
          value: AssignmentProvider('test_uid'),
        ),
      ],
      child: const MaterialApp(
        localizationsDelegates: [AppLocalizationsDelegate()],
        supportedLocales: [Locale('en'), Locale('he')],
        home: SettingsScreen(),
      ),
    );

    final switchFinder = find.byKey(const ValueKey('tasks_link_switch'));

    testWidgets(
      'shows the localized switch, on by default, and turns it off',
      (tester) async {
        final themeProvider = ThemeProvider();
        await tester.pumpWidget(wrap(themeProvider));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          switchFinder,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('ROCIs Tasks integration'), findsOneWidget);
        expect(
          find.text(
            'Show your ROCIs Tasks to-dos in the schedule and allow sending '
            'items to Tasks',
          ),
          findsOneWidget,
        );
        expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);

        await tester.tap(switchFinder);
        await tester.pumpAndSettle();

        expect(themeProvider.tasksLinkEnabled, isFalse);
        expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('rocis_tasks_link_enabled'), isFalse);
      },
      variant: _noGoogleCalendar,
    );

    testWidgets('the ROCIs Tasks tiles follow the switch', (tester) async {
      SharedPreferences.setMockInitialValues({'beta_tasks_integration': true});
      final themeProvider = ThemeProvider();
      await tester.pumpWidget(wrap(themeProvider));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        switchFinder,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ROCIs Tasks'), findsOneWidget);

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(find.text('ROCIs Tasks'), findsNothing);
    }, variant: _noGoogleCalendar);
  });
}

/// The Google Calendar tile (Android only) needs services these tests do not
/// set up, and it sits below the ROCIs Tasks section.
final _noGoogleCalendar = TargetPlatformVariant.only(TargetPlatform.iOS);
