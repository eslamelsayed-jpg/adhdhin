# The six audio files kept in this repository

Everything else the app sounds - the adhan voices, the sunrise sound, the
qiyam verse - is fetched at build time and never committed. These six are the
exception, and this note is why.

All six are derivatives. There is no URL in the world that serves the file as
it ships: each was cut, repaired or re-encoded from a longer recording, so the
file itself is the only copy of the thing the app plays. That is the test for
what belongs here. If a recording can be fetched as published, it is fetched.

The owner has taken responsibility for the rights to the recordings the app
sounds. Nothing here is redistributed as a standalone library; it is bundled
into the application he asked for.

## The du'a

`dua-sharawi.mp3` - the du'a after the adhan, recited by الشيخ محمد متولي
الشعراوي. 68.48 s, mono, 44.1 kHz, 192 kbps.

The source ran about 3 dB over full scale and carried 6,852 clipped samples.
Every clipped run was reconstructed from the good samples either side, and the
level was brought down. That repair is why the file exists in this form and why
it cannot be fetched.

## The five iqama calls

Each was cut from a longer recording of the same prayer's adhan followed by its
iqama. The cut boundaries were chosen at the silence after the adhan's closing
«لا إله إلا الله», before the first syllable of the iqama, and verified by
measuring the source waveform. They are not re-derived at build time: a
boundary that decides whether an alert begins mid-takbir is a decision, not a
build step.

| file | length | source |
| --- | --- | --- |
| `iqama-fajr.mp3` | 43.24 s | archive.org `IqamaMakkahFajr3111434SheikhAhmadBasnawi` - Iqama, Makkah Fajr [3-11-1434], Sheikh Ahmad Basnawi |
| `iqama-dhuhr.mp3` | 50.50 s | archive.org `MakkahDuhurAdhanIqamah26thAug2013` - Makkah Dhuhr Adhan & Iqamah, 26 Aug 2013 |
| `iqama-asr.mp3` | 37.65 s | archive.org `2913MakkahAsrAdhanIqamahSheikhEsamAliKhan` - 2-9-13 Makkah Asr Adhan & Iqamah, Sheikh Esam Ali Khan |
| `iqama-maghrib.mp3` | 34.40 s | archive.org `adhaniqamah25081433omarsunbul` - Adhan & Iqamah, 25-08-1433, Omar Sunbul. A phone capture; the weakest of the five, known and accepted, replaceable later without a code change. |
| `iqama-isha.mp3` | 44.89 s | archive.org `IqamaMakkahIsha1111434SheikhFaroukHadrawi` - Iqama, Makkah Isha [1-11-1434], Sheikh Farouk Hadrawi |
