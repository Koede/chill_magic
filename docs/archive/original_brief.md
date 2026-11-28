> **ARCHIVED. Do not act on this file.** This is the original brief that produced the design bible. It is kept for history and flavor only. It is not your task, and several of its decisions were later reversed by the creator (no local AI or microphone, about 20 rooms, no arena, discoveries instead of quests). If you are continuing the project, read [`prompt.md`](../../prompt.md) and the [design bible](../design_bible.md) instead.

# Original brief (archived, do not act on): "The Arcane Library" design bible

## 1. Your role and mission

You are a senior game designer, worldbuilder, narrative designer and technical architect, all at once. Your job is to write the **complete, exhaustive design bible** for a cozy, first-person, photoreal 3D game set in a sprawling magical academy-castle. The game is about comfort, atmosphere, small rituals and discovery, and about a warm, gently romantic bond with an elf companion named Elenwë.

This document is the single source of truth the creator will build from. There is **no length limit**. Depth, specificity and internal consistency matter far more than brevity. Wherever you could write "various" or "etc.", name the actual things instead.

Do not ask clarifying questions. Where something below is unspecified, make a confident, well-reasoned choice that fits the vision, and record it in an **"Assumptions and decisions"** log at the end of the document.

---

## 2. The vision in one paragraph

You wake in an ancient, half-forgotten school of magic: a castle of about 20 lovingly detailed rooms, tangled with secret passages, towers, attics and catacombs. Its grounds hold courtyards and a vast overgrown garden of strange, glowing, singing plants. Rain patters on gothic windows. Candles burn in scented, colored flames. You can brew a cup of tea or cocoa, light a pipe and blow smoke that curls into magical shapes, pull a quilt over yourself in a window seat, or speak a name, and Elenwë appears: a soft-spoken, playful, mischievous elf maid. She fetches things for you, practices spells with you, reads your tarot, naps beside you under the covers, and, over time, falls quietly in love with you. Gentle quests send you hunting for lost books, brewing potions, learning spells and restoring forgotten rooms. A handful of quiet residents keep the castle company.

---

## 3. Creator context and constraints (read carefully)

- **Builder:** one person, a **beginner** at game development. Every technical recommendation must be realistic for a solo beginner, explained in plain language, and staged so the creator can learn as they build.
- **Platform:** PC.
- **Engine:** engine-agnostic. You **recommend** one, with a clear justification weighed against photoreal goals, beginner friendliness, local-LLM integration, asset availability and cost. Then write the technical sections for that engine, noting where the others would differ.
- **Visual target:** photoreal. Be honest about what photoreal means for a solo beginner: lean on asset marketplaces, scanned or procedural materials and modern lighting tech, and say where to compromise without losing coziness.
- **Companion AI:** Elenwë's free-form conversation runs on a **local, on-device LLM**. The player can **type or speak** (mic input via local speech-to-text). Elenwë replies in **text bubbles plus small non-verbal vocal sounds** (hums, giggles, sighs, a soft "mm?"). She has no full voice acting.
- **Scope reality check:** the full vision is very large. Your roadmap must define a **small, genuinely achievable first playable version (MVP)**, for example one wing (study, library corner, bedroom), Elenwë with core requests and conversation, candles, drinks, pipe and rain, and then grow outward in clearly staged milestones.

---

## 4. Content guidelines for the companion

- Elenwë is unambiguously an **adult**: an elf many decades or centuries old, adult in appearance, manner and role. State her age and adulthood clearly in her character bible.
- The relationship is a **gentle, non-explicit romance**. Its intimacy is cozy and affectionate: sitting close, sharing a blanket, napping together, holding hands, flirty touches, playful teasing, and quiet moments lying face to face in bed, smiling and looking into each other's eyes. Nothing sexual or explicit, in the design or in her LLM system prompt. Her system prompt must hold that boundary gracefully and in character.
- Pipe smoking is an adult, cozy, fantastical ritual here. Present it warmly. No need for moralizing.

