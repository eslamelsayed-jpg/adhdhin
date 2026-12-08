# Adhdhin — build plan

Free, no paid tiers. Worldwide, no market gating. Android first, Flutter.

## Tab bar (decided by the owner, this order)

1. **الرئيسية** — next prayer and countdown, today's five times, today's Hijri date.
2. **المواقيت** — the monthly timetable, and the full Hijri calendar with the ±1 day adjustment.
3. **المؤذن** — the 126 voices with preview and per-voice download, the five defaults, and the
   optional post-adhan dua setting (off by default, El-Shaarawi first choice).
4. **المزيد** — calculation method, location override, notification and background-permission
   help, and the entry to About.

Home is the first tab. About is reached from المزيد.

## Locked decisions

- Name: Latin `Adhdhin`, Arabic `أذِّن` (shadda and kasra). Package id `app.islam.adhdhin`.
- No geometric star motifs anywhere.
- About screen matches the locked mockup exactly, Hijri year reads 1448 H.
- Opening screen on cold start only, ~2 s, tappable, verse with tashkeel in Nastaliq in the mihrab.
- Location: worldwide, governorate-level, device location with manual override, per-country
  calculation method.
- Free app, no paid voice packs. No Quran, adhkar or duas section beyond the optional post-adhan dua.
- Third-party audio never enters this repo: `assets/audio/` is gitignored. Audio ships after the
  recordings set is verified clean.
- Direct APK distribution, 80 MB ceiling. No Google Play for now.
- Repo is public: https://github.com/eslamelsayed-jpg/adhdhin

## Verification owed to the owner

Table of the app engine's output against officially published times for Cairo, Alexandria, Mecca,
Istanbul, London and New York, stating the minute differences honestly.

## Audio, cleared 2026-12-08

The recordings set passed a file-by-file check against the original sources: 127 of 127 files, the
largest duration difference 0.77 s (AAC frame padding). It is safe to bundle. Mono AAC 96 kbps at
-14 LUFS, on disk under /downloads.

The five built-in defaults and their verified sizes:

| Muezzin | Size |
| --- | --- |
| علي بن أحمد ملا | 2.36 MB |
| عبد الباسط عبد الصمد (عادي) | 2.18 MB |
| ناصر القطامي | 1.55 MB |
| مشاري راشد العفاسي | 1.71 MB |
| حمد الدغريري | 2.20 MB |

Total 10.01 MB, about 18 MB installed. Inside the 80 MB ceiling with room to spare.

Audio never enters the public repo, so a CI build from the repo has no audio. The shipping APK gets
it from a private audio repo that the build checks out into `assets/audio/` with a scoped token
before `flutter build`. The public repo stays free of third-party recordings; the workflow needs the
token in a repository secret. Until that is wired, a CI APK is silent, which is honest but not the
shipping build.
