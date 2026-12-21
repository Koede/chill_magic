# Crowd villagers (Corvain)

Code: `godot/CircleRoom/scripts/crowd.gd`. Check: `godot --headless --path . res://scenes/crowd_check.tscn` (run once with `--import` first).

**What it does (art direction section 8 applied).** Heights, builds and speeds come from wide mid-biased ranges; at least 1 in 4 is visibly older (grey hair, stoop, slower); 1 in 5 has dyed hair; 1 in 5 wears a hat (wizard hat, cap, sou'wester), 1 in 6 carries something; 1 in 10 has a quirk; 1 in 20 is a gentle wildcard (very tall, twins dressed alike, an old man with a parrot, a child with a giant loaf). Neighbours (the two before in socket order) never share three of body, top colour, hair, hat and height class. Default seed 2207. The 8 idle kinds and quirks are recorded on the spec; npc_idle's generic idle plays for all, so they are data for now.

**Base.** Rolls seeded villagers over the 13 VRoid bodies already in `model/folk/` (park, thorne, abernathy, lindqvist, vane, penhallow, pike, holm, sandoval, osei, moreau, crane, vale). No new model files. Each gets a name, height 1.5 to 1.92 m, build 0.92 to 1.12, hair, top and trouser colours (art direction palette, muted), a prop (basket, parcel, lantern, umbrella, wizard hat, scarf or none), a temper, a daily schedule, and two overheard lines.

**For the alley thread.** Give the crowd sockets: `{"browse": [{pos, face}], "chat": [...], "sit": [...], "carry": [...], "home": [...], "inn": [...], "shelter": [...]}`. After 19:00 walkers use `inn`; with `set_rain(true)` they use `shelter` (awnings). `crowd.no_spawn = [Rect2(x, z, w, d)]` (or a Callable taking a Vector3) keeps sockets out of the courtyard view cone.

**For the interactables thread.**
- `crowd.spawn(Crowd.roll(seed), at)` / `crowd.populate(n, seed)`
- `crowd.take_over(v)` returns `{name, prompt, options: [{id, label}]}` and pauses that villager; `crowd.choose(v, option_id)` returns the reply text, records it in `spec.made`, and resumes their day; `crowd.release(v)` resumes without a choice.
- `crowd.talk_lines(v)` returns their two overheard lines; `crowd.villager_at(point)` finds one.
- The spec is on the figure as meta `resident` (name, role, temper, lines, partner, doing, made).

**Budgets.** Models load once and are shared; recolours are cached per (body, surface, colour). Props are shared primitive meshes. At most 40 live villagers; those more than 28 m from the camera stop animating. Worst measured body is about 52,000 triangles, so 40 live is a heavy worst case: keep the on-screen count nearer 15 to 25 and let the alley thread decide density per quarter.

**Not done.** Not wired to `residents.gd` talk (their lines are strings, the resident system expects situation records); not placed in any scene; never rendered, so how the recolours and props look is unseen.
