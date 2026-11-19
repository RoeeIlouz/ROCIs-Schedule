import 'package:rocis_schedule/features/assignments/moodle/moodle_import_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rocis_schedule/features/courses/add_course_screen.dart';
import 'package:rocis_schedule/features/courses/course_provider.dart';
import 'package:rocis_schedule/features/assignments/add_assignment_screen.dart';
import 'package:rocis_schedule/features/assignments/assignment_provider.dart';
import 'package:rocis_schedule/features/auth/login_screen.dart';
import 'package:rocis_schedule/features/auth/register_screen.dart';
import 'package:rocis_schedule/features/auth/auth_service.dart';
import 'package:rocis_schedule/shared/services/firestore_service.dart';
import 'package:rocis_schedule/shared/theme/theme_provider.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/widgets/app_button.dart';
import 'package:rocis_schedule/features/schedule/add_event_screen.dart';
import 'package:rocis_schedule/shared/models/assignment_model.dart';
import 'package:rocis_schedule/shared/models/schedule_models.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Widget createTestableWidget(
  Widget child, {
  CourseProvider? courseProvider,
  AssignmentProvider? assignmentProvider,
  AuthService? authService,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<CourseProvider>.value(
        value: courseProvider ?? CourseProvider('test_guest'),
      ),
      ChangeNotifierProvider<MoodleImportProvider>(
        create: (_) => MoodleImportProvider(),
      ),
      ChangeNotifierProvider<AssignmentProvider>.value(
        value: assignmentProvider ?? AssignmentProvider('test_guest'),
      ),
      ChangeNotifierProvider<AuthService>.value(
        value: authService ?? AuthService(),
      ),
      ChangeNotifierProvider<ThemeProvider>.value(value: ThemeProvider()),
      Provider<FirestoreService>(create: (_) => FirestoreService()),
    ],
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

Future<CourseProvider> _providerWithCourse() async {
  final provider = CourseProvider('test_guest');
  await provider.addCourse(
    Course(
      id: 'c1',
      name: 'Algorithms',
      code: 'CS201',
      instructor: 'Dr. Turing',
      color: Colors.teal,
      credits: 4,
    ),
  );
  return provider;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Form Validation & User Input Suite', () {
    testWidgets(
      'AddCourseScreen validates empty fields and requires course name',
      (tester) async {
        // Phone viewport (~411dp wide): below the 720dp wide-layout breakpoint.
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createTestableWidget(const AddCourseScreen()));
        await tester.pumpAndSettle();

        final saveButton = find.byType(AppButton);
        expect(saveButton, findsOneWidget);
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        // Validation error should appear
        expect(find.text('This field is required'), findsWidgets);
      },
    );

    testWidgets(
      'AddAssignmentScreen displays form fields and dropdowns properly',
      (tester) async {
        // Phone viewport (~411dp wide): below the 720dp wide-layout breakpoint.
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          createTestableWidget(
            const AddAssignmentScreen(),
            courseProvider: await _providerWithCourse(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TextFormField), findsWidgets);
        expect(find.byType(ElevatedButton), findsWidgets);
      },
    );

    testWidgets(
      'AddAssignmentScreen without courses asks for a course instead of a form',
      (tester) async {
        await tester.pumpWidget(
          createTestableWidget(const AddAssignmentScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TextFormField), findsNothing);
        expect(find.text('Add a course first'), findsOneWidget);
      },
    );

    testWidgets('AddAssignmentScreen in edit mode pre-fills the assignment', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        createTestableWidget(
          AddAssignmentScreen(
            assignmentToEdit: Assignment(
              courseId: 'c1',
              title: 'Problem set 3',
              dueDate: DateTime(2026, 10, 10),
            ),
          ),
          courseProvider: await _providerWithCourse(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Assignment'), findsOneWidget);
      expect(find.text('Problem set 3'), findsOneWidget);
    });

    testWidgets('AddAssignmentScreen opened from a lecture pre-fills it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final courses = await _providerWithCourse();
      await courses.addEvent(
        ScheduleEvent(
          id: 'e1',
          courseId: 'c1',
          title: 'Algorithms Lecture',
          type: EventType.classType,
          startTime: DateTime(2026, 10, 4, 10),
          endTime: DateTime(2026, 10, 4, 12),
          daysOfWeek: const [0],
          recurring: true,
        ),
      );

      await tester.pumpWidget(
        createTestableWidget(
          AddAssignmentScreen(
            prefill: AssignmentPrefill(
              courseId: 'c1',
              lectureEventId: 'e1',
              lectureDate: DateTime(2026, 11, 1, 14, 30),
            ),
          ),
          courseProvider: courses,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add Assignment'), findsWidgets);
      expect(find.text('Algorithms'), findsOneWidget);
      // Lecture title and the session date, with the time of day dropped.
      expect(find.text('Algorithms Lecture  ·  Sun, Nov 1'), findsOneWidget);
    });

    testWidgets('AddEventScreen in edit mode pre-fills the event', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        createTestableWidget(
          AddEventScreen(
            eventToEdit: ScheduleEvent(
              id: 'e1',
              courseId: 'c1',
              title: 'Algorithms Lecture',
              type: EventType.classType,
              startTime: DateTime(2026, 10, 4, 10),
              endTime: DateTime(2026, 10, 4, 12),
              location: 'Hall B',
              daysOfWeek: const [0],
              recurring: true,
            ),
          ),
          courseProvider: await _providerWithCourse(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Event'), findsOneWidget);
      expect(find.text('Algorithms Lecture'), findsOneWidget);
      expect(find.text('Hall B'), findsOneWidget);
    });

    testWidgets('LoginScreen validates email and password input', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestableWidget(const LoginScreen()));
      await tester.pumpAndSettle();

      final signInButton = find.widgetWithText(ElevatedButton, 'Sign In');
      expect(signInButton, findsOneWidget);
      await tester.ensureVisible(signInButton);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      // Expect invalid email message
      expect(find.text('Please enter a valid email'), findsOneWidget);
    });

    testWidgets('RegisterScreen validates matching passwords', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createTestableWidget(const RegisterScreen()));
      await tester.pumpAndSettle();

      final textFields = find.byType(TextFormField);
      expect(textFields, findsNWidgets(3));

      await tester.enterText(textFields.at(0), 'student@university.edu');
      await tester.enterText(textFields.at(1), 'password123');
      await tester.enterText(textFields.at(2), 'mismatch456');
      await tester.pumpAndSettle();

      final registerButton = find.widgetWithText(
        ElevatedButton,
        'Create Account',
      );
      expect(registerButton, findsOneWidget);
      await tester.ensureVisible(registerButton);
      await tester.tap(registerButton);
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });
  });
}
