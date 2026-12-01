import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_schedule/features/calendar_sync/services/calendar_source.dart';

void main() {
  group('normalizeFeedUrl', () {
    test('webcal links become https', () {
      expect(
        normalizeFeedUrl(' webcal://p01-caldav.icloud.com/published/2/abc ')
            .toString(),
        'https://p01-caldav.icloud.com/published/2/abc',
      );
      expect(
        normalizeFeedUrl('WEBCALS://example.edu/feed.ics').toString(),
        'https://example.edu/feed.ics',
      );
    });

    test('https and http links pass through, brackets dropped', () {
      expect(
        normalizeFeedUrl('<https://canvas.example.edu/feeds/calendars/u.ics>')
            .toString(),
        'https://canvas.example.edu/feeds/calendars/u.ics',
      );
      expect(normalizeFeedUrl('http://x.org/a.ics').toString(),
          'http://x.org/a.ics');
    });

    test('anything that is not a web link is rejected', () {
      expect(normalizeFeedUrl(''), isNull);
      expect(normalizeFeedUrl('my calendar'), isNull);
      expect(normalizeFeedUrl('ftp://x.org/a.ics'), isNull);
      expect(normalizeFeedUrl('mailto:a@b.c'), isNull);
    });
  });
}