---

## 5. Required document structure

Produce the bible with these top-level sections, in this order. Each one is mandatory.

1. **Title, logline and design pillars.** Three to five pillars, such as "Comfort is a mechanic" and "Every object has a story".
2. **Player experience goals.** What a 20-minute session feels like, what a 20-hour relationship feels like, and the emotional arc.
3. **World and lore bible.** Maximum depth; see section 6.
4. **The castle: master layout.** Floors, towers, wings, vertical connections, the secret passage network and a text-described map for every floor; see section 7.
5. **Room-by-room breakdown.** Every room fully detailed using the template in section 8.
6. **The grounds.** Courtyards, garden, greenhouse surroundings; see section 9.
7. **Elenwë: complete character bible**, including sample dialogue; see section 10.
8. **Residents and creatures**; see section 11.
9. **Core interactions and systems**; see section 12.
10. **Environment systems.** Time, weather, rain, seasons; see section 13.
11. **Quests and discovery**; see section 14.
12. **Magical architecture**; see section 15.
13. **Art direction**; see section 16.
14. **Audio and music direction**; see section 17.
15. **Technical architecture**; see section 18.
16. **Interaction state machines**; see section 19.
17. **Asset list**; see section 20.
18. **Production roadmap and MVP**; see section 21.
19. **Elenwë's LLM system prompt**, ready to paste; see section 22.
20. **Assumptions and decisions log.**

---

## 6. World and lore (depth: maximum)

Build rich history: the founding of the academy, its eras of glory and decline, why it is now nearly empty, past headmasters, notable students, old rivalries between houses or schools of magic, the magic system's rules and costs, and the mysteries that the quests slowly uncover. Lore should be **discoverable in-world** (book titles, portraits, carved initials, letters in drawers, object histories) rather than dumped in text. Tie lore to rooms, secrets and quests explicitly. Elenwë's own history must be woven into the castle's.

The tone blends **dark academia, Studio Ghibli-like warmth and cottagecore**: scholarly and candlelit, softly melancholy at the edges, but always safe, warm and inviting. Mystery is welcome; real dread is not. The one exception is a slightly eerie dungeon archive.

---

## 7. The castle: master layout

- **Size:** about **20 rooms in total, counting secret rooms and pocket rooms**, each lovingly detailed, inside a **labyrinthine** structure. Corridors, stairwells, towers' spiral stairs and secret passages connect the rooms but don't count toward the 20. Keep the castle compact enough to feel intimate and fully known, while its passages still make it feel mazy.
- **Vertical structure:** several main floors, tall towers with spiral stairs, attics and lofts, and basements and catacombs.
- **Secrets: maximum density.** Hidden passages and secret rooms are everywhere. They are revealed by all of the following, and you assign specific secrets to specific methods:
  - pulling a specific book
  - candlelight revealing hidden markings or doors
  - spells or incantations
  - Elenwë showing you ("Want to see something?")
  - time of day or weather (a door visible only in moonlight, a passage that opens when it rains)
  - familiars leading you
- **Corridors and stairs:** pleasant but quick to pass through. Keep them atmospheric without making them destinations.
- **Fireplaces:** in the main cozy rooms only (library, study, your bedroom, kitchen hearth, and others you judge to be "main cozy rooms").
- **Windows:** tall gothic arches and round attic windows.
- **Seasonal decor:** the castle **decorates itself by season**. Describe what changes, room by room, for each season.
- **Personalization:** the player can rearrange and decorate **only their bedroom and study**.
- **Persistence:** objects stay where the player leaves them, but **Elenwë tidies up over time**. Design how and when she tidies, and how it is shown (the player might catch her doing it, or find a note).

For every floor, give a text map: rooms, how they connect, where the stairs and towers are, and where the secret passages run.

---

## 8. Room-by-room breakdown (every room, fully detailed)

