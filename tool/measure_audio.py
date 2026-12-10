#!/usr/bin/env python3
"""Measure the bundled audio and put it where Android can sound it.

Two jobs, both after the audio is fetched and before `flutter build`:

1. Every bundled file gets its true length written to assets/data/durations.json.
   The app needs it to start the du'a after the adhan has finished rather than
   on top of it, and the length of the file that will actually play is the only
   honest number for that.

2. The files Android has to play from a notification are written into res/raw
   under the names the app asks for: one `adhan_<id>.ogg` per bundled voice,
   `dua.mp3` for the du'a, `iqama_<id>.mp3` per iqama voice, `sunrise_<id>.ogg`
   for the sunrise sounds. A notification can only sound a resource inside the
   APK, and a resource the build never names is one the shrinker will drop,
   which is why res/raw/keep.xml names them too.

The voices are re-encoded here, on the real files, because the source
recordings are 128-322 kbps - far more than a phone speaker can tell apart -
and the package has a size the owner set. The six files that were repaired or
cut for this app (the du'a and the five iqamas) are copied byte for byte at
their original quality: those are recordings the owner has heard, and a
re-encode would only make them worse. Everything else becomes Opus at the
bitrate that is transparent for speech on a phone speaker, mono 64k or stereo
96k depending on the source, keeping the source's channel count.

Every encoded file is checked before the build uses it: it decodes, and its
length matches the source's to within a second.
"""
import json
import os
import shutil
import subprocess
import sys

AUDIO = 'assets/audio'
RAW = 'android/app/src/main/res/raw'
DURATIONS = 'assets/data/durations.json'

# Transparent for speech and adhan on a phone speaker, and where the quality
# stops improving audibly for these sources. Stereo keeps both channels: folding
# a stereo recording to mono is a change the owner would hear, not a saving.
OPUS_MONO_KBPS = 64
OPUS_STEREO_KBPS = 96

# Four minutes of birds behind a notification is the least defensible file in
# the package: it is trimmed to two minutes with a fade, at a low bitrate that
# ambient sound carries well.
SUNRISE_SECONDS = 120
SUNRISE_KBPS = 48

# Copied as they are, at the quality the owner approved by ear.
UNTOUCHED = {
    'dua-sharawi', 'iqama-fajr', 'iqama-dhuhr', 'iqama-asr',
    'iqama-maghrib', 'iqama-isha',
}


def probe(path):
    """(seconds, channels) of a file's first audio stream, or (None, None)."""
    out = subprocess.run(
        ['ffprobe', '-v', 'error', '-select_streams', 'a:0',
         '-show_entries', 'stream=channels:format=duration', '-of', 'json', path],
        capture_output=True, text=True,
    ).stdout
    try:
        data = json.loads(out)
        channels = int(data['streams'][0]['channels'])
        seconds = int(round(float(data['format']['duration'])))
        return seconds, channels
    except (ValueError, KeyError, IndexError):
        return None, None


def encode(src, dst, kbps, channels, seconds=None, fade=None):
    cmd = ['ffmpeg', '-v', 'error', '-y', '-i', src, '-vn', '-map', '0:a:0']
    if seconds:
        cmd += ['-t', str(seconds)]
    cmd += ['-c:a', 'libopus', '-b:a', f'{kbps}k', '-vbr', 'on',
            '-application', 'audio', '-ac', str(channels)]
    if fade and seconds:
        cmd += ['-af', f'afade=t=out:st={seconds - fade}:d={fade}']
    cmd += [dst]
    subprocess.run(cmd, check=True, capture_output=True, text=True)


def decodes(path):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'null', '-'],
                       capture_output=True, text=True)
    return r.returncode == 0 and not r.stderr.strip()


