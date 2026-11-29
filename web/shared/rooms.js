// Wrenhaven room soundscapes: one preset per room in design bible section 4, plus the courtyards,
// the garden and the in-between spaces.
//
// Each preset says:
//   weather   how the outside reaches the room, passed to ambience.js
//             (roof: 'slate' | 'glass' | 'none', windows 0..1, walls: 'thin' | 'glass' | 'thick' | 'underground',
//              fire: 'hearth' | 'none', sea 0..1)
//   fire      the fire level the room starts at (0..1), if it has one
//   reverb    the room's acoustics, a key of REVERBS
//   surface   the default footstep surface (a key of SURFACES in sfx-synth.js)
//   beds      continuous layers: room air, simmer, water, wind, leaves, murmur, hum ...
//   events    one-shot voices that recur at random: { v: voice, every: [min, max] seconds, level, opts }
//             when: only at these times of day; rain: only at these rain levels; rainBoost: more often when raining
//   rain      optional: force this rain level while inside (the Rain Room is always raining)
//   music     scale for the soundtrack (0 silences it, as in the catacomb), default 1
//
// Times of day: 'dawn' | 'day' | 'golden' | 'dusk' | 'night'.
// Change a preset here and every room page that uses the kit picks it up.

export const REVERBS = {
  //          decay s, tone 0 dark..1 bright, early reflections, send level
  dead:     [0.3, 0.3, 0.1, 0.08],   // a padded nook
  snug:     [0.6, 0.4, 0.3, 0.14],   // small wooden rooms
  room:     [1.0, 0.45, 0.35, 0.18], // ordinary rooms with furniture
  stone:    [1.5, 0.5, 0.45, 0.24],  // bare stone rooms
  hall:     [2.4, 0.5, 0.4, 0.3],    // big halls
  atrium:   [3.0, 0.42, 0.3, 0.3],   // the library's four storeys of books (books soak up the top)
  vault:    [3.2, 0.55, 0.5, 0.42],  // vaulted cellars and the baths
  cavern:   [4.2, 0.35, 0.5, 0.45],  // the catacomb
  glass:    [1.4, 0.8, 0.5, 0.22],   // greenhouse and rain room
  open:     [0.8, 0.6, 0.6, 0.12],   // courtyards: open sky, walls round about
  outdoors: [0.5, 0.5, 0.15, 0.06],  // the garden
};

const AIR = (level = 0.05, color = 'brown', lp = 300) => ({ type: 'air', level, color, lp });