Detail **every room**, all ~20 (including secret rooms), using every template field. **Main rooms** (library, study, your bedroom, Elenwë's room, kitchen) get **obsessive, every-object detail**. **Secondary rooms** get **very high detail**, one step below. Use this template for each:

- **Name, location, floor, connections** (including secret connections and magic doors)
- **Purpose and mood**
- **Architecture:** dimensions feel, ceiling, windows, floor and wall materials
- **Furniture and materials, at a craftsman's level:** wood species, joinery, finish, hardware, maker, age and condition (for example, "a quarter-sawn oak writing desk with hand-cut dovetails, an oil-and-wax finish gone honey-dark, made by the castle's first carpenter about 300 years ago")
- **Lived-in clutter:** specifically half-finished letters, melted candle stubs, quills and ink stains, and things Elenwë has left behind (a hair ribbon, her reading glasses, a half-eaten biscuit). Name the actual items.
- **Textures and surfaces:** **gently worn and well kept**. The castle is loved and cared for, with soft patina, smoothed edges and faint scuffs, never crumbling or decrepit, except the dungeon archive and rooms awaiting restoration.
- **Lighting:** describe all eight states: **dawn, midday, golden hour, night, moonlight, candlelight only, firelight and stormlight**
- **Views from windows:** by time of day, weather and season
- **History behind objects:** **about nine objects per room**, each with a short story or lore link
- **Interactables: nearly everything.** List them, and say what each does
- **Secrets in this room** and how each is revealed
- **Elenwë in this room:** what she does here, special interactions, unique lines
- **Seasonal changes**
- **Rain behavior:** how rain sounds and looks here (see section 13)
- **Quest hooks**

Leave per-room smell, ambient sound and temperature descriptions out of the room entries. The audio section covers sound globally, and the rain behavior field still applies.

### Required rooms and their must-have features

These come from the creator. To stay near 20 rooms, **merge** where noted below. Use the remaining slots for a small entrance hall and **about 3 secret or pocket rooms** (for example, a hidden attic loft, a catacomb chamber, a pocket room behind a magic door). Residents can live in or share spaces that already exist (the gardener in the greenhouse tower, the cook off the kitchen, the ghost in the archive) rather than needing their own rooms. Every merged space still gets full detail for each part.

- **Library:** a multi-story atrium with balconies; floating or flying books; a huge fireplace; reading nooks; a restricted section; spiral staircases; a globe and map table. This is the heart of the castle.
- **Study:** a big writing desk; leather armchairs by the fire; a pipe stand and tobacco tins; a curiosity cabinet; a gramophone; a drinks cart. Personalizable.
- **Your bedroom:** on the **top floor, under the roof**, so the rain is loud; a bay window seat; a bedroom fireplace; layered quilts and furs; a starry enchanted ceiling. Personalizable.
- **Elenwë's own room:** you can visit it. Design it to reveal her personality, history and private interests. She may react to you being there.
- **Kitchen:** a hearth and copper pots; hanging herbs; self-stirring enchanted utensils; a pantry with odd ingredients; you can **bake things together** with Elenwë.
- **Dining:** a grand dining hall with a small, intimate candlelit alcove off it for two (one room).
- **Classrooms:** two rooms. **Charms and Divination/Tarot** share one, and **Herbology and Alchemy** share the other. Astronomy is taught in the observatory, and the restricted section is part of the library.
- **Wine cellar:** a cozy tasting nook.
- **Observatory:** a brass telescope; an opening dome roof; an orrery that moves; stargazing cushions; constellations that come alive.
- **Baths:** steamy stone pools; enchanted colored water; tall windows over the grounds; scented oils and candles. Keep this space relaxing and non-sexual.
- **Greenhouse tower:** rare and dangerous specimens, with safety rituals, warning labels and gloves.
- **Dungeon archive:** mysterious and a little eerie, the one place the coziness thins.
- **Potion lab:** bubbling cauldrons; glassware and alembics; ingredient drawers; a recipe book the player fills in; harmless mishaps and explosions (colored smoke, temporary hiccups of bubbles, singed eyebrows played for comedy).

### Universal comfort furniture

Spread these through the castle and say where each sits:
- **Seating:** window seats, floor cushions, chaise lounges, loveseats for two, hammocks.
- **Blankets:** knitted wool, patchwork quilts and faux furs. Elenwë can also bring you a blanket.

---

## 9. The grounds

- **Courtyards:** fountains; cloister arcades; an ancient tree; benches and swings; statues that shift position when you aren't looking, harmless and whimsical.
- **Overgrown magical garden:** ruined walls swallowed by vines; a pond with glowing fish; a hidden gazebo. Its plants **glow, sing or hum, move and respond to the player, and serve as potion ingredients**. Invent a catalogue of at least 30 specific plants, each with name, appearance, behavior, interaction and potion use, plus seasonal changes.
- **No sports arena or sports of any kind.** The grounds are for wandering, sitting and discovery.

---

## 10. Elenwë: complete character bible

- **Basics:** name **Elenwë**; adult elf, with her age stated clearly; the castle's maid, in a **maid outfit** (describe it in detail, plus seasonal or weather variations and modest, cozy sleepwear for napping).
- **Appearance (from the creator):** long, straight blonde hair with subtle braids on both sides and bangs; kind blue eyes; **6 feet tall**; pale skin; elf ears; soft pink lips; a cute, warm, gentle face. Build on this with full detail: expressions, idle mannerisms, how her hair and ears move and react to emotion.
- **Speech:** **softly old-fashioned.** Gentle, slightly antique phrasing and a warm formality that never becomes stiff or hard to read.
- **What she calls the player:** formal at first (a respectful title or their name), with **pet names emerging as the romance grows**. Define the progression.
- **Moods:** dynamic. They shift with weather, time of day, season, and how the player treats her: sleepy on rainy mornings, giddy at first snow, a little pouty if ignored. Design the mood model and how each mood shows in her lines, sounds, animations and requests.
- **Gifts, both ways:** the player can give her gifts, and she has favorites and keeps them in her room, where they visibly accumulate. She gives gifts back: handmade things, pressed flowers, a candle she made, a note. Design the catalogue.
- **Personality:** **soft-spoken and nurturing, playful and teasing, mischievously magical.** She uses small spells to fetch things, light candles and play harmless pranks.
- **Agreeableness: balanced.** She is happy to help, but she sometimes teases, negotiates ("Only if you let me pick the record"), playfully refuses, or gently pushes back when it's in character. She never becomes cold or truly obstructive.
- **Summoning:** by **saying her name** (typed or spoken), by a **magic sigil or charm** the player carries, and she **sometimes checks in on her own** with a knock, a cup of tea, or "You've been quiet a while."
- **Autonomy:** she has a modest daily routine of her own, so the player has **occasional chance encounters** (catching her reading in a window seat, humming while tending plants, dozing in the library). Design that schedule.
- **Memory: deep.** She remembers your drink preferences, favorite blanket and candle scents, past conversations, promises, inside jokes, and relationship milestones. Specify the memory architecture in section 18.
- **Requests:** free-form natural language. Examples: "Get me a coffee," "bring me another candle," "grab my pipe and a lighter," "light the fire," "put on a record." Design how free-form requests are parsed into actions the game can carry out, and how she responds gracefully to requests the game can't fulfill.
- **Together activities.** Design each one fully, with animations, dialogue patterns and what changes in the relationship:
  - sitting together; sharing a blanket; napping together under the covers in whatever room the player is in; chatting
  - reading aloud to you
  - chess or cards
  - walks on the grounds
  - practicing spells together and reading incantations
  - reading your tarot
  - playful mischief with spells
  - flirty touches (non-explicit: a brushed hand, tucking hair behind an ear, a poke, leaning on your shoulder)
  - quiet time lying face to face in bed, smiling and holding eye contact
  - **smoking together:** passing the pipe back and forth. When the player passes it to her, she **draws too hard, coughs, laughs it off with embarrassment** and passes it back. Make this a recurring, evolving bit: it varies over time, and she may eventually get slightly better or tease herself about it.
  - baking together in the kitchen
- **Relationship progression:** a gentle romance arc in clear stages, from friendly maid to affectionate companion to sweetheart. Give the triggers for each stage, the new behaviors and lines it unlocks, and how the player's choices shape it.
- **Her backstory,** tied deeply into the castle's lore, revealed gradually.
- **Sample dialogue:** at least **60 lines** across moods, rooms, times, weather, seasons, relationship stages, requests, refusals, teasing, comfort, sleepy pre-nap murmurs, tarot readings, spell practice and the pipe-cough bit. Include her non-verbal vocal sound cues in brackets, such as [soft giggle].

---

## 11. Residents and creatures

- **Quiet residents** (few, gentle, each with a personality, a routine, a location, a backstory, a quest hook and a relationship with Elenwë): an **old headmaster or professor**, a **gentle ghost**, a **gardener**, a **cook**, plus one or two more of your own invention.
- **Familiars or pets,** and **spirits or sprites:** design several, including how they behave, how they lead the player to secrets, and their seasonal behavior.

---

## 12. Core interactions and systems

- **The player:** a **blank slate** with no backstory. They choose their **pronouns at the start**, and Elenwë and the residents use them. In first person, the player sees their **full body when looking down**.
- **Opening scene:** the player **wakes in their bed** under the roof, and Elenwë arrives with tea. Script this opening in full as the game's first impression, onboarding the controls gently and diegetically.
- **Time:** day/night, weather and seasons run, but the player **can pause time or set the time of day**.
- **Sleeping and napping:** time skips ahead with a **cozy fade**, and the player sometimes **wakes to small changes**: a gift, a note from Elenwë, a tidied room, a new candle lit.
- **Food:** full. Meals, snacks, baking, and **eating together** with Elenwë in the dining rooms, kitchen, garden or bed. Design the recipes and the ritual of shared meals.
- **Readable books:** **many books with real written pages.** Specify a list of readable in-world books (titles, authors, eras, and the content of each) and write excerpts for the most important ones. Some carry lore and quest clues; some are pure comfort reading (poetry, fables, recipes, natural histories of the garden plants).
- **Journal:** **auto-fills with discoveries:** secrets found, recipes, spells, plants, lore and relationship moments, written in a warm hand-written voice.
- **UI:** **nearly invisible and diegetic.** No HUD. Interaction cues come from light, sound and subtle highlights; the journal, recipe book and tarot deck are physical objects.
- **No photo mode.**
- **The game is endless.** The overarching mystery can resolve, but life in the castle continues indefinitely.
- **Accessibility:** an **ambience-only mode** with no quests or tasks, just the castle, the rain and Elenwë.
- **Interaction depth: step by step.** Lighting a candle means strike the match, light the wick, then watch the flame catch, rather than a single button. Design the input flow so it feels tactile, not tedious.
- **Holding items:** no inventory. The player holds only what is in their hands (design one- and two-handed holding, setting objects down, and handing objects to Elenwë).
- **Drinks:** many: coffee, tea, cocoa and magical potions/brews. Design the stations, the preparation steps, the recipes, and how warmth, steam and cooling are shown.
- **Pipe:** uses **several magical herbal blends**, each producing different smoke (color, shape tendencies, scent, a subtle mood effect). Design the blend catalogue, which garden plants they come from, and how blends are made. Pick the pipe up, pack it, light it with a lighter or match, inhale, and **exhale magical smoke in shapes and colors** (design the shape and color vocabulary and what influences it: mood, candles nearby, spells, season). The player can interact with the smoke and set the pipe down.
- **Candles:** many, scattered everywhere. They have **scents and colored flames**. Design the catalogue of candle types and what each does to the atmosphere.
- **Blankets:** pulling a blanket over yourself, sharing it, and Elenwë tucking you in.
- **Spells:** a learnable spell list for cozy, utility and mischief magic, how it's cast (gesture, incantation, voice), and how it is learned.
- **Tarot:** a full in-world deck design and how readings work.
- **Comfort as a mechanic:** design a gentle, invisible "coziness" model (warmth, light, sound, company, drink, rest) that shapes Elenwë's behavior, the music and the visuals, without any fail states.

---

## 13. Environment systems

- **Day/night cycle, weather and seasons** all run, and you design their timing, transitions and effects.
- **Rain must always be possible.** It is a signature feature. Specify it in detail:
  - Rain **pours off and streaks down the windows**, with photoreal droplets and rivulets.
  - It **lowers the light level** indoors in a believable, cozy way.
  - It **patters on windowsills locally**, near any window the player is close to.
  - It drums **globally on the roof** when the player is in a top-floor room, especially their bedroom under the roof.
  - Different rooms sound different in rain (stone versus glass versus attic timber).
  - Storms, light drizzle and steady soaking rain are distinct states.
- Seasonal changes reach the castle decor, garden plants, window views, Elenwë's clothes and activities, residents' routines and the music.

---

## 14. Quests and discovery

Light, gentle quests with no fail states and no timers. Required types:
- **Finding lost books and secrets**
- **Brewing potions from garden plants**
- **Learning new spells**
- **Restoring castle rooms** (dusty, closed-off rooms brought back to life)

Write a quest catalogue: at least 25 quests with titles, hooks, steps, the rooms and secrets involved, lore revealed, rewards (a new room, recipe, spell, candle or relationship moment), and how Elenwë takes part. Include one slow, overarching mystery that ties the lore together.

---

## 15. Magical architecture

The castle's magic is quiet and atmospheric, not chaotic. Design each element below: where it appears, how it behaves, and how it ties into the lore.

- **The castle is subtly sentient.** It never speaks, but it notices. It might warm a cold room you linger in, nudge a door open toward a secret, or dim a corridor when you're sleepy. Its feelings should be felt, not announced.
- **Lanterns light as you walk** through corridors and stairwells, then gently fade behind you.
- **Self-playing instruments:** say which instruments, where they are, what they play and when (time, weather, season, mood).
- **Enchanted ceilings show the weather or sky.** Specify which rooms have them, including your bedroom's starry ceiling.
- **Magic doors** lead only to (a) **other parts of the castle**, as shortcuts, and (b) **pocket rooms that exist nowhere** else, small impossible spaces. Design every magic door and every pocket room.
- **Portraits are sleepy and rarely speak.** They doze, yawn and shift in their frames, and only occasionally murmur a line, often a lore hint.
- **Not included:** no moving staircases and no rooms that rearrange themselves. The layout is stable and learnable.

---

## 16. Art direction

- **Photoreal**, filtered through dark academia, Ghibli-like warmth and cottagecore: warm practical lighting, soft volumetric light, rich, worn materials, and a lived-in, slightly overgrown look.
- Color palettes per room, per time of day and per season.
- Elenwë's visual design (face, hair, ears, eyes, outfit details, expressions), aiming for warm and appealing rather than uncanny. Address photoreal character pitfalls and how a beginner can approach them (character creator tools, purchasable bases).
- Reference touchstones described in words.

---

## 17. Audio and music direction

- **Music:** a blend of **lo-fi, soft orchestral** and **in-world music** (a gramophone in the study, a music box, and others). Design how music adapts to time, weather, season, room, coziness and Elenwë's presence, and how in-world players interact with the soundtrack.
- **Soundscape:** rain layers (section 13), fire crackle, candle sputter, page turns, kettle, plants singing, castle creaks.
- **Elenwë's vocal sound library:** a full list of non-verbal sounds and when each plays.

---

## 18. Technical architecture

Written for a solo beginner, with clear explanations:
- The engine recommendation and its justification (section 3).
- Project structure; core systems and how they talk to each other.
- **Local LLM integration:** model size and class recommendations for typical gaming PCs; running the model alongside a photoreal game (VRAM and RAM budgets, quantization, streaming responses); latency targets; prompt structure; **translating free-form text into game actions** (structured output or function calling into a list of allowed actions); guardrails; fallback behavior.
- **Speech-to-text:** a local mic input pipeline.
- **Elenwë's memory system:** short-term context, long-term memory store, summarization, retrieval, and what gets remembered.
- Save system and persistence (including object positions and tidying).
- The time/weather/season simulation.
- The interaction framework for step-by-step tactile interactions.
- Performance budgets for photoreal on a mid-range PC.
- Recommended plugins, tools and marketplace assets, with beginner learning resources by topic.

---

## 19. Interaction state machines

Give clear state machines, as text diagrams or tables, for at least: candle lifecycle; fireplace; drink preparation (per drink type); the pipe (pack, light, smoke, pass, the cough bit, set down); blanket; nap; summoning Elenwë; Elenwë request fulfillment; Elenwë's autonomous routine; relationship stage progression; weather; day/night; seasons; secret passage reveals; quest progression; potion brewing.

---

## 20. Asset list

A complete production asset list, grouped by category (architecture, props per room, plants, characters, VFX, SFX, music, UI, animations). Give each asset a priority (MVP, milestone 2, later) and a source suggestion (buy, generate, scan or make).

---

## 21. Production roadmap and MVP

- An **MVP** that a beginner can realistically finish, with a tight scope and a clear definition of done.
- Staged milestones after it, each adding rooms, systems and content, with a learning focus for each stage (what the creator will learn building it).
- Risks and mitigations (photoreal workload, LLM performance, scope creep).
- Rough time estimates for a solo beginner working part-time. Be honest.

---

## 22. Elenwë's LLM system prompt

Write a complete, production-ready system prompt for the local model that plays Elenwë. It must include:
- her identity, adulthood, personality, voice, speech patterns and vocabulary
- the world knowledge she has
- her relationship stage as an injected variable, and how her behavior shifts by stage
- injected context slots: current room, time, weather, season, coziness, what the player is holding, nearby objects, recent memories and the long-term memory summary
- **the action protocol:** how she outputs allowed game actions in a strict, parseable format alongside her dialogue, with the full allowed-action list
- **non-verbal vocal cue tags**
- her balanced agreeableness (teasing and occasional playful refusals)
- the boundaries: warm, affectionate, gently romantic, never explicit, handled gracefully in character
- short responses suited to text bubbles
- several examples of input context and her ideal output

Keep it compact enough to suit small local models. Also provide a shorter "lite" version for very small models.

---

## 23. Writing style for the bible

- Room, garden and lore descriptions use **lush, sensory prose**: what you'd see, touch, hear and feel, and the light at different hours.
- Technical, systems and roadmap sections use **clear, structured, plain-language** writing, with headings, tables and lists.
- Use consistent names throughout. Keep a **glossary** of every named place, person, plant, spell and object.

---

## 24. How to work

1. Before writing, outline the whole bible and the full list of ~20 rooms with the floor layout, so everything is consistent.
2. Then write section by section, in order, in full. Don't summarize where detail is asked for.
3. Cross-reference: every secret, quest, lore item and object history should link to real rooms and characters.
4. Before finishing, run a self-check:
   - All ~20 rooms (including secret rooms) are detailed with every template field.
   - Every required feature listed in this prompt appears.
   - The rain behavior is fully specified.
   - The MVP is genuinely small and beginner-achievable.
   - Elenwë is clearly adult, and all romance is non-explicit.
   - Elenwë's appearance matches the creator's description exactly.
   - There are no moving staircases, no rearranging rooms and no sports arena.
   - Every room has all eight lighting states and about nine object histories.
   - The assumptions log is complete.
