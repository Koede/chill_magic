# Interface voice

The voice for every bit of text the player reads outside the story: tutorial, prompts, doors, loading, menus, settings, saves, errors and sound captions. Dialogue with Elenwë and Juniper has its own spec in the design bible. This file covers everything else. The strings themselves live in [`data/ui-text.json`](../data/ui-text.json).

## The voice in one line

A kind friend who has lit the candles for you. Warm, short, a little funny, never clever at the player's expense.

## Rules

1. **Short.** Prompts are under about six words after the verb. Menus are one or two words. Errors are two sentences at most.
2. **Plain words.** "Press E to open the drawer" beats "Interact with the drawer." Say what the button does.
3. **Gentle humour, never sarcasm.** The castle can be a bit grumpy or fond, but the joke is never on the player. No blame in errors: "It wasn't your fault" is the default.
4. **Present tense, second person.** "Tap to light the candle", not "Candle can be lit."
5. **Desktop and phone are written as pairs.** Every interaction has a `desktop` and a `phone` line with the same meaning. Phone copy says *tap*, *drag* or *hold*, never *click* or *press*, and never names a key.
6. **Key names are placeholders in spirit.** The defaults are E (use), Esc (pause), M (map), J (notes), Q (back a page), W A S D (walk). If the player rebinds, the UI should swap in the new key. Do not hard-code a key into a line that could change.
7. **Affectionate, never sexual.** Companion lines (hug, hold hands, sit beside her, spin the bottle) stay sweet and playful. No body-focused wording, no suggestive verbs.
8. **Accessible by default.** Do not rely on colour or sound alone. Every sound that matters has a caption in `sound_captions`, written as `[source, quality]` in square brackets, in the present tense, with no names and no adjectives that only describe pitch or volume where the sound's source is clearer.
9. **Kind errors.** Say what happened in plain terms, say whether the player's progress is safe, and offer one next step.
10. **Loading lines are a joke at most one clause long.** They run while the castle loads, so they should be easy to skip past.

## Placeholders and conventions

| Thing | Convention |
| --- | --- |
| Key prompt | `Press E to ...` (desktop) |
| Touch prompt | `Tap to ...`, `Hold to ...`, `Drag to ...` (phone) |
| Hold | Use "Hold" only for actions that take time, such as lifting, stirring, pulling a rope |
| Sound caption | `[source, quality]`, square brackets, no full stop |
| Door stuck line | One or two sentences, no exclamation marks |
| Settings label | Noun phrase, sentence case, no colon (help text goes under it) |
| Save message | Past tense, reassuring: "Saved. The candles will remember." |
| Memory message | Names who remembers: Elenwë or Juniper, or the journal |

## Naming

- The place is **Wrenhaven Academy**, or "the castle" in everyday lines.
- The companions are **Elenwë** (with the diaeresis) and **Juniper Wren**. Use "Juniper" alone after the first mention.
- Do not name the player. The UI addresses them as "you".

## Things to avoid

- Exclamation marks, except in the single "Almost there" loading line if needed.
- Emoji and symbols in game text.
- Jokes about real people, places or brands.
- Technical jargon in errors ("null", "shader", "exception"). Say "the room didn't load".
- Blame: "you did this", "invalid input". Use "try again" and "nothing is lost yet".
- Winking at adult content. Keep the romance soft, like the design bible asks.

## Samples

- Prompt (desktop): `Press E to light the candle`. Prompt (phone): `Tap to light the candle`.
- Door: `The door is stuck. It sighs and stays shut.`
- Loading: `Warming the kettle`.
- Error: `Couldn't save just now. Nothing is lost yet. Try again?`
- Caption: `[Rain on the roof, heavy, drumming]`.

## What is in the data file

- `tutorial`: first-run steps for desktop and phone. Seven steps on desktop, six on phone.
- `interactions`: 150 common prompts, each with `id`, `desktop` and `phone`.
- `doors`: 30 "stuck" lines.
- `loading`: 60 loading lines.
- `pause`, `settings`, `save`, `errors`: menu and message copy.
- `sound_captions`: 80 captions.

When a new string is added, check it against the rules above, keep the `desktop`/`phone` pair in step, and keep ids in `snake_case`.
