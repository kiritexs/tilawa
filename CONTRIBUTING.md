# Contributing

Thank you for wanting to help. Tilawa is source-available under the
[Tilawa Source-Available License](LICENSE), so contributions work a little
differently from an open-source project. Please read Section 4 of the
licence before sending anything: by contributing, you assign your
contribution to the author.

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

## Please ask first

Code changes: open an issue describing the change before writing it, so
we can agree on whether and how it fits. Unrequested code pull requests
may be closed.

## Not accepted

- Recordings or any audio file.
- Fonts or other files under someone else's licence.
- Changes that move the app away from showing the Qur'an exactly as
  received from quran.com.
