"""Send commands to the running debug grid (scenes/grid.tscn, started with -- --stay) and print its answers.

    python scripts/godot/grid_cmd.py "all status"
    python scripts/godot/grid_cmd.py "8 run room" "8 set pos Vector2(3.0, 3.0)" "8 tap E" "all photo after_e"
    python scripts/godot/grid_cmd.py "6 eval use.label.text"
Verbs: run, tap, hold, set, eval, photo, status, table, quit (see scripts/grid.gd).
"""
import sys
import time
from pathlib import Path

SHOTS = Path(__file__).resolve().parents[2] / "godot" / "CircleRoom" / "shots"

if sys.argv[1:2] == ["--scan"]:      # talk to the scanning grid instead
    del sys.argv[1]
    SHOTS = SHOTS / "scan"
commands, answers = SHOTS / "cmd.txt", SHOTS / "cmd_out.txt"
answers.unlink(missing_ok=True)
part = SHOTS / "cmd.part"
part.write_text("\n".join(sys.argv[1:]) + "\n", encoding="utf-8")
part.replace(commands)
for _ in range(300):
    time.sleep(0.1)
    if answers.exists():
        time.sleep(0.1)
        sys.stdout.reconfigure(encoding="utf-8")
        print(answers.read_text(encoding="utf-8"), end="")
        break
else:
    commands.unlink(missing_ok=True)
    sys.exit("no answer: is the grid running?")
