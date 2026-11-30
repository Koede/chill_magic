# Wrenhaven residents: NPC dialogue data

24 people (and ghosts, portraits and visitors) who live in, pass through, or haunt Wrenhaven Academy, besides Elenwë and Juniper Wren. Each character has one JSON file here, with a name, a look, a voice, and 36 short lines sorted by situation.

Tone: cozy, funny, warm, a little mysterious. Nothing sexual, nothing cruel, no real copyrighted characters. Every student is an adult (18 or older). They are friends, never romance targets.

## Who is here

Design bible section 8 says only a handful of people still live at Wrenhaven. So most of this cast are **visitors and seasonal folk**: village workers who come up the path, a returning alumna, a few students who are at the school for a term, and the founders' portraits and ghosts. The four people the bible already names (Fenwright, Hesketh, Reed, Wynn) are included with their bible roles.

| id | Name | Kind | Where |
| --- | --- | --- | --- |
| fenwright | Headmaster Aldous Fenwright | staff | Headmaster's Office, library afternoons |
| hesketh | Mother Hesketh | staff | Kitchen and pantry |
| reed | Tobiah Reed | staff | Greenhouse and garden |
| wynn | Wynn | ghost | Dungeon Archive, courtyard fountain on foggy nights |
| tolliver | Bram Tolliver | staff | Caretaker, all over the castle |
| lindqvist | Greta Lindqvist | visitor | Laundry, Tuesdays up the path |
| pike | Oswin Pike | staff | Night lamps and cliff path |
| abernathy | Ruth Abernathy | visitor | Post, by bicycle |
| holm | Iver Holm | visitor | Supply boat, the cove |
| vane | Matron Perpetua Vane | staff | Infirmary |
| ambrose | Lark Ambrose | staff | Bell tower and clock |
| halloway | Eustace Halloway | portrait | Entrance Hall, founders' portrait |
| sandoval | Priya Sandoval | student | Charms and Divination Classroom |
| ashworth | Tam Ashworth | student | Herbology and Alchemy Classroom |
| moreau | Felix Moreau | student | Observatory |
| brandt | Hollis Brandt | student | Potion Lab |
| ross | Dagny Ross | student | Anywhere she shouldn't be |
| park | Rowan Park | student | Library, window seats |
| maren | Maren Ashby | staff | The Lantern Bath, linen press |
| crane | Ottilie Crane | student | Baths and the gallery corridor |
| penhallow | Jory Penhallow | visitor | The cove and the crab pots |
| quist | Amara Quist | visitor | Bindery, autumn only |
| thorne | Mabel Thorne | alumna | Observatory, autumn |
| vale | Dr. Idris Vale | visitor | Garden, moth sprites |
| osei | Wendell Osei | visitor | Greenhouse glass |
| pip | Pip | familiar | Elenwë's cat. Everywhere: kitchen range, your bed, servants' stair |
| bartleby | Bartleby | familiar | The headmaster's barn owl. Office perch by day, observatory at night |

Familiars do not speak in words. Their lines are short captions of what they do, written in the same third-person voice, with no brackets.

## File schema

One file per character: `<id>.json`, UTF-8, pretty-printed.

```json
{
  "schema_version": 1,
  "id": "hesketh",
  "name": "Mother Hesketh",
  "role": "Cook",
  "kind": "staff",
  "where": "Kitchen and pantry, dawn to evening",
  "age": "sixties",
  "look": "Broad and rosy, flour to the elbows, a red shawl over a striped apron.",
  "personality": "Bustling, warm, bossy about eating, generous with seconds.",
  "voice_quirks": ["Says 'you'll eat that' as a greeting", "Hums sea shanties under her breath"],
  "lines": [
    {
      "id": "hesketh_greeting_morning_01",
      "situation": "greeting_morning",
      "text": "Up with the gulls, are we? Sit. Eggs are on."
    }
  ]
}
```

