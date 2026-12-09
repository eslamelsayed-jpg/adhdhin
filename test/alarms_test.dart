// The reminder arithmetic, tested without a notification platform: what the
// phone is told to raise, and when.
import 'package:adhdhin/data/prayer_alarms.dart';
import 'package:adhdhin/data/prayer_engine.dart';
import 'package:flutter_test/flutter_test.dart';

List<PrayerEntry> _day() {
  final base = DateTime(2026, 12, 9, 5, 0);
  return <PrayerEntry>[
    PrayerEntry('الفجر', base),
    PrayerEntry('الشروق', base.add(const Duration(hours: 1, minutes: 30))),
    PrayerEntry('الظهر', base.add(const Duration(hours: 7))),
    PrayerEntry('العصر', base.add(const Duration(hours: 10))),
    PrayerEntry('المغرب', base.add(const Duration(hours: 12))),
    PrayerEntry('العشاء', base.add(const Duration(hours: 13, minutes: 30))),
  ];
}

void main() {
  test('nothing is planned when every reminder is off', () {
    final plans = PrayerAlarms.planFor(
      entries: _day(),
      preAdhan: const {},
      iqama: const {},
    );
    expect(plans, isEmpty);
  });

  test('a pre-adhan reminder lands exactly its minutes before the prayer', () {
    final entries = _day();
    final plans = PrayerAlarms.planFor(
      entries: entries,
      preAdhan: const {'العصر': Reminder(on: true, minutes: 10)},
      iqama: const {},
    );
    expect(plans, hasLength(1));
    expect(plans.single.at, entries[3].at.subtract(const Duration(minutes: 10)));
    expect(plans.single.title, contains('العصر'));
  });

  test('an iqama reminder lands its minutes after the adhan', () {
    final entries = _day();
    final plans = PrayerAlarms.planFor(
      entries: entries,
      preAdhan: const {},
      iqama: const {'المغرب': Reminder(on: true, minutes: 15)},
    );
    expect(plans, hasLength(1));
    expect(plans.single.at, entries[4].at.add(const Duration(minutes: 15)));
    expect(plans.single.title, contains('الإقامة'));
  });

  test('sunrise never gets an iqama, because it is not a prayer', () {
    final plans = PrayerAlarms.planFor(
      entries: _day(),
      preAdhan: const {},
      iqama: const {'الشروق': Reminder(on: true, minutes: 10)},
    );
    expect(plans, isEmpty);
  });

  test('every plan has its own id so one reminder cannot cancel another', () {
    final entries = _day();
    final plans = PrayerAlarms.planFor(
      entries: entries,
      preAdhan: const {
        'الفجر': Reminder(on: true, minutes: 10),
        'الظهر': Reminder(on: true, minutes: 10),
      },
      iqama: const {
        'الفجر': Reminder(on: true, minutes: 20),
        'الظهر': Reminder(on: true, minutes: 20),
      },
    );
    expect(plans, hasLength(4));
    expect(plans.map((p) => p.id).toSet(), hasLength(4));
  });
}