export const ROOMS = {
  // ---- your rooms ----
  bedroom: {
    name: 'Your Bedroom', floor: 'Third',
    weather: { roof: 'slate', windows: 1, fire: 'hearth', walls: 'thin', sea: 0.35 }, fire: 0.6,
    reverb: 'snug', surface: 'fir', music: 0.5,
    beds: [AIR(0.05)],
    events: [
      { v: 'creak', every: [35, 90], level: 0.16 },
      { v: 'owl', every: [40, 110], level: 0.08, when: ['night', 'dusk'] },
      { v: 'bird', every: [12, 30], level: 0.05, when: ['dawn'], opts: { species: 'robin' } },
    ],
  },
  attic: {
    piece: { rain: 'night', dry: 'night' },
    name: 'The Attic Loft', floor: 'Above the bedroom', secret: true,
    weather: { roof: 'slate', windows: 0.6, fire: 'none', walls: 'thin', sea: 0.2 },
    reverb: 'snug', surface: 'fir',
    beds: [AIR(0.05)],
    events: [
      { v: 'creak', every: [15, 45], level: 0.2 },
      { v: 'gust', every: [25, 60], level: 0.1, rain: ['storm', 'steady'] },
      { v: 'drip', every: [8, 20], level: 0.15, rain: ['steady', 'storm'], opts: { pitch: 1400 } },   // the leak and its bucket
    ],
  },
  study: {
    name: 'The Study', floor: 'Second',
    weather: { roof: 'none', windows: 1, fire: 'hearth', walls: 'thick', sea: 0.15 }, fire: 0.6,
    reverb: 'room', surface: 'rug',
    beds: [AIR(0.05)],
    events: [
      { v: 'clock', every: [8, 8], level: 0.12, opts: { count: 8, period: 1 } },   // the mantel clock, steady
      { v: 'creak', every: [50, 120], level: 0.12 },
      { v: 'pageTurn', every: [40, 100], level: 0.15 },
    ],
  },
  rainroom: {
    name: 'The Rain Room', floor: 'Nowhere (pocket room)', secret: true,
    weather: { roof: 'glass', windows: 1, fire: 'none', walls: 'glass', sea: 0 }, rain: 'drizzle',
    reverb: 'glass', surface: 'moss',
    beds: [AIR(0.04, 'pink', 500)],
    events: [
      { v: 'drip', every: [0.8, 3], level: 0.22 },            // drops off the ferns into the moss
      { v: 'chime', every: [30, 70], level: 0.05 },
    ],
  },

  // ---- Elenwë and the library ----
  elenwe: {
    name: "Elenwë's Room", floor: 'Second',
    weather: { roof: 'none', windows: 1, fire: 'hearth', walls: 'thick', sea: 0.2 }, fire: 0.5,
    reverb: 'room', surface: 'rug',
    beds: [AIR(0.05)],
    events: [
      { v: 'pageTurn', every: [20, 55], level: 0.18 },
      { v: 'candlePop', every: [6, 18], level: 0.12 },
      { v: 'quill', every: [45, 110], level: 0.14 },
    ],
  },
  library: {
    piece: 'wrenhaven',
    name: 'The Library', floor: 'Ground to third',
    weather: { roof: 'none', windows: 0.7, fire: 'hearth', walls: 'thick', sea: 0.1 }, fire: 0.7,
    reverb: 'atrium', surface: 'fir',
    beds: [AIR(0.04), { type: 'hush', level: 0.05 }],
    events: [
      { v: 'pageTurn', every: [6, 18], level: 0.2 },
      { v: 'pageRiffle', every: [50, 120], level: 0.12 },
      { v: 'bookClose', every: [35, 80], level: 0.16 },
      { v: 'creak', every: [40, 90], level: 0.1, opts: { tone: 700 } },     // the ladders and balconies
      { v: 'distantSteps', every: [45, 110], level: 0.07, opts: { surface: 'fir' } },
      { v: 'candlePop', every: [10, 25], level: 0.08 },
    ],
  },
  lanternnook: {
    piece: 'night',
    name: 'The Lantern Nook', floor: 'Behind the library, second floor', secret: true,
    weather: { roof: 'none', windows: 0.1, fire: 'none', walls: 'underground', sea: 0 },
    reverb: 'dead', surface: 'rug', music: 0.8,
    beds: [AIR(0.035), { type: 'hum', level: 0.015, freq: 110 }],          // the lanterns' faint warm hum
    events: [
      { v: 'candlePop', every: [4, 12], level: 0.1 },
      { v: 'pageTurn', every: [30, 80], level: 0.08, opts: { wet: 0.05 } },  // the library through the round window
    ],
  },
  catacomb: {
    name: 'The Catacomb Reading Chamber', floor: 'Below 2', secret: true,
    weather: { roof: 'none', windows: 0, fire: 'none', walls: 'underground', sea: 0 },
    reverb: 'cavern', surface: 'basalt', music: 0,                          // utter silence: no soundtrack
    beds: [AIR(0.03, 'brown', 180)],
    events: [
      { v: 'candlePop', every: [15, 40], level: 0.06 },
      { v: 'drip', every: [30, 90], level: 0.06, opts: { pitch: 700 } },
    ],
  },

  // ---- ground floor ----
  entrance: {
    name: 'The Entrance Hall', floor: 'Ground',
    weather: { roof: 'none', windows: 0.5, fire: 'none', walls: 'thick', sea: 0.25 },
    reverb: 'hall', surface: 'flagstone',
    beds: [AIR(0.05), { type: 'murmur', level: 0.025, voices: 3, distance: 0.9, when: ['day', 'golden', 'dusk'] }],
    events: [
      { v: 'distantSteps', every: [12, 35], level: 0.1 },
      { v: 'thud', every: [40, 100], level: 0.08 },                           // a door shutting somewhere
      { v: 'gust', every: [15, 35], level: 0.14, rain: ['storm'] },           // the great doors rattling
      { v: 'clock', every: [30, 30], level: 0.06, opts: { count: 30, period: 1, pitch: 1800 } },   // a long-case clock
    ],
  },
  dining: {
    name: 'The Grand Dining Hall', floor: 'Ground',
    weather: { roof: 'none', windows: 0.7, fire: 'hearth', walls: 'thick', sea: 0.05 }, fire: 0.4,
    reverb: 'hall', surface: 'flagstone',
    beds: [AIR(0.05), { type: 'murmur', level: 0.05, voices: 6, distance: 0.6, when: ['day', 'golden', 'dusk'] }],
    events: [
      { v: 'candlePop', every: [3, 9], level: 0.1, when: ['dusk', 'night'] },   // the floating candles
      { v: 'clink', every: [4, 12], level: 0.14, when: ['day', 'golden', 'dusk'] },   // cutlery and cups
      { v: 'scrape', every: [25, 60], level: 0.08, when: ['day', 'golden', 'dusk'] }, // a bench pushed back
      { v: 'creak', every: [60, 140], level: 0.08 },
    ],
  },
  alcove: {
    name: 'The Candlelit Alcove', floor: 'Ground',
    weather: { roof: 'none', windows: 0.6, fire: 'none', walls: 'thick', sea: 0.05 },
    reverb: 'stone', surface: 'rug',
    beds: [AIR(0.04), { type: 'murmur', level: 0.012, voices: 3, distance: 1, when: ['day', 'golden', 'dusk'] }],
    events: [{ v: 'candlePop', every: [3, 8], level: 0.12 }],
  },
  kitchen: {
    name: 'The Kitchen and Pantry', floor: 'Ground',
    weather: { roof: 'none', windows: 1, fire: 'hearth', walls: 'thick', sea: 0.05 }, fire: 0.85,
    reverb: 'stone', surface: 'flagstone',
    beds: [AIR(0.05), { type: 'simmer', level: 0.05 }],
    events: [
      { v: 'bubble', every: [0.25, 1.2], level: 0.1 },                        // the pot on the hob
      { v: 'clank', every: [9, 25], level: 0.14 },
      { v: 'chop', every: [18, 45], level: 0.18 },
      { v: 'clink', every: [10, 28], level: 0.12 },
      { v: 'sizzle', every: [30, 70], level: 0.1 },
      { v: 'stir', every: [40, 90], level: 0.12 },
      { v: 'drip', every: [6, 16], level: 0.1, rain: ['drizzle', 'steady', 'storm'], opts: { pitch: 1700, wet: 0.2 } },   // the copper rain chain by the door
    ],
  },
  herbology: {
    name: 'The Herbology and Alchemy Classroom', floor: 'Ground',
    weather: { roof: 'none', windows: 1, fire: 'none', walls: 'thick', sea: 0.05 },
    reverb: 'stone', surface: 'flagstone',
    beds: [AIR(0.05), { type: 'leaves', level: 0.015 }],
    events: [
      { v: 'bubble', every: [2, 6], level: 0.08, opts: { big: true } },      // an alembic on a burner
      { v: 'chime', every: [25, 60], level: 0.05 },                           // the singing plants
      { v: 'drip', every: [8, 20], level: 0.08 },                             // watering cans
      { v: 'clink', every: [15, 40], level: 0.08, opts: { glass: true } },
    ],
  },

  // ---- second floor ----
  charms: {
    name: 'The Charms and Divination Classroom', floor: 'Second',
    weather: { roof: 'none', windows: 1, fire: 'none', walls: 'thick', sea: 0.15 },
    reverb: 'room', surface: 'fir',
    beds: [AIR(0.05), { type: 'hum', level: 0.02, freq: 147 }],              // the crystal ball's hum
    events: [
      { v: 'chime', every: [12, 35], level: 0.07 },
      { v: 'quill', every: [20, 50], level: 0.12 },
      { v: 'pageTurn', every: [15, 40], level: 0.12 },
    ],
  },
  baths: {
    name: 'The Baths', floor: 'Second',
    weather: { roof: 'none', windows: 1, fire: 'none', walls: 'thick', sea: 0.15 },
    reverb: 'vault', surface: 'wetstone',
    beds: [AIR(0.03, 'pink', 400), { type: 'water', level: 0.06 }, { type: 'fountain', level: 0.025 }],   // the pools and their spring
    events: [
      { v: 'drip', every: [1.5, 5], level: 0.2 },
      { v: 'splash', every: [20, 50], level: 0.12 },
      { v: 'bubble', every: [6, 14], level: 0.08 },
      { v: 'drip', every: [5, 12], level: 0.1, rain: ['drizzle', 'steady', 'storm'], opts: { pitch: 2000, pan: 0.9 } },  // the copper rain chain outside
    ],
  },
  bathhouse: {
    piece: { rain: 'golden', dry: 'golden' },
    name: 'The Lantern Bath', floor: 'Second, behind the Baths', secret: true,
    weather: { roof: 'none', windows: 0.6, fire: 'none', walls: 'thick', sea: 0.1 },
    reverb: 'room', surface: 'wetstone',
    beds: [AIR(0.03, 'pink', 400), { type: 'water', level: 0.05 }],         // the soaking tub
    events: [
      { v: 'drip', every: [2, 6], level: 0.15 },
      { v: 'bubble', every: [4, 10], level: 0.08 },
      { v: 'splash', every: [25, 60], level: 0.1 },
    ],
  },
  headmaster: {
    name: "The Headmaster's Office", floor: 'Second',
    weather: { roof: 'none', windows: 1, fire: 'hearth', walls: 'thick', sea: 0.15 }, fire: 0.55,
    reverb: 'room', surface: 'rug',
    beds: [AIR(0.05)],
    events: [
      { v: 'clock', every: [12, 12], level: 0.14, opts: { count: 6, period: 2, pitch: 1500 } },   // a slow grandfather clock
      { v: 'quill', every: [25, 60], level: 0.12 },
      { v: 'pageTurn', every: [20, 50], level: 0.12 },
      { v: 'creak', every: [30, 80], level: 0.12, opts: { tone: 600 } },     // his chair
    ],
  },

  // ---- below ----
  cellar: {
    name: 'The Wine Cellar', floor: 'Below 1',
    weather: { roof: 'none', windows: 0, fire: 'none', walls: 'underground', sea: 0 },
    reverb: 'vault', surface: 'flagstone',
    beds: [AIR(0.05, 'brown', 200)],
    events: [
      { v: 'drip', every: [5, 14], level: 0.16, rainBoost: 2, opts: { pitch: 1100 } },   // the drip from the grate
      { v: 'creak', every: [40, 100], level: 0.1, opts: { tone: 450, pitch: 30 } },      // a barrel settling
      { v: 'scrape', every: [70, 160], level: 0.05 },
    ],
  },
  archive: {
    name: 'The Dungeon Archive', floor: 'Below 2',
    weather: { roof: 'none', windows: 0, fire: 'none', walls: 'underground', sea: 0 },
    reverb: 'vault', surface: 'basalt',
    beds: [AIR(0.045, 'brown', 200)],
    events: [
      { v: 'drip', every: [2, 4], level: 0.22, rain: ['steady', 'storm'], opts: { pitch: 950, pan: -0.4 } },   // the seam in the vault
      { v: 'drip', every: [20, 50], level: 0.08 },
      { v: 'pageTurn', every: [25, 60], level: 0.1 },                        // Wynn reading
      { v: 'ghost', every: [50, 130], level: 0.05 },
      { v: 'keys', every: [70, 160], level: 0.08 },
    ],
  },

  // ---- towers ----
  tower: {
    piece: { rain: 'rain', dry: 'night' },
    name: 'Wren Tower room', floor: 'Tower top',
    weather: { roof: 'slate', windows: 1, fire: 'hearth', walls: 'thin', sea: 0.45 }, fire: 0.6,
    reverb: 'snug', surface: 'fir',
    beds: [AIR(0.05)],
    events: [
      { v: 'creak', every: [30, 80], level: 0.14 },
      { v: 'gust', every: [20, 50], level: 0.1, rain: ['steady', 'storm'] },
      { v: 'owl', every: [40, 110], level: 0.08, when: ['night'] },
    ],
  },
  stairwell: {
    name: 'Tower stairwell', floor: 'Towers',
    weather: { roof: 'none', windows: 0.4, fire: 'none', walls: 'thick', sea: 0.2 },
    reverb: 'stone', surface: 'flagstone',
    beds: [AIR(0.05), { type: 'wind', level: 0.025, base: 500, whistle: 0.25 }],
    events: [
      { v: 'gust', every: [20, 50], level: 0.08 },
      { v: 'distantSteps', every: [50, 120], level: 0.06 },
    ],
  },
  potionlab: {
    name: 'The Potion Lab', floor: 'West Tower, lower',
    weather: { roof: 'none', windows: 0.4, fire: 'hearth', walls: 'thick', sea: 0.05 }, fire: 0.5,   // the furnace under the cauldrons
    reverb: 'stone', surface: 'flagstone',
    beds: [AIR(0.05), { type: 'simmer', level: 0.06 }, { type: 'hum', level: 0.02, freq: 82 }],
    events: [
      { v: 'bubble', every: [0.4, 1.6], level: 0.12, opts: { big: true } },  // cauldrons
      { v: 'clink', every: [8, 22], level: 0.1, opts: { glass: true } },
      { v: 'drip', every: [3, 7], level: 0.14, rain: ['steady', 'storm'], opts: { pitch: 800, pan: 0.6 } },   // the drip into the bucket
    ],
  },
  greenhouse: {
    name: 'The Greenhouse', floor: 'West Tower, top',
    weather: { roof: 'glass', windows: 1, fire: 'none', walls: 'glass', sea: 0.3 },
    reverb: 'glass', surface: 'wetstone',
    beds: [AIR(0.04, 'pink', 500), { type: 'leaves', level: 0.02 }],
    events: [
      { v: 'drip', every: [3, 9], level: 0.14 },
      { v: 'chime', every: [20, 50], level: 0.06 },                           // the singing plants
      { v: 'bird', every: [30, 80], level: 0.05, when: ['dawn', 'day'], opts: { species: 'wren' } },   // a wren that got in
    ],
  },
  observatory: {
    name: 'The Observatory', floor: 'East Tower, top',
    weather: { roof: 'slate', windows: 0.6, fire: 'hearth', walls: 'thin', sea: 0.4 }, fire: 0.3,   // copper dome (slate layer for now); small iron stove
    reverb: 'stone', surface: 'metal',
    beds: [AIR(0.04), { type: 'wind', level: 0.05, base: 650, whistle: 0.6 }],   // wind across the dome slot
    events: [
      { v: 'gust', every: [10, 30], level: 0.12 },
      { v: 'creak', every: [25, 60], level: 0.12, opts: { tone: 900 } },     // the dome on its rails
      { v: 'clock', every: [16, 16], level: 0.05, opts: { count: 32, period: 0.5, pitch: 4200 } },   // the orrery's clockwork
    ],
  },

  // ---- outside ----
  fountain: {
    name: 'The Fountain Court', floor: 'Grounds',
    weather: { roof: 'none', windows: 0, fire: 'none', walls: 'thin', sea: 0.25 },
    reverb: 'open', surface: 'flagstone',
    beds: [{ type: 'fountain', level: 0.1 }, { type: 'leaves', level: 0.015 },
           { type: 'murmur', level: 0.012, voices: 3, distance: 1, when: ['golden', 'dusk'] }],   // supper, through the dining hall windows
    events: [
      { v: 'bird', every: [4, 12], level: 0.12, when: ['dawn', 'day', 'golden'], rain: ['off', 'drizzle'] },
      { v: 'bird', every: [20, 45], level: 0.1, when: ['day'], opts: { species: 'dove' }, rain: ['off', 'drizzle'] },
      { v: 'owl', every: [30, 80], level: 0.1, when: ['night'] },
      { v: 'frog', every: [5, 15], level: 0.08, when: ['dusk', 'night'] },
      { v: 'splash', every: [25, 60], level: 0.06 },                          // a fish in the basin
    ],
  },
  treecourt: {
    name: 'The Tree Court', floor: 'Grounds',
    weather: { roof: 'none', windows: 0, fire: 'none', walls: 'thin', sea: 0.25 },
    reverb: 'open', surface: 'moss',
    beds: [{ type: 'leaves', level: 0.05 }, { type: 'wind', level: 0.015, base: 350, whistle: 0 }],   // the old maple
    events: [
      { v: 'bird', every: [3, 10], level: 0.12, when: ['dawn', 'day', 'golden'], rain: ['off', 'drizzle'] },
      { v: 'bird', every: [15, 35], level: 0.1, when: ['dawn', 'day'], opts: { species: 'wren' } },
      { v: 'chime', every: [10, 30], level: 0.08, when: ['night', 'dusk'] },  // the moonbells
      { v: 'owl', every: [30, 80], level: 0.1, when: ['night'] },
      { v: 'creak', every: [40, 90], level: 0.06, opts: { tone: 400, pitch: 25 } },   // big branches
    ],
  },
  garden: {
    name: 'The Overgrown Garden', floor: 'Grounds',
    weather: { roof: 'none', windows: 0, fire: 'none', walls: 'thin', sea: 0.4 },
    reverb: 'outdoors', surface: 'gravel',
    beds: [{ type: 'leaves', level: 0.04 }, { type: 'wind', level: 0.02, base: 300, whistle: 0 },
           { type: 'hum', level: 0.01, freq: 196, when: ['dusk', 'night'] }],   // the humming moss
    events: [
      { v: 'bird', every: [3, 9], level: 0.13, when: ['dawn', 'day', 'golden'], rain: ['off', 'drizzle'] },
      { v: 'frog', every: [3, 10], level: 0.1, when: ['dusk', 'night'] },
      { v: 'chime', every: [12, 30], level: 0.08, when: ['night'] },         // moonbells
      { v: 'owl', every: [30, 80], level: 0.1, when: ['night'] },
    ],
  },

  // ---- in between ----
  corridor: {
    name: 'Corridors', floor: 'Any',
    weather: { roof: 'none', windows: 0.3, fire: 'none', walls: 'thick', sea: 0.05 },
    reverb: 'stone', surface: 'flagstone',
    beds: [AIR(0.05)],
    events: [
      { v: 'distantSteps', every: [25, 70], level: 0.08 },
      { v: 'creak', every: [40, 100], level: 0.08 },
      { v: 'gust', every: [30, 70], level: 0.06, rain: ['storm'] },
    ],
  },
};

export const TIMES = ['dawn', 'day', 'golden', 'dusk', 'night'];

// Accepts the bible's finer phases too.
export function normaliseTime(t) {
  return { morning: 'day', midday: 'day', afternoon: 'day', 'golden hour': 'golden' }[t] || t;
}

// The tune a room plays: its own `piece` (a name, or { rain, dry }), else by weather and hour.
// raining: bool; time: one of TIMES. Returns a piece name from music.js.
export function roomPiece(cfg, raining, time = 'day') {
  const p = cfg && cfg.piece;
  if (p) { const w = typeof p === 'string' ? p : raining ? p.rain || p.dry : p.dry || p.rain; if (w) return w; }
  if (raining) return 'rain';
  if (time === 'golden') return 'golden';
  if (time === 'dusk' || time === 'night') return 'night';
  return 'wrenhaven';
}
