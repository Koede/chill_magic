/* Wrenhaven hub data: rooms, news, credits blurb.
   Plain script (not JSON) so the hub also works when index.html is opened straight from disk.
   To add a room page, just create web/<folder>/index.html using one of the folder names in `pages`
   below (or add your own name to that list). The hub finds it by itself. */
window.WRENHAVEN_DATA = {
  levels: ["Below ground", "Ground", "Second floor", "Third and towers"],
  /* shape: [x, y, w, h] rectangle, or [cx, cy, r] circle (c: true). type picks the colour. */
  rooms: [
    { id: "hall", n: 1, name: "Entrance Hall", level: 1, shape: [360, 410, 120, 90], type: "ord", pages: ["entrance-hall", "entrance", "hall"], note: "Great front doors to the sea terrace. Arches to the library, dining hall and cloister. Main stair up." },
    { id: "lib", n: 2, name: "The Library", level: 1, shape: [340, 270, 160, 140], type: "main", pages: ["library"], note: "The atrium rises three stories. Elenw\u00eb tends it. Balconies on the second and third floors." },
    { id: "din", n: 3, name: "Grand Dining Hall", level: 1, shape: [235, 410, 125, 90], type: "ord", pages: ["dining-hall", "dining"], note: "Long table and a candlelit alcove with a hidden panel." },
    { id: "kit", n: 4, name: "Kitchen and Pantry", level: 1, shape: [120, 410, 115, 90], type: "main", pages: ["kitchen"], note: "Mother Hesketh's kitchen. A magic door in the pantry goes to the greenhouse." },
    { id: "herb", n: 5, name: "Herbology and Alchemy", level: 1, shape: [100, 290, 130, 90], type: "ord", pages: ["herbology", "herbology-alchemy", "classrooms"], note: "West wing, by the garden door." },
    { id: "potion", n: 14, name: "Potion Lab", level: 1, shape: [50, 430, 38], c: true, type: "tower", short: "Potion Lab", pages: ["potion-lab", "potions"], note: "Stone base of the Glass Tower. A spiral stair climbs to the greenhouse." },
    { id: "wren", n: "W", name: "Wren Tower: door and landings", level: 1, shape: [190, 570, 40], c: true, type: "tower", short: "Wren Tower", pages: ["tower"],
      subpages: [["Round front door", "tower/door.html"], ["Kettle landing", "tower/kettle.html"], ["Coat landing", "tower/coats.html"], ["Greenhouse landing", "tower/greenhouse.html"], ["The tower from outside", "tower/exterior.html"]],
      note: "Your tower on the sea front. A round door, then the kettle, coat and greenhouse landings, all the way up to your bedroom." },
    { id: "east", name: "Cloister and stores", level: 1, shape: [640, 150, 90, 330], type: "circ", scenery: true, note: "The east arm's ground floor, behind the cloister arcade. Nothing to visit yet." },
    { id: "fount", name: "Fountain Court", level: 1, shape: [500, 330, 135, 150], type: "court", pages: ["fountain-court", "fountain", "courtyard-fountain"], note: "Square court inside the cloister. A bronze heron fountain, four shifting statues, and a door only visible in a full moon." },
    { id: "tree", name: "Tree Court", level: 1, shape: [100, 150, 220, 125], type: "court", pages: ["tree-court", "tree", "courtyard-tree"], note: "A wilder court around a 600-year-old maple, with a swing for two." },
    { id: "cor", name: "West wing corridor", level: 1, shape: [88, 380, 252, 30], type: "circ", scenery: true, note: "Runs from the hall past the herbology room to the Glass Tower." },
    { id: "cell", name: "Wine Cellar", level: 0, shape: [120, 410, 115, 90], type: "ord", pages: ["wine-cellar", "cellar"], note: "Under the kitchen. Stone steps from the pantry. A cask door knocks open." },
    { id: "arch", n: 7, name: "Dungeon Archive", level: 0, shape: [70, 330, 270, 60], type: "ord", pages: ["dungeon-archive", "archive"], note: "A long vaulted cellar under the west wing. Wynn the ghost keeps it." },
    { id: "cata", n: 19, name: "Catacomb Reading Chamber", level: 0, shape: [70, 255, 110, 65], type: "secret", secret: true, pages: ["catacomb"], note: "Behind the scroll rack, shown by candlelight on a rune." },
    { id: "study", n: 8, name: "The Study", level: 2, shape: [340, 410, 140, 90], type: "main", pages: ["study"], note: "Sea view. Beside the bookshelf, a door to the Rain Room appears when it rains." },
    { id: "charm", n: 9, name: "Charms and Divination", level: 2, shape: [165, 290, 110, 90], type: "ord", pages: ["charms", "charms-divination", "classrooms"], note: "West of the library gallery." },
    { id: "bath", n: 10, name: "Baths", level: 2, shape: [30, 290, 125, 90], type: "ord", pages: ["baths"], note: "West wing end, windows over the garden. A crawlway leads to the greenhouse." },
    { id: "elen", n: 11, name: "Elenw\u00eb's Room", level: 2, shape: [340, 150, 160, 120], type: "main", pages: ["elenwes-room", "elenwe", "elenwe-room"], note: "North, over the forest. A servants' stair goes down to the kitchen behind her wardrobe." },
    { id: "head", n: 12, name: "Headmaster's Office", level: 2, shape: [640, 330, 90, 150], type: "ord", pages: ["headmaster", "headmasters-office"], note: "East end, beside the Star Tower stair. Aldous Fenwright." },
    { id: "nook", n: 17, name: "Lantern Nook", level: 2, shape: [505, 290, 70, 60], type: "secret", secret: true, pages: ["lantern-nook"], note: "Behind a library bookcase: pull A Lamp for Every Window." },
    { id: "rain", n: 20, name: "The Rain Room", level: 2, shape: [760, 70, 100, 70], type: "pocket", secret: true, pages: ["rain-room"], note: "A pocket room that exists nowhere. Its door in the Study appears only in rain." },
    { id: "bed", n: 13, name: "Your Bedroom: Alcove Gallery", level: 3, shape: [190, 570, 40], c: true, type: "main", short: "Bedroom", pages: ["bedroom"], note: "Top of the Wren Tower. Puzzle-box alcoves under a gallery of books, and two girls who would very much like you to come to bed." },
    { id: "attic", name: "Attic Loft", level: 3, shape: [250, 556, 15], c: true, type: "secret", secret: true, short: "Attic", pages: ["attic"], note: "The cone above the gallery, reached by the skylight ladder. A secret." },
    { id: "land", name: "Top Balcony and restricted section", level: 3, shape: [340, 270, 160, 140], type: "ord", pages: ["library-balcony", "balcony"], note: "The library's top balcony, with a blue door and a vault." },
    { id: "green", n: 15, name: "Greenhouse", level: 3, shape: [50, 430, 38], c: true, type: "glass", short: "Greenhouse", pages: ["greenhouse", "glass-tower"], note: "The glass crown of the Glass Tower. Tobiah Reed tends it." },
    { id: "obs", n: 16, name: "Observatory", level: 3, shape: [690, 520, 40], c: true, type: "glass", short: "Observatory", pages: ["observatory"], note: "Top of the Star Tower. A dome and an orrery." }
  ],
  news: [
    { date: "2026-11-28", title: "Potion Lab, Greenhouse, Observatory", text: "Three walkable tower rooms: cauldrons and a drawer wall, a glass dome of dangerous plants with a thunderstorm, and a turning copper dome with a real star view. Each has a secret to find." },
    { date: "2026-11-28", title: "A front door", text: "This page. A title screen, a map of every room, and settings. Rooms light up on the map as soon as their page is added to the repo." },
    { date: "2026-11-28", title: "Elenw\u00eb and Juniper, properly", text: "The bedroom girls became companions: hugs, kisses, bed cuddles, spin the bottle, and free chat with voices. They remember things." },
    { date: "2026-11-28", title: "Library, with real books", text: "Fire, golden hour, a gallery, a vault and a tall ladder. Realistic textures and Poly Haven models." },
    { date: "2026-11-28", title: "Secrets in the Wren Tower", text: "An Attic Loft above the bedroom and a Top Balcony off the library, with a blue door and a vault." },
    { date: "2026-11-28", title: "Tower landings and the outside", text: "A round front door, the kettle, the coats, the greenhouse landing, and the tower seen from the cliff, at night, in rain, at golden hour and in a storm." },
    { date: "2026-11-27", title: "A big pile of shared assets", text: "Fifty sounds, thirteen material sets, props, three fonts, photo textures and a fireplace HDRI, all credited." }
  ]
};
