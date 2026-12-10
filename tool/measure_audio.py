#!/usr/bin/env python3
"""Measure the bundled audio and put it where Android can sound it.

Two jobs, both after the audio is fetched and before `flutter build`:

1. Every bundled file gets its true length written to assets/data/durations.json.
   The app needs it to start the du'a after the adhan has finished rather than
   on top of it, and the length of the file that will actually play is the only
   honest number for that.

2. The files Android has to play from a notification are copied into res/raw
   under the names the app asks for: one `adhan_<id>.mp3` per bundled voice,
   `dua.mp3` for the du'a, and `iqama_<id>.mp3` per iqama voice. A notification
   can only sound a resource inside the APK, and a resource the build never
   names is one the shrinker will drop, which is why res/raw/keep.xml names
   them too.
"""
import json
import os
import shutil
import subprocess
import sys

AUDIO = 'assets/audio'
RAW = 'android/app/src/main/res/raw'
DURATIONS = 'assets/data/durations.json'


def seconds(path):
    out = subprocess.run(
        ['ffprobe', '-v', 'error', '-show_entries', 'format=duration',
         '-of', 'csv=p=0', path],
        capture_output=True, text=True,
    ).stdout.strip()
    try:
        return int(round(float(out)))
    except ValueError:
        return None


def main():
    if shutil.which('ffprobe') is None:
        print('ffprobe is not installed: the measurement cannot run, and a '
              'build without it would ship the wrong durations.', file=sys.stderr)
        return 2
    os.makedirs(RAW, exist_ok=True)
    files = sorted(f for f in os.listdir(AUDIO) if f.endswith('.mp3'))
    durations = {}
    rows = []
    for name in files:
        path = os.path.join(AUDIO, name)
        voice_id = name[:-4]
        secs = seconds(path)
        if secs:
            durations[voice_id] = secs
        rows.append((voice_id, os.path.getsize(path), secs))

        if voice_id == 'dua-sharawi':
            shutil.copyfile(path, os.path.join(RAW, 'dua.mp3'))
        elif voice_id.startswith('iqama-'):
            shutil.copyfile(path, os.path.join(RAW, voice_id.replace('-', '_') + '.mp3'))
        elif voice_id.startswith('sunrise-'):
            shutil.copyfile(path, os.path.join(RAW, voice_id.replace('-', '_') + '.mp3'))
        elif voice_id.startswith('qiyam-'):
            continue
        else:
            shutil.copyfile(path, os.path.join(RAW, 'adhan_' + voice_id.replace('-', '_') + '.mp3'))

    # The fallback sound: a prayer whose chosen voice is still online has no
    # file inside the APK, so the alarm sounds this one rather than nothing.
    fallback = os.path.join(AUDIO, 'makkah-haram.mp3')
    if os.path.exists(fallback):
        shutil.copyfile(fallback, os.path.join(RAW, 'adhan.mp3'))

    with open(DURATIONS, 'w', encoding='utf-8') as fh:
        json.dump(durations, fh, ensure_ascii=False, indent=1, sort_keys=True)

    print(f'{len(durations)} files measured, {len(files)} audio files bundled')
    for voice_id, size, secs in rows:
        print(f'  {voice_id:22} {size/1048576:6.2f} MB  {secs}s')
    raw = sorted(os.listdir(RAW))
    print(f'res/raw: {len(raw)} entries')
    for name in raw:
        print('  ' + name)
    if not os.path.exists(os.path.join(RAW, 'dua.mp3')):
        print('WARNING: no du\'a recording was fetched, so the du\'a has no sound')
    if not any(n.startswith('iqama_') for n in raw):
        print('WARNING: no iqama recording was fetched, so the iqama has no sound')
    return 0


if __name__ == '__main__':
    sys.exit(main())
