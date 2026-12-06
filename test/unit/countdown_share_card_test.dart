import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rocis_schedule/shared/widgets/countdown_share_card.dart';

const _labels = CountdownLabels(
  daysUntil: 'days until',
  dayUntil: 'day until',
  today: 'Today',
  madeWith: 'Made with ROCIs Schedule',
  share: 'Share countdown',
  link: 'rocisapps.com/schedule',
);

Widget _card(int days) => MaterialApp(
  home: Center(
    child: SizedBox(
      width: 240,
      child: CountdownShareCard(
        title: 'Physics exam',
        dateLabel: 'Monday, December 7, 2026',
        days: days,
        color: Colors.indigo,
        labels: _labels,
      ),
    ),
  ),
);

void main() {
  test('daysUntil counts calendar days, not 24-hour spans', () {
    final evening = DateTime(2026, 12, 1, 23, 30);
    expect(daysUntil(DateTime(2026, 12, 2, 0, 10), evening), 1);
    expect(daysUntil(DateTime(2026, 12, 1, 9), evening), 0);
    expect(daysUntil(DateTime(2026, 12, 7, 9), evening), 6);
    expect(daysUntil(DateTime(2026, 11, 30), evening), -1);
    // Across a DST change.
    expect(daysUntil(DateTime(2027, 3, 30), DateTime(2027, 3, 20)), 10);
  });

  testWidgets('the card shows the count, the right caption and the app', (
    tester,
  ) async {
    await tester.pumpWidget(_card(12));
    expect(find.text('12'), findsOneWidget);
    expect(find.text('days until'), findsOneWidget);
    expect(find.text('Physics exam'), findsOneWidget);
    expect(find.text('Made with ROCIs Schedule'), findsOneWidget);
    expect(find.text('rocisapps.com/schedule'), findsOneWidget);

    await tester.pumpWidget(_card(1));
    expect(find.text('day until'), findsOneWidget);

    await tester.pumpWidget(_card(0));
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });
}
