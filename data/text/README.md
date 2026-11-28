# In-world text pack

Short pieces of writing for the castle's shelves, desks, walls, labels and the player's own thoughts. Every file is plain JSON with the same outer shape:

```json
{
  "schema": "<file_schema_version>",
  "description": "<what the file holds>",
  "items": [ { ... }, ... ]
}
```

Every item has a unique `id` within its file. Ids use a two-letter prefix and a number from 001 upward, so they can be cross-referenced safely.

Tone for all files: cozy, warm, funny and a little mysterious. Nothing sexual, nothing violent or cruel, and no real copyrighted books or characters.

## Files

### book_titles.json (300 items, schema `book_titles.v1`)

Titles for the library shelves.

| Field | Type | Notes |
| --- | --- | --- |
| `id` | string | `BT001` to `BT300` |
| `title` | string | Book title |
| `author` | string | Invented in-world author, may be "Anonymous" or a group |
| `blurb` | string | One line, shown when the book is opened or inspected |

### notes_and_letters.json (100 items, schema `notes_and_letters.v1`)

Handwritten notes and letters found in desks, on boards and under cushions.

| Field | Type | Notes |
| --- | --- | --- |
| `id` | string | `NL001` to `NL100` |
| `from` | string | Writer |
| `to` | string | Addressee |
| `lines` | array of strings | 2 to 4 lines, in reading order |

### potion_labels.json (80 items, schema `potion_labels.v1`)

Labels for potions and ingredients on the lab and pantry shelves.

| Field | Type | Notes |
| --- | --- | --- |
| `id` | string | `PL001` to `PL080` |
| `kind` | string | `potion` or `ingredient` |
| `name` | string | Item name |
| `label` | string | Printed front label |
| `note` | string | Handwritten or fine-print addition. May be read as a joke. |

### tea_blends.json (60 items, schema `tea_blends.v1`)

Tea blends for the kitchen and tea table.

| Field | Type | Notes |
| --- | --- | --- |
| `id` | string | `TB001` to `TB060` |
| `name` | string | Blend name |
| `mood` | string | Weather or time that suits it: `rain`, `storm`, `fog`, `wind`, `snow`, `sun`, `night`, `morning`, `cold`, `autumn`, `drizzle`, `spring`, `summer`, or `any` |
| `tasting_note` | string | How it tastes |
| `brew_note` | string | How to brew it |

### signs_and_plaques.json (50 items, schema `signs_and_plaques.v1`)

Signs and plaques for doors, rooms, stairs, gardens and objects.

| Field | Type | Notes |
| --- | --- | --- |
| `id` | string | `SP001` to `SP050` |
| `location` | string | Where the sign is placed |
| `text` | string | Printed or painted text |

### student_graffiti.json (50 items, schema `student_graffiti.v1`)

Student graffiti and margin notes, scratched, scribbled or penned.

| Field | Type | Notes |
| --- | --- | --- |
| `id` | string | `SG001` to `SG050` |
| `location` | string | Where it is found |
| `style` | string | `scrawl`, `carved`, `margin`, `chalk` or `pencil` |
| `text` | string | The graffiti itself |

### weather_thoughts.json (40 items, schema `weather_thoughts.v1`)

Thoughts the player's character has while watching or hearing the weather.

| Field | Type | Notes |
| --- | --- | --- |
| `id` | string | `WT001` to `WT040` |
| `weather` | string | `rain`, `drizzle`, `fog`, `wind`, `storm`, `snow`, `sun`, `clear`, `dew`, `autumn`, `spring`, `summer`, or `any` |
| `text` | string | One thought, first person |

### secret_riddles.json (40 items, schema `secret_riddles.v1`)

Riddles for secret clues, such as hidden drawers, bookcase doors and the blue candle's wall panel.

| Field | Type | Notes |
| --- | --- | --- |
| `id` | string | `SR001` to `SR040` |
| `riddle` | string | The riddle text |
| `answer` | string | The expected answer, lowercase. Some answers are two words. |
| `hint` | string | A gentle nudge, shown after a long pause. Some hints point to where the clue lives. |

## Adding or changing entries

Add a new file rather than editing an existing page. Keep the `id` prefixes and the schema string. To add more items to a file, bump the `schema` to a new version such as `book_titles.v2` and note the change here.
