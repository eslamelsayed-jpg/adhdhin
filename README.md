# Adhdhin · أذِّن

Prayer times and adhan for every country, in Arabic. Free, no paid tiers, no market gating.

## What it does

- Prayer times for anywhere on earth, at governorate level, computed on the device from a
  bundled gazetteer of 245 countries, 3,914 regions and 69,673 cities. No network needed.
- Per-country calculation methods, because each authority publishes its own: Egypt's General
  Authority for Survey, Umm al-Qura, Diyanet, ISNA, the Muslim World League, and the rest.
- Device location with a manual override, so a wrong fix never leaves you with the wrong times.
- 126 muezzins, five bundled, the rest downloaded per voice.
- Hijri calendar with the month view and the ±1 day adjustment.
- A mihrab About screen, and an opening screen that appears once on cold start.

## The tabs

| Tab | What is in it |
| --- | --- |
| الرئيسية | Next prayer and countdown, today's five times, today's Hijri date |
| المواقيت | The monthly timetable, and the Hijri calendar |
| المؤذن | The voices, the five defaults, the optional post-adhan dua |
| المزيد | Calculation method, location, notifications, About |

## Build

```bash
flutter pub get
flutter build apk --release --target-platform android-arm64
```

Package id `app.islam.adhdhin`. Direct APK distribution, no store listing.

Third-party audio is deliberately not in this repository; the shipping build pulls the verified
recordings from a private repository at build time.

## Audio in this repository

The app's audio is fetched at build time and never committed, with six
exceptions that live in `assets/audio/` and are explained in
`assets/audio/PROVENANCE.md`.

The rule is one line: a recording that can be fetched as published is fetched;
a file that only exists because it was cut, repaired or re-encoded here is
committed, with the note that says where it came from. Today that is the
الشعراوي du'a after the adhan and the five iqama calls.
