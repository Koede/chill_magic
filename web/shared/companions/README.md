# Companion content pack (work in progress)

Data-only lines for the bedroom companions. Nothing in `web/bedroom` is changed.

- `elenwe.json`: Elenwë (calm, warm, wry, scholarly). About 550 lines.
- `juniper.json`: Juniper Wren (bright, playful, caring). About 550 lines, including 30 tea fortunes.

Line format: a string, or `{ "t": text, "min": hearts, "max": hearts, "cue": vocal cue }`, hearts 0 to 5.
Placeholders: `{you}`, `{pet}`, `{other}`, `{said}`, `{t}`, same as the bedroom page's `fill()`.
`bottle.*` keys match the bedroom's existing `BL` keys, so they can be concatenated onto those pools.

Choices made: Elenwë's top pet name is the Wrennic word "lumenna" (my light) in place of "meleth",
so the in-world language stays original. Fortune entries use the bedroom's `{ n, g, f, s, flirt, out }` shape.

Still to do: `duo.json` (two-voice banter, shared greetings, new spin-the-bottle dares),
`memory.json` (topics the player mentions, with an acknowledgement and a next-visit callback per girl),
and a small checker script.