def main():
    if shutil.which('ffprobe') is None or shutil.which('ffmpeg') is None:
        print('ffprobe/ffmpeg are not installed: the measurement cannot run, '
              'and a build without them would ship the wrong durations.',
              file=sys.stderr)
        return 2
    os.makedirs(RAW, exist_ok=True)
    # Anything left from an earlier run would ship beside the new files: a build
    # that changed format would carry both copies, which is the exact waste this
    # step exists to avoid.
    for stale in os.listdir(RAW):
        if stale.endswith(('.mp3', '.ogg')):
            os.remove(os.path.join(RAW, stale))
    files = sorted(f for f in os.listdir(AUDIO) if f.endswith('.mp3'))
    durations = {}
    rows = []
    problems = []
    for name in files:
        src = os.path.join(AUDIO, name)
        voice_id = name[:-4]
        src_secs, channels = probe(src)
        src_bytes = os.path.getsize(src)

        if voice_id == 'dua-sharawi':
            out_name, keep = 'dua.mp3', True
        elif voice_id.startswith('iqama-'):
            out_name, keep = voice_id.replace('-', '_') + '.mp3', True
        elif voice_id.startswith('sunrise-'):
            out_name, keep = voice_id.replace('-', '_') + '.ogg', False
        elif voice_id.startswith('qiyam-'):
            # Small already, and the one recording with no notification behind
            # it: copied as it is, so it needs no re-encode.
            out_name, keep = voice_id.replace('-', '_') + '.mp3', True
        else:
            out_name, keep = 'adhan_' + voice_id.replace('-', '_') + '.ogg', False

        dst = os.path.join(RAW, out_name)
        if keep or voice_id in UNTOUCHED:
            shutil.copyfile(src, dst)
            kbps = 'source'
        else:
            ch = channels or 1
            mono = ch < 2
            if voice_id.startswith('sunrise-'):
                kbps = SUNRISE_KBPS
                encode(src, dst, kbps, 1, seconds=SUNRISE_SECONDS, fade=3)
            else:
                kbps = OPUS_MONO_KBPS if mono else OPUS_STEREO_KBPS
                encode(src, dst, kbps, ch)
            if not decodes(dst):
                problems.append(f'{out_name} does not decode')

        out_secs, _ = probe(dst)
        if src_secs and out_secs and abs(out_secs - src_secs) > 1 and voice_id not in UNTOUCHED:
            if not voice_id.startswith('sunrise-'):
                problems.append(f'{out_name}: {out_secs}s against {src_secs}s at source')

        # The app schedules the du'a against the length of the file that will
        # actually play, so the shipped length is the one recorded.
        if out_secs:
            durations[voice_id] = out_secs
        rows.append((voice_id, src_bytes, os.path.getsize(dst), kbps, out_secs))

    # The fallback sound: a prayer whose chosen voice is still online has no
    # file inside the APK, so the alarm sounds this one rather than nothing.
    fallback = os.path.join(RAW, 'adhan_makkah_haram.ogg')
    if os.path.exists(fallback):
        shutil.copyfile(fallback, os.path.join(RAW, 'adhan.ogg'))

    with open(DURATIONS, 'w', encoding='utf-8') as fh:
        json.dump(durations, fh, ensure_ascii=False, indent=1, sort_keys=True)

    src_total = sum(r[1] for r in rows)
    out_total = sum(r[2] for r in rows)
    print(f'{len(durations)} files measured, {len(rows)} placed in res/raw')
    for voice_id, sb, ob, kbps, secs in rows:
        print(f'  {voice_id:22} {sb/1048576:6.2f} MB -> {ob/1048576:6.2f} MB  '
              f'{str(kbps):>6}  {secs}s')
    print(f'source {src_total/1048576:.1f} MB -> shipped {out_total/1048576:.1f} MB')
    raw = sorted(os.listdir(RAW))
    print(f'res/raw: {len(raw)} entries')
    for name in raw:
        print('  ' + name)
    if not os.path.exists(os.path.join(RAW, 'dua.mp3')):
        print('WARNING: no du\'a recording was fetched, so the du\'a has no sound')
    if not any(n.startswith('iqama_') for n in raw):
        print('WARNING: no iqama recording was fetched, so the iqama has no sound')
    for p in problems:
        print('PROBLEM: ' + p, file=sys.stderr)
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main())
