# Licenses and notices

Meiri Hanzi application code is Copyright 2026 veeso.dev di Christian
Visintin and is licensed under the [Elastic License 2.0](LICENSE).
Application code covers the Swift sources, project files, tools, workflows,
documentation and the website's HTML, CSS and JavaScript.

Bundled content listed below is not application code. Each item keeps the
terms shown here, and the Elastic License 2.0 does not change them.

## Bundled content

### Stroke outlines

- Files: [app outlines][outlines] and [website samples][samples].
- Source: `graphics.txt` from [Make Me a Hanzi][mmah] at revision
  [`bddc96d`][revision], derived from fonts by Arphic Technology.
- Terms: Copyright (C) 1999 Arphic Technology Co., Ltd. Redistributable
  under the [Arphic Public License][apl], included unmodified in the app
  and on the website.
- Changes: Meiri Hanzi selected the lesson characters and indexed the data by
  character. The app retains both outlines and medians; only the website
  samples omit medians. Each modified file carries a dated description of
  these changes.

### Lesson readings and meanings

- File: [lesson catalog][lessons].
- Source: written for Meiri Hanzi. They do not come from the Make Me a
  Hanzi `dictionary.txt`, which is LGPL-3.0-or-later and is not bundled.
- Terms: Copyright 2026 veeso.dev di Christian Visintin, under the Elastic
  License 2.0.

### Name and artwork

- Files: the logo, logotype, app icon, favicon, touch icon and social
  preview in `site/assets` and the app's asset catalog.
- Source: supplied by the project owner. The social preview is a capture of
  the website.
- Terms: Copyright 2026 veeso.dev di Christian Visintin. All rights
  reserved. The Elastic License 2.0 grants no rights to the Meiri Hanzi
  name or artwork.

### Hero landscape

- File: `site/assets/mountains.webp`, used only on the website.
- Source: generated with an AI image tool by the project owner for Meiri
  Hanzi.
- Terms: the owner has cleared it for use. The Elastic License 2.0 does not
  cover it.

### Speech

The app uses the iOS speech synthesizer and the website uses the browser's
speech service. Neither bundles voices or recordings.

## Stroke data downloads

The modified outlines stay freely available with their license:

- [App outlines][outlines] and the [Arphic Public License][apl] in this
  repository.
- [Website samples][site-samples] and the
  [Arphic Public License][site-apl] on the website.
- In the app, open **Licenses** and choose **Share data and license**.

Run `just strokes` to rebuild both files from the pinned source. Update the
dated description in `tools/strokes.py` when the selection or the transform
changes.

## App Store distribution

The owner approved shipping the Arphic-licensed outlines on the App Store.
Commercial use is allowed, and the license's copyleft covers the outlines,
not the app's own code. Section 5 forbids further restrictions on
recipients, which may clash with App Store usage rules and DRM. Apple's
standard license makes an exception where open source component licenses
require otherwise. Apple has not confirmed compatibility, so this remains a
residual risk.

Keep these precautions for every release:

- Bundle the outlines as a separate file with the unmodified license.
- Show the license and the data export in the app's Licenses sheet.
- State that the App Store terms do not restrict the outlines.
- Tag each release so the exact outlines it ships stay downloadable from
  this repository without DRM.

Record the source, changes and reuse terms of any new content in this file
before bundling it. This covers HSK lists, dictionaries, example sentences,
recordings and graphics. The Make Me a Hanzi `dictionary.txt` is
LGPL-3.0-or-later and needs its own review before any import.

[apl]: ios/App/ARPHICPL.TXT
[lessons]: ios/Shared/lessons.json
[mmah]: https://github.com/skishore/makemeahanzi
[outlines]: ios/App/strokes.json
[revision]: https://github.com/skishore/makemeahanzi/tree/bddc96d41bef78427ed0e034e9f7e31d71fd1b92
[samples]: site/assets/samples.json
[site-apl]: https://meiri-hanzi.veeso.dev/assets/ARPHICPL.TXT
[site-samples]: https://meiri-hanzi.veeso.dev/assets/samples.json
