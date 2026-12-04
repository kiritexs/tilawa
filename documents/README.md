# Tilawa docs

| Doc | What it answers |
|---|---|
| [architecture/00-brief.md](architecture/00-brief.md) | What the owner asked for, in order |
| [architecture/01-architecture.md](architecture/01-architecture.md) | Layers, rules, where code goes, key decisions |
| [timing/01-how-timing-works.md](timing/01-how-timing-works.md) | Where every recitation's timings come from, today |
| [timing/02-word-timings-by-stt.md](timing/02-word-timings-by-stt.md) | The speech-model tool that times untimed reciters (Fatih) |
| [timing/03-research-log.md](timing/03-research-log.md) | Everything measured and tried, including what failed |
| [../tool/stt/README.md](../tool/stt/README.md) | **How to time a reciter yourself** (setup, run, options) |
| [ui/01-ui.md](ui/01-ui.md) | Themes, fonts, layout, verse context, floating lyrics |
| [ui/02-features.md](ui/02-features.md) | Memorisation, sleep timer, translation, Arabic interface, start with Windows, installer, media keys |
| [fonts/01-huda-font-plan.md](fonts/01-huda-font-plan.md) | Why marks and waqf collided, how it was fixed (King Fahd text, the edited Tilawa Hafs font), and the font lab |
| [setup.md](setup.md) | **Every setup in one place:** tools, running from source, building the installers (Windows, macOS, Linux), macOS signing, installing |
| [update-tests.md](update-tests.md) | Updating a real install to a test build: the local server, what was tested on Windows, the checks on Linux and macOS |
| [platforms.md](platforms.md) | Windows, macOS, Linux: what works where and what differs |
| [performance.md](performance.md) | Performance: what was measured, how, and what the code draws every frame |
| [roadmap.md](roadmap.md) | What's left before launch |
| [archive/pause-sync/](archive/pause-sync/) | Removed pause-based sync code, kept as `.txt` |

The layer rules are checked by `test/architecture_test.dart`; run
`flutter test` before committing.
