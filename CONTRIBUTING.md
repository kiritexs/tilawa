# Contributing

Thank you for wanting to help. Tilawa is source-available under the
[Tilawa Source-Available License](LICENSE), so contributions work a little
differently from an open-source project. Please read Section 4 of the
licence before sending anything: you keep the copyright in your
contribution and give the author a permanent licence to use it in
Tilawa, under any terms the author chooses. Every accepted contribution
is credited to you, under the name or handle you choose (at least in the
commit history).

## Welcome

### Bug reports and ideas

Open an issue. Please include:
- the reciter;
- the surah and verse;
- what you saw, and what you expected.

For a sync problem, also give:
- the moment in the recording (for example "2:41 at 3:05");
- whether the screen showed "word by word", "verse timed" or "audio only".

### Word timings for a reciter

If you've timed a reciter with the [STT tool](tool/stt/README.md):

1. **Listen through each surah** in Tilawa with your timings. Check that
   the lit word follows the voice, especially at:
   - the opening (basmala, isti'adha);
   - long verses;
   - the opening letters (الم, etc.).
2. **Open a pull request** that adds:
   - your files as `assets/timings/<reciterId>/<surah:03>.json`, unchanged
     from what `align.py` wrote;
   - for a new reciter, one line `- assets/timings/<reciterId>/` under
     `assets:` in `pubspec.yaml`.
3. **In the pull request, write:**
   - which surahs you checked by ear;
   - anything that sounded off.

Only timings made with `tool/stt` can be accepted. Don't copy timings from
other apps or websites: they belong to their makers.

### Code changes

Pull requests from your fork are welcome, and preferred over keeping
changes only in a fork. For a larger change, open an issue describing it
first, so we can agree on whether and how it fits.

### Forks

You may fork Tilawa and change your fork. Under Section 2 of the
[licence](LICENSE), the fork must stay public, keep the licence and its
notices unchanged, say clearly that it is a fork of Tilawa by Kiritex,
and be used only non-commercially; it must not be distributed elsewhere
as source, builds or installers.

## Not accepted

- Recordings or any audio file.
- Fonts or other files under someone else's licence.
- Changes that move the app away from showing the Qur'an exactly as
  received from quran.com.