### Top-level fields

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `schema_version` | integer | yes | Always `1` for now |
| `id` | string | yes | Lowercase slug. Same as the file name without `.json` |
| `name` | string | yes | Full display name |
| `role` | string | yes | Short job or role |
| `kind` | string | yes | One of `staff`, `student`, `visitor`, `alumna`, `ghost`, `portrait`, `familiar` |
| `where` | string | yes | Where you usually find them, in plain words |
| `age` | string | no | Plain words, such as `"17"` or `"sixties"` |
| `look` | string | yes | One line |
| `personality` | string | yes | One or two lines |
| `voice_quirks` | array of strings | yes | Two to four speech habits, used when writing new lines |
| `lines` | array of objects | yes | Exactly 36 lines (see below) |

### Line fields

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `id` | string | yes | `<character id>_<situation>_<NN>`, for example `wynn_rainy_night_03`. Unique across all files |
| `situation` | string | yes | One of the ten situations below |
| `text` | string | yes | What the character says. Plain text, no stage directions in brackets |

### Situations and counts

Every character has exactly this many lines per situation. That makes 36 in total.

| Situation | Count | When the game uses it |
| --- | --- | --- |
| `greeting_morning` | 2 | Player meets them before noon |
| `greeting_afternoon` | 2 | Noon to 5 PM |
| `greeting_evening` | 2 | 5 PM to 10 PM |
| `greeting_night` | 2 | After 10 PM |
| `weather` | 5 | Small talk about the weather or the sea |
| `gossip` | 5 | Something they heard or noticed around the castle |
| `hint_secret` | 5 | Gentle nudges toward rooms and secrets (see below) |
| `gift` | 4 | Handing over or receiving a small gift |
| `farewell` | 4 | Player says goodbye |
| `rainy_night` | 5 | Talk when rain is heavy and the room is lit by candles |

Totals: 8 greetings, 5 weather, 5 gossip, 5 hint, 4 gift, 4 farewell, 5 rainy-night = **36**.

## Writing rules

- **Short.** One or two sentences. A line should fit in a text box on one screen.
- **Voice first.** Each character should be recognisable with the name hidden. Use the `voice_quirks`.
- **Funny and warm.** Jokes are gentle. Nobody is mocked for cruelty; teasing is fine.
- **Mysterious, lightly.** Hints are ambiguous, never a plot dump. Lore is set dressing.
- **Hints point at real places** in the bible, without giving the whole solution:
  - the Lantern Nook behind a library bookcase
  - the Attic Loft ladder in the bedroom wardrobe
  - the Catacomb Reading Chamber behind the scroll rack below
  - the Rain Room, which is on no floor plan
  - the servants' stair behind the kitchen dresser
  - the hidden drawer in the Study (spell "Aperi, quietly")
  - the living constellations in the Observatory
- **Students are adults.** Every student character is 18 or older and is written that way. They are friends, not romance targets: no romance, flirting or crushes. Kindness and fun only.
- **Non-sexual, always.** Affection is tender, never physical in a sexual way.
- **Elenwë** may be mentioned by name as a friend. Do not write her lines or make her part of this cast.
- **Placeholders.** Only `{player_name}` is allowed, and only where a name would feel natural. Most lines use none.
- **No em-dash style stage directions.** Keep text ready for display.

## Checking a file

The file is valid when:

1. It parses as JSON.
2. `id` equals the file name, and `schema_version` is `1`.
3. There are exactly 36 lines, with the counts in the table above.
4. Every `id` is unique across the whole folder.
5. No `text` contains `[`, `]`, `{` or `}`, except `{player_name}`.

A quick check for all files, run from the repo root:

```bash
python3 - <<'PY'
import json, glob, os, collections
want = {"greeting_morning": 2, "greeting_afternoon": 2, "greeting_evening": 2, "greeting_night": 2,
        "weather": 5, "gossip": 5, "hint_secret": 5, "gift": 4, "farewell": 4, "rainy_night": 5}
ids = set()
for f in sorted(glob.glob("data/npcs/*.json")):
    d = json.load(open(f, encoding="utf-8"))
    assert d["id"] == os.path.splitext(os.path.basename(f))[0], f
    assert len(d["lines"]) == 36 and dict(collections.Counter(l["situation"] for l in d["lines"])) == want, f
    for l in d["lines"]:
        assert l["id"] not in ids, l["id"]
        ids.add(l["id"])
print("ok", len(ids), "lines")
PY
```

## Adding a character

Copy any existing file, change `id`, the fields and the line IDs, and add one row to the table above. Keep the same 36-line shape.
