"""Shared helper for writing Elenwë's line library.

Each part file calls L(...) for every line. build_lines.py imports all parts
and writes data/lines.csv in the column order of the bible's section 19.
"""
ROWS = []

COLUMNS = ["---", "line_id", "intent", "entity", "part", "outcome", "stage_min", "stage_max",
           "mood", "weather", "time", "season", "room", "requires", "sets",
           "text", "vocal_cue", "anim", "action", "weight"]


def L(intent, text, cue="", entity="", part="full", outcome="neutral", smin=1, smax=4,
      mood="any", weather="any", time="any", season="any", room="any",
      requires="", sets="", anim="", action="", weight=1):
    ROWS.append(dict(intent=intent, text=text, vocal_cue=cue, entity=entity, part=part,
                     outcome=outcome, stage_min=smin, stage_max=smax, mood=mood,
                     weather=weather, time=time, season=season, room=room,
                     requires=requires, sets=sets, anim=anim, action=action, weight=weight))
