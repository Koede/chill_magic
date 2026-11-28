import csv, os
# id, title, author, era, room, milestone, pages, category, summary, ties_to
B = [
 ("B01", "Rain Poems of the North Coast", "Wrenhaven students, ed. Ingrid Marrow", "Founding to bright years", "Library nook three; Rain Room", "MVP", 7, "comfort", "Student rain poems, including the note left in the Rain Room.", "Rain Room; Rain-call spell"),
 ("B02", "The Tide and the Teacup", "A former headmaster", "Bright years", "Your bedroom", "MVP", 5, "comfort", "Four bedtime fables with a moral on the blackboard.", "Elenwë bedtime reading"),
 ("B03", "A Lamp for Every Window", "Ansel Wren", "Founding", "Library second balcony", "MVP", 5, "lore", "The founder carpenter's essays on home; pulling it opens the Lantern Nook.", "Lantern Nook; wren carvings"),
 ("B04", "Recipes for a Wet Week", "Mother Hesketh", "Present", "Kitchen dresser", "MVP", 5, "recipe", "Chowder, oat biscuits, cocoa with a cloud, cobbler.", "Cooking; Nubes cloud spell"),
 ("B05", "A History of Wrenhaven (Abridged, Somewhat)", "Aldous Fenwright", "Present", "Study; Headmaster's office", "MVP", 5, "lore", "The founding, the students, the fading, and Elenwë's arrival.", "Founders' names for the portrait passage"),
 ("B06", "The Lantern-Keeper's Daughter", "Rosalind Ashby", "50 years ago", "Elenwë's room", "M2", 30, "romance", "A lighthouse keeper's daughter and a shipwrecked cartographer fall in love over one long winter. Elenwë's favorite; read 40 times.", "Gift; read aloud stage 3+"),
 ("B07", "The Lantern-Keeper's Daughter, Vol. 2: Spring Tide", "Rosalind Ashby", "48 years ago", "Archive", "M3", 28, "romance", "The sequel. Elenwë doesn't know it exists.", "Discovery: give to Elenwë"),
 ("B08", "The Lantern-Keeper's Daughter, Vol. 3: The Long Light", "Rosalind Ashby", "45 years ago", "Attic Loft", "M3", 26, "romance", "The missing third volume of the set.", "Discovery 11"),
 ("B09", "A Field Guide to Wren's Point", "Tobiah Reed's grandfather", "80 years ago", "Herbology classroom", "M3", 20, "nature", "Birds, tide pools, ferns, trees and weather of the headland, with ink drawings.", "Journal entries for creatures"),
 ("B10", "Glowing Things of the Garden", "Corin Sallow", "Founding", "Greenhouse", "M3", 18, "nature", "The magical plant catalogue, written by the star-reader founder.", "Plant catalogue"),
 ("B11", "Moths of the Western Shore", "A student naturalist", "Bright years", "Library", "M3", 12, "nature", "Real and magical moths, including the moth sprites.", "Moth sprites; lavender-moss blend"),
 ("B12", "First Charms for Gentle Hands", "Ingrid Marrow", "Founding", "Charms classroom", "M2", 16, "magic", "The beginner's spellbook: Luma, Calor, Veni.", "Spells"),
 ("B13", "On Smoke and Its Shapes", "An anonymous pipe enthusiast", "Bright years", "Study pipe stand drawer", "M2", 10, "magic", "How to shape pipe smoke; teaches Figura.", "Smoke-shape spell"),
 ("B14", "Runes of Mending", "Ingrid Marrow", "Founding", "Catacomb Chamber", "M4", 14, "magic", "Restoration magic; teaches Renovare and Sarcire.", "Restoring rooms"),
 ("B15", "The Star-Reader's Almanac", "Corin Sallow", "Founding", "Observatory", "M4", 24, "astronomy", "Constellations of the coast, including the living ones.", "Living constellations"),
 ("B16", "Founders' Joint Journal", "Wren, Marrow and Sallow", "Founding", "Catacomb Chamber", "M4", 22, "lore", "The three founders' shared notebook: arguments, sketches, jokes.", "Catacomb riddle"),
 ("B17", "Staff Ledger, Volume IX", "Various", "120 years ago", "Archive", "M4", 6, "lore", "Lists Elenwë's arrival: 'Elf, tall, soaked through. Hired. Seems sensible.'", "Elenwë backstory"),
 ("B18", "Diary of a Rainy Season", "A student, M.K.", "Bright years", "Attic Loft", "M3", 15, "comfort", "A homesick first-year's diary that slowly becomes happy.", "Tally marks on the bedroom beam"),
 ("B19", "Tide Tables, Annotated", "Aldous Fenwright", "Present", "Headmaster's office", "M4", 8, "humor", "Tide tables, with increasingly passionate commentary.", "Headmaster"),
 ("B20", "Sea Shanties of the Coast", "Collected by Mother Hesketh", "Present", "Kitchen", "M2", 10, "music", "Original shanties she sings while cooking.", "Kitchen ambience"),
 ("B21", "Elvish Sayings for Humans", "Elenwë (handwritten)", "Present", "Elenwë's room", "M2", 6, "language", "Her own small phrasebook: meleth, hannon le, tirno.", "Stage 3+ gift"),
 ("B22", "Wrennic: A Primer", "Ingrid Marrow", "Founding", "Library", "M2", 12, "language", "The old tongue of incantations.", "Spell typing"),
 ("B23", "The Book of Small Comforts", "Unknown headmaster", "Bright years", "Behind the headmaster's portrait", "M4", 12, "magic", "Spells for warm feet, quiet nights and lost buttons.", "Headmaster discovery"),
 ("B24", "Enchanted Desserts", "A former cook", "Bright years", "Behind the bread oven", "M2", 10, "recipe", "Floating meringues, glowing jelly, snow cake.", "Kitchen discovery"),
 ("B25", "The Lighthouse Girl", "Anonymous", "Bright years", "Library", "M3", 14, "story", "The student who lit the lamp without matches.", "History chapter 3"),
 ("B26", "Letters Never Sent", "Elenwë (private)", "Present", "Elenwë's bureau", "Later", 8, "private", "Her yearly letters to Ithil. Only read if she offers.", "Discovery 29"),
 ("B27", "A Catalogue of the Archive, Unfinished", "Wynn", "200 years ago", "Archive", "M4", 10, "lore", "Wynn's catalog; finishing a page reveals the missing room map.", "Discovery 14"),
 ("B28", "Weather Lore of the North Coast", "Corin Sallow", "Founding", "Observatory", "M4", 12, "nature", "Reading clouds, fog and wind.", "Weather system flavor"),
 ("B29", "The Art of Tea", "A former headmaster", "Bright years", "Study", "M2", 10, "recipe", "The twelve teas of Wrenhaven and how to brew them.", "Tea tins"),
 ("B30", "Potions for Gentle Purposes", "Ingrid Marrow", "Founding", "Potion lab", "M4", 18, "magic", "Recipes; fills the player's recipe book.", "Potion lab"),
 ("B31", "The Silver Pot Incident", "A student", "Bright years", "Potion lab", "M4", 3, "humor", "Why the bench says no singing near the silver pot.", "Discovery 9"),
 ("B32", "Gerald: A Biography", "Tobiah Reed", "Present", "Greenhouse", "M3", 4, "humor", "Tobiah's deadpan account of the grumpy pitcher plant.", "Discovery 26"),
 ("B33", "Songs for the Self-Playing Lute", "Unknown", "Bright years", "Dining hall gallery", "M2", 6, "music", "The lute's repertoire, with notes on its moods.", "Self-playing instruments"),
 ("B34", "A Sailor's Book of Knots and Stars", "A sea captain", "Bright years", "Study", "M2", 10, "nature", "Gift from the captain whose daughter studied here.", "Serpent globe history"),
 ("B35", "Fifty Ways to Lose a Pipe", "Elenwë (joke book)", "Present", "Study, later stage", "Later", 5, "humor", "A teasing list she writes about the player. Appears at stage 3.", "Pipe bit"),
 ("B36", "The Winter Solstice at Wrenhaven", "Students", "Bright years", "Dining hall", "M4", 8, "tradition", "How the solstice feast was kept, with a menu.", "Seasonal moments"),
 ("B37", "Nursery Rhymes of the Forest Elves", "Translated by Elenwë", "Present", "Elenwë's room", "Later", 6, "story", "Lullabies from her homeland.", "Read aloud stage 4"),
 ("B38", "The Mapmaker's Error", "Anonymous", "Bright years", "Archive", "M4", 6, "lore", "A castle map showing a room that isn't there.", "Rain Room hint"),
 ("B39", "Notes on the Hearth Sprite", "A former librarian", "Bright years", "Library", "M2", 4, "nature", "How to befriend the sprite in the library fire.", "Hearth sprite"),
 ("B40", "Stay a While", "Unknown", "Unknown", "Lantern Nook", "M3", 3, "comfort", "A tiny book of initials and notes left by couples in the nook.", "Lantern Nook"),
]
OUT = os.path.join(os.path.dirname(__file__), "..", "data", "books.csv")
with open(OUT, "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["---", "book_id", "title", "author", "era", "location", "milestone", "pages", "category", "summary", "ties_to"])
    for b in B:
        w.writerow([b[0]] + list(b))
print(len(B), "books")
