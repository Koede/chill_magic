#!/usr/bin/env bash
# Every Godot check, headless, one line per check; exit 1 if any failed (FWI-74).
#   tools/run_godot_checks.sh                      all of them, two at a time, through the debug grid
#   tools/run_godot_checks.sh parity:load test     just these (python scripts/godot/grid_parallel.py --help for the names)
#   GODOT=/path/to/godot tools/run_godot_checks.sh without the grid (continuous integration, another machine)
cd "$(dirname "$0")/.." || exit 2
direct=""
[ -n "$GODOT" ] && direct="--direct"
PYTHON=python
python3 -c 1 >/dev/null 2>&1 && PYTHON=python3
# $direct is left unquoted on purpose: empty means no argument
exec "$PYTHON" scripts/godot/grid_parallel.py --headless --jobs=2 $direct "$@"
