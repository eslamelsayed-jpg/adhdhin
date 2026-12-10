# The one audio file kept in this repository

Everything else the app sounds is fetched at build time and never committed.
This file is the exception, and this note is why.

## dua-sharawi.mp3

The du'a after the adhan, recited by الشيخ محمد متولي الشعراوي.

- Length 68.48 s, mono, 44.1 kHz, 192 kbps.
- Derived from a 68 second recording of his post-adhan du'a that was not
  published as a clean file: the original ran about 3 dB over full scale and
  carried 6,852 clipped samples. Every clipped run was reconstructed from the
  good samples either side, and the level was brought down.
- Because it is a repair, no URL exists for the result. It is committed so the
  build has it, and so the repair travels with the app that uses it.

The owner has taken responsibility for the rights to the recordings the app
sounds. Nothing here is redistributed as a standalone library; it is bundled
into the application he asked for.
