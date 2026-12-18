# Meiri Hanzi implementation spec

## Goal and scope

Give an iPhone user one useful simplified Chinese character each day with
minimal effort. The app is free. The first release is English-language,
with Mandarin readings and speech. All lesson content must work offline
with an installed Mandarin voice. Keep the widget readable at a glance.

The current checkout is a working starter build. Read the
[open issues][issues] for follow-up work. Each session should pick one
outcome, check the existing behavior and record any change to the decisions
below alongside its tests.

## Daily selection

Use the local Gregorian calendar even when the device displays a different
calendar. Compute the signed number of calendar days since January 1, 2026
in that time zone. Use positive modulo by the lesson count to index the
ordered array in `ios/Shared/lessons.json`. Day zero is 想. This works
before the epoch and across daylight saving changes.

Everyone with the same deck version and local date gets the same character.
There is no installation seed, account, streak or stored browsing history.
History is a rolling window of 30 dates from today through 29 days ago.
The first launch already has 30 entries. The initial cycle lasts 120 days.

The order and length of this file are part of the schedule. Correct
wording in place. Before expanding or reordering the deck, define a
cutover date and preserve the previous schedule for dates before it.
Test an update with an archive spanning that date. A simple append changes
the divisor and can silently rewrite previous days.

## Screens and widget

### Today and History

- `ios/App/MeiriHanziApp.swift` owns the two tabs and navigation state.
  Refresh when active and on significant time changes. Drop a selected
  date only when it leaves the window.
- Today and a tapped History row both use `ios/App/LessonView.swift`.
  Verify the date, complete character, pinyin, two glosses, Mandarin
  audio and identical writing controls on both routes.
- Start with the completed outline. Play starts over at stroke one or
  resumes a paused step. Previous and Next pause playback. The completed
  character has no highlighted stroke. Stop speech and playback on exit.
- Text to speech uses the selected character with a zh-CN system voice.
  A missing voice should lead to a useful explanation. A single isolated
  character can have multiple readings. Compare the spoken sound to the
  selected reading on device before accepting each lesson.
- The information button shows data credits, license text and an export
  of the outlines with their license.

### Lock Screen

- `ios/Widget/DailyWidget.swift` supports WidgetKit's accessory rectangular
  family below the clock. Stack the bold character, regular pinyin and
  secondary English glosses. The system controls tint and contrast.
- Bundle `ios/Shared` in both targets. Keep the diagrams in the app target.
  The widget supplies today and seven future local midnights. Request a
  new timeline at the end. WidgetKit controls the actual refresh time.
- Tapping the widget opens `meirihanzi://today`. Dismiss credits and
  reset History navigation. Verify cold launch and an already open app.
- A simulator smoke test can use the following command after installation.

```sh
xcrun simctl openurl booted meirihanzi://today
```

## Data and distribution

[Make Me a Hanzi][source] has over 9,000 simplified and traditional
characters with PRC stroke order. Its dictionary can have missing definitions
or readings. The documented records lack HSK levels. This version uses a
curated list of everyday characters instead of assigning speculative levels.
An HSK option would require a separately sourced and licensed mapping,
a named exam version and a decision about history after a level change.

The [upstream terms][terms] separate two datasets.

- `dictionary.txt` is LGPL-3.0-or-later. We do not import it. The readings
  and glosses in the app are independently written. Review the license and
  distribution requirements again before using that dictionary.
- `graphics.txt` comes from Arphic fonts. Preserve the unmodified
  [Arphic Public License][apl] in the app and website. Keep the modified
  outlines freely available under that license, with a prominent dated
  description in each modified file. Retain the public downloads for
  [app outlines][outlines] and [web samples][samples]. Review any store
  terms that could restrict redistribution before submitting a release.

### Regeneration

1. Edit the UTF-8 lesson array. Each entry has one unique character,
   tone-marked pinyin and exactly two short English glosses for that reading.
   Keep the first three web examples and their fallback text consistent.
2. Run `just strokes`. The importer checks SHA-256 against a fixed upstream
   revision before selecting matching characters, dropping medians and
   writing bundled JSON. For an offline rebuild, pass the local upstream
   file to `python3 tools/strokes.py /path/to/graphics.txt`.
3. If the selection or transform changes, update the dated notice in
   `tools/strokes.py`. When upgrading upstream, verify the revision, hash,
   license and command set again. Commit the generated resources.
4. Run `just check`. The tests cover the schedule, time zones, completeness
   and path parsing. Compare one simple and one complex character visually
   with the source. Check the site's interactive demo.

`StrokeBook.swift` parses absolute M, L, Q, C and Z commands. Coordinates
use a 1024-unit square. Convert each source point to (x, 900 − y) before
scaling. Render each stroke in source order. A bad outline must fall back
to readable text. Missing lesson data falls back to 想. The tests must catch
either condition before shipping.

## Development and release

- See the [README](../README.md) for tooling. Use the existing Xcode project
  and shared scheme. Edit `ios/project.yml` for target settings and run
  `just project` with XcodeGen 2.49.1. Commit the generated project and
  property lists. The minimum target is iOS 17 on iPhone.
- Verify device signing for `dev.veeso.meirihanzi` and its `.widget`
  extension. Check the widget on real Lock Screens, including long glosses,
  dark and light wallpapers, time-zone changes and the next day.
- Check VoiceOver order, large text, contrast, reduced motion and smaller
  screens on both lesson routes. Check Mandarin playback in airplane mode
  and with no voice installed. Simulator tests cannot certify these cases.
- The supplied sources were `~/Downloads/logo.png` (1024 square) and
  `~/Downloads/logotype.png` (1024 by 256). Use the copies in `site/assets`
  for future work. Keep the app icon identical to the square logo. Update
  the favicon, touch icon and social card when branding changes. The accent
  color is BiangBiang red, `#de2910`. Keep the website marked coming soon
  until there is a real App Store URL.
- Serve [the website][site] from GitHub Pages using Actions. The DNS CNAME
  target is `veeso-dev.github.io`. Keep the Pages domain, `site/CNAME`,
  canonical links, social metadata, structured data and sitemap aligned.
  Verify HTTPS and both pages after publishing.
- Update the privacy statement if data handling changes. Check attribution
  and distribution rights before release. No app source license has been
  chosen. A free download does not set the code license.

[issues]: https://github.com/veeso-dev/meiri-hanzi/issues
[source]: https://github.com/skishore/makemeahanzi
[terms]: https://github.com/skishore/makemeahanzi/blob/master/COPYING
[apl]: ../ios/App/ARPHICPL.TXT
[outlines]: ../ios/App/strokes.json
[samples]: ../site/assets/samples.json
[site]: https://meiri-hanzi.veeso.dev/
