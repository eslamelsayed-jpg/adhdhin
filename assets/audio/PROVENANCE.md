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
| `iqama-maghrib.mp3` | 48.60 s | archive.org `EqamahAlmaghreb29-10-1430` - https://archive.org/details/EqamahAlmaghreb29-10-1430 - whose own title is «eqamah almaghreb 29-10-1430.». The item's one audio file is 50.08 s, stereo, 128 kbps; this file is that recording trimmed 0.60 s from the start and 1.48 s from the end and re-encoded mono 192 kbps. Verified by correlating the two waveforms at 8 kHz: the match is exact (normalized correlation 1.0000) at that 0.60 s offset, so this is that recording and not another. The item names neither a mosque nor a muezzin, so neither is named here, and the app names none for Maghrib. It replaces a phone capture that was the weakest of the five. |
| `iqama-isha.mp3` | 44.89 s | archive.org `IqamaMakkahIsha1111434SheikhFaroukHadrawi` - Iqama, Makkah Isha [1-11-1434], Sheikh Farouk Hadrawi |

## What the build does to the audio, and what it does not

The voice recordings are re-encoded at build time, by `tool/measure_audio.py`,
from whatever the fetch step downloaded: Opus at 64 kbps mono or 96 kbps
stereo, keeping the source's channel count. The sources run 128-322 kbps, far
more than a phone speaker can tell apart, and the package has a size the owner
set; this is where that size is won. Each encoded file is checked before the
build uses it: it decodes, and its length matches the source's to within a
second. The sunrise sound is trimmed to two minutes with a fade for the same
reason.

The six files above are copied byte for byte. They are recordings the owner has
heard, and a re-encode would only make them worse: the du'a and the iqamas are
placed in `res/raw` exactly as they are committed here.

The recordings ship once. A notification can only sound a resource inside the
APK, so they live in `res/raw`; the app plays those same resources through
`lib/data/raw_audio.dart` instead of carrying a second copy in Flutter's asset
bundle, which was 81 MiB of a 189 MiB package.
