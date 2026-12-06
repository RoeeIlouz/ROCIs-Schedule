import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_schedule/features/onboarding/first_run.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FirstRun.pending = false);

  test('A new install shows the calendar welcome', () async {
    SharedPreferences.setMockInitialValues({});
    await FirstRun.load();
    expect(FirstRun.pending, isTrue);
  });

  test('An update with saved settings skips it and remembers that', () async {
    SharedPreferences.setMockInitialValues({'locale': 'en'});
    await FirstRun.load();
    expect(FirstRun.pending, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('first_run_calendar_done'), isTrue);
  });

  test('Finishing or skipping shows it only once', () async {
    SharedPreferences.setMockInitialValues({});
    await FirstRun.load();
    await FirstRun.complete();
    expect(FirstRun.pending, isFalse);
    await FirstRun.load();
    expect(FirstRun.pending, isFalse);
  });

  test('Quitting before finishing shows it again next launch', () async {
    SharedPreferences.setMockInitialValues({});
    await FirstRun.load();
    // Something else writes a setting, but the welcome was never finished.
    (await SharedPreferences.getInstance()).setString('locale', 'he');
    await FirstRun.load();
    expect(FirstRun.pending, isTrue);
  });
}
