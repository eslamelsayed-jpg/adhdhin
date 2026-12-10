// The reminder arithmetic, tested without a notification platform: what the
// phone is told to raise, and when.
import 'package:adhdhin/data/notification_look.dart';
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

  test('sunrise sounds at its own moment, shifted by the offset he set', () {
    final entries = _day();
    final plans = PrayerAlarms.planFor(
      entries: entries,
      preAdhan: const {},
      iqama: const {},
      sunriseOn: true,
      sunriseOffsetMinutes: -5,
      sunriseSoundId: 'sunrise-birds',
    );
    expect(plans, hasLength(1));
    expect(plans.single.kind, AlarmKind.sunrise);
    expect(plans.single.at, entries[1].at.subtract(const Duration(minutes: 5)));
    expect(plans.single.voiceId, 'sunrise-birds');
  });

  test('sunrise makes no sound at all when it is off', () {
    final plans = PrayerAlarms.planFor(
      entries: _day(),
      preAdhan: const {},
      iqama: const {},
      sunriseOn: false,
    );
    expect(plans.where((p) => p.kind == AlarmKind.sunrise), isEmpty);
  });

  test('the iqama is silent while its own switch is off, whatever the gaps', () {
    final plans = PrayerAlarms.planFor(
      entries: _day(),
      preAdhan: const {},
      iqama: const {'العصر': Reminder(on: true, minutes: 15)},
      iqamaEnabled: false,
    );
    expect(plans.where((p) => p.kind == AlarmKind.iqama), isEmpty);
  });

  test('an iqama plan carries its own voice and that prayer\'s minutes', () {
    final entries = _day();
    final plans = PrayerAlarms.planFor(
      entries: entries,
      preAdhan: const {},
      iqama: const {'الفجر': Reminder(on: true, minutes: 25)},
      iqamaVoiceId: 'iqama-makkah',
    );
    expect(plans, hasLength(1));
    expect(plans.single.kind, AlarmKind.iqama);
    expect(plans.single.at, entries[0].at.add(const Duration(minutes: 25)));
    // The owner sent one iqama recording per prayer, so Fajr's plan carries
    // Fajr's own file, not one shared id.
    expect(plans.single.voiceId, 'iqama-fajr');
  });

  test('every prayer takes its own iqama recording', () {
    final plans = PrayerAlarms.planFor(
      entries: _day(),
      preAdhan: const {},
      iqama: const {
        'الفجر': Reminder(on: true, minutes: 25),
        'الظهر': Reminder(on: true, minutes: 15),
        'العصر': Reminder(on: true, minutes: 15),
        'المغرب': Reminder(on: true, minutes: 5),
        'العشاء': Reminder(on: true, minutes: 15),
      },
      iqamaVoiceId: 'iqama-makkah',
    );
    final voices = plans
        .where((p) => p.kind == AlarmKind.iqama)
        .map((p) => p.voiceId)
        .toList();
    expect(voices, <String>[
      'iqama-fajr',
      'iqama-dhuhr',
      'iqama-asr',
      'iqama-maghrib',
      'iqama-isha',
    ]);
  });

  group('what has to happen at each prayer time', () {
    final base = DateTime(2026, 12, 10, 5, 7);
    final entries = <PrayerEntry>[
      PrayerEntry('الفجر', base),
      PrayerEntry('الشروق', base.add(const Duration(minutes: 92))),
      PrayerEntry('الظهر', base.add(const Duration(hours: 6))),
      PrayerEntry('العصر', base.add(const Duration(hours: 9))),
      PrayerEntry('المغرب', base.add(const Duration(hours: 12))),
      PrayerEntry('العشاء', base.add(const Duration(hours: 14))),
    ];
    final nextFajr = base.add(const Duration(days: 1));

    test('every prayer gets one moment, and sunrise never gets an adhan', () {
      final moments = PrayerAlarms.momentsFor(
        entries: entries,
        nextFajr: nextFajr,
        adhanOn: {'الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'},
      );
      expect(moments.length, entries.length);
      expect(moments[1].prayer, 'الشروق');
      expect(moments[1].adhan, isFalse);
      expect(moments[0].adhan, isTrue);
    });

    test('a prayer the user silenced gets no adhan', () {
      final moments = PrayerAlarms.momentsFor(
        entries: entries,
        nextFajr: nextFajr,
        adhanOn: {'الفجر'},
      );
      expect(moments[0].adhan, isTrue);
      expect(moments[2].adhan, isFalse);
    });

    test('each prayer carries its own voice, and a prayer without one is null', () {
      final moments = PrayerAlarms.momentsFor(
        entries: entries,
        nextFajr: nextFajr,
        adhanOn: {'الفجر', 'الظهر'},
        voiceByPrayer: {'الفجر': 'nasr-qatami', 'الظهر': 'makkah-haram'},
      );
      expect(moments[0].voiceId, 'nasr-qatami');
      expect(moments[2].voiceId, 'makkah-haram');
      expect(moments[3].voiceId, isNull);
    });

    test('a voice owns its own channel and its own raw resource', () {
      expect(
        NotificationLook.adhanChannelIdFor('nasr-qatami'),
        isNot(NotificationLook.adhanChannelIdFor('makkah-haram')),
      );
      expect(
        NotificationLook.adhanResourceFor('nasr-qatami'),
        'adhan_nasr_qatami',
      );
      expect(
        NotificationLook.adhanResourceFor('abdulbasit'),
        'adhan_abdulbasit',
      );
    });

    test('the rollover names the next prayer from the same table', () {
      final moments = PrayerAlarms.momentsFor(
        entries: entries,
        nextFajr: nextFajr,
        adhanOn: const <String>{},
      );
      expect(moments[3].prayer, 'العصر');
      expect(moments[3].nextPrayer, 'المغرب');
      expect(moments[3].nextAt, entries[4].at);
      // Past Isha the next call is tomorrow's Fajr, not a negative count.
      expect(moments.last.nextPrayer, 'الفجر');
      expect(moments.last.nextAt, nextFajr);
      expect(moments.last.nextAt.isAfter(moments.last.at), isTrue);
    });

    test('ids are unique and stable', () {
      final a = PrayerAlarms.momentsFor(
        entries: entries,
        nextFajr: nextFajr,
        adhanOn: const <String>{},
      );
      final b = PrayerAlarms.momentsFor(
        entries: entries,
        nextFajr: nextFajr,
        adhanOn: {'الفجر'},
      );
      expect(a.map((m) => m.id).toSet().length, a.length);
      expect(a.map((m) => m.id).toList(), b.map((m) => m.id).toList());
    });
  });
}
