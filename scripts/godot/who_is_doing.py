"""Who is doing what: every worktree and remote branch against the shared branch, and files more than one is changing."""
import subprocess, collections, sys
from pathlib import Path

ROOT = Path(r"E:\Games\magicchill\_worktrees\circle-unity")
SHARED = "claude/godot-anim"


def git(*a, at=ROOT):
    try:
        r = subprocess.run(["git", "-C", str(at), *a], capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=45)
        return r.stdout.strip()
    except subprocess.TimeoutExpired:
        return "(timed out)"


if "--fetch" in sys.argv:
    git("fetch", "-q", "--all")
trees, tree = {}, None
for line in git("worktree", "list", "--porcelain").splitlines():
    if line.startswith("worktree "):
        tree = line[9:]
    elif line.startswith("branch "):
        trees[line.split("refs/heads/")[1]] = tree
touched = collections.defaultdict(set)
print("== local worktrees (not yet in the shared branch)")
for branch, path in sorted(trees.items()):
    if "_worktrees/p-" not in path.replace("\\", "/"):
        continue
    ahead = [l for l in git("log", "--format=%h %cr | %s", f"{SHARED}..{branch}").splitlines() if "Merge " not in l]
    dirty = [l[3:] for l in git("status", "--porcelain", at=path).splitlines() if not l.endswith(".import") and "shots/" not in l]
    changed = set(git("diff", "--name-only", f"{SHARED}...{branch}").splitlines()) | set(dirty)
    changed = {f for f in changed if f.endswith((".gd", ".py", ".gdshader", ".md", ".js", ".json"))}
    for f in changed:
        touched[f].add(Path(path).name)
    print(f"{Path(path).name:13} {branch:28} commits {len(ahead):2}  uncommitted {len(dirty):2}")
    for l in ahead[:4]:
        print("      " + l[:130])
    if dirty:
        print("      editing: " + ", ".join(Path(f).name for f in dirty[:10]))
print("== files being changed by more than one worker")
for f, who in sorted(touched.items()):
    if len(who) > 1:
        print(f"   {f}: {', '.join(sorted(who))}")
print("== remote branches with commits in the last day that the shared branch lacks")
for line in git("for-each-ref", "--sort=-committerdate", "--format=%(refname:short)|%(committerdate:relative)", "refs/remotes/origin").splitlines()[:25]:
    name, when = line.split("|")
    if not any(u in when for u in ("second", "minute", "hour")):
        continue
    ahead = [l for l in git("log", "--format=%h %s", f"{SHARED}..{name}", "--no-merges").splitlines()]
    if ahead:
        files = git("diff", "--name-only", f"{SHARED}...{name}").splitlines()
        print(f"{name} ({when}): {len(ahead)} commits, {len(files)} files")
        for l in ahead[:6]:
            print("      " + l[:130])
