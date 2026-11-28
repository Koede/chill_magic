# Credits and licences

Every asset in this repository is listed here with where it came from and the terms it's under. Add a row whenever you bring in something new, especially anything that requires credit (CC-BY).

## Third-party assets

| Asset | Files | Author | Licence | Source |
| --- | --- | --- | --- | --- |
| Caveat (handwriting font) | `fonts/Caveat-Variable.ttf` | The Caveat Project Authors (Impallari Type) | SIL Open Font License 1.1 (`fonts/OFL-Caveat.txt`) | https://github.com/google/fonts/tree/main/ofl/caveat |
| EB Garamond (book and UI serif) | `fonts/EBGaramond-Variable.ttf`, `fonts/EBGaramond-Italic-Variable.ttf` | The EB Garamond Project Authors (Georg Duffner, Octavio Pardo) | SIL Open Font License 1.1 (`fonts/OFL-EBGaramond.txt`) | https://github.com/google/fonts/tree/main/ofl/ebgaramond |
| IM FELL English (titles, labels) | `fonts/IMFellEnglish-Regular.ttf`, `fonts/IMFellEnglish-Italic.ttf` | Igino Marini | SIL Open Font License 1.1 (`fonts/OFL-IMFellEnglish.txt`) | https://github.com/google/fonts/tree/main/ofl/imfellenglish |

The Open Font License lets you use, embed and ship these fonts in a game, commercial or not. You can't sell the font files on their own, and the licence text must travel with them, which it does here. No credit screen is required, but crediting the designers is good manners.

## Made for this project

These were made by the scripts in `scripts/` from noise, maths and the fonts above. They contain no third-party material, so they're yours to use however you like.

| Asset | Files | Made by |
| --- | --- | --- |
| Sound effects (rain, fire, weather, candles, paper, foley, castle, tea) | `audio/` (list in `audio/MANIFEST.md`) | `scripts/make_sounds.py` |
| Material textures (wood, plaster, slate, textiles, metal) | `textures/` (list in `textures/MANIFEST.md`) | `scripts/make_textures.py` |
| Props (candles, teaware, letter, journal, books, hair pin, pipe set, inkwell) | `props/` (list in `props/MANIFEST.md`) | `scripts/make_props.py` (text drawn with the fonts above) |
| UI paper, text bubble | `ui/` | `scripts/make_ui_textures.py` |
| Runes, wren sigil, tarot frame and suits | `runes/`, `tarot/` | `scripts/make_runes.py` |

## When you add downloaded assets

- **CC0** (Poly Haven, ambientCG, many Freesound sounds): no credit needed, but list them here anyway so you know where they came from.
- **CC-BY** (some Freesound sounds): credit is required. Add the author, title, link and licence here, and put the same line in the game's credits.
- **Fab / Megascans**: Fab Standard License. Fine to ship inside a game, not as loose files. Note the listing URL here.
