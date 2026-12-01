import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_schedule/shared/services/deep_link.dart';

void main() {
  setUp(() => ScheduleDeepLink.pendingEvent.value = null);

  test('an event link opens the schedule and remembers the event and day', () {
    final location = ScheduleDeepLink.redirect(
      Uri.parse('rocisschedule://event?id=abc%20123&date=2026-12-03'),
    );
    expect(location, '/schedule');
    expect(
      ScheduleDeepLink.pendingEvent.value,
      PendingEventLink('abc 123', DateTime(2026, 12, 3)),
    );
  });

  test('an event link without a date leaves the day to the schedule', () {
    ScheduleDeepLink.redirect(Uri.parse('rocisschedule://event?id=e1'));
    expect(ScheduleDeepLink.pendingEvent.value, const PendingEventLink('e1'));
  });

  test('only the query of the link reaching the router still works', () {
    expect(ScheduleDeepLink.redirect(Uri.parse('/?id=e1')), '/schedule');
    expect(ScheduleDeepLink.pendingEvent.value, const PendingEventLink('e1'));
  });

  test('other rocisschedule links open their tab', () {
    expect(
      ScheduleDeepLink.redirect(Uri.parse('rocisschedule://assignments')),
      '/assignments',
    );
    expect(ScheduleDeepLink.redirect(Uri.parse('rocisschedule://')), '/schedule');
    expect(ScheduleDeepLink.pendingEvent.value, isNull);
  });

  test('app routes are left alone', () {
    expect(ScheduleDeepLink.redirect(Uri.parse('/courses')), isNull);
    expect(ScheduleDeepLink.redirect(Uri.parse('/share?id=x')), isNull);
    expect(ScheduleDeepLink.redirect(Uri.parse('/schedule')), isNull);
    expect(ScheduleDeepLink.redirect(Uri.parse('rocisschedule://event')), '/schedule');
    expect(ScheduleDeepLink.pendingEvent.value, isNull);
  });
}
