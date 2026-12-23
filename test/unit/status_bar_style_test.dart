import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:rocis_schedule/features/courses/screens/course_qr_scanner_screen.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/theme/app_theme.dart';
import 'package:rocis_schedule/shared/theme/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final themes = <String, (ThemeData, Brightness)>{
    'light': (AppTheme.lightTheme(null), Brightness.dark),
    'dark': (AppTheme.darkTheme(null), Brightness.light),
    'amoled': (AppTheme.darkTheme(null, isAmoled: true), Brightness.light),
  };

  for (final MapEntry(key: name, value: (theme, icons)) in themes.entries) {
    testWidgets('$name theme: $icons status bar icons with an AppBar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(appBar: AppBar(title: const Text('x'))),
        ),
      );
      await tester.pumpAndSettle();
      expect(SystemChrome.latestStyle?.statusBarIconBrightness, icons);
    });

    testWidgets('$name theme: $icons status bar icons without an AppBar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: AppTheme.statusBarBuilder,
          home: const Scaffold(),
        ),
      );
      await tester.pumpAndSettle();
      expect(SystemChrome.latestStyle?.statusBarIconBrightness, icons);
    });
  }

  testWidgets('QR scanner keeps light icons in the light theme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(
          theme: AppTheme.lightTheme(null),
          builder: AppTheme.statusBarBuilder,
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CourseQrScannerScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.light);
  });
}
