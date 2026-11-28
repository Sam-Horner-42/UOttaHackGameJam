# Santa Thief Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Santa periodically runs along the table toward the gift; 4 clicks kill him, otherwise he steals the gift's warmth and value.

**Architecture:** Self-contained `Area2D` scene (`santa.tscn`) that only knows how to run, get hit and report via signals. `main.gd` owns spawning (one-shot `Timer`) and the consequences. `Globals.santa_steal()` owns the stat changes.

**Tech Stack:** Godot 4.7, GDScript. No test framework in the project: tests are headless SceneTree scripts run with `godot --headless --script <file>` (kept in the session scratchpad, not the repo).

**Spec:** `docs/superpowers/specs/2026-11-28-santa-thief-design.md`

## Global Constraints
- Spawn delay: random **5–9 s**, one Santa at a time.
- Run time to gift: **4 s**. Hits to kill: **4**.
- Steal: `profits -= gift.value`, `warmth -= gift.warmth`; then the existing `_finish_gift()`.
- Kill has no gameplay effect. Santa never turns back.
- **No git commits** (user's instruction; work stays uncommitted on branch `santa`).

## Review Focus
1. Clicking Santa while he overlaps the gift must not also unwrap the gift → enable viewport picking sort + first-only; Santa `z_index` above gift. Test: overlap click hits Santa only.
2. Santa reaching the gift after game over → must not steal. Test: set `playing = false`, advance 5 s, stats unchanged.
3. Santa running off screen after stealing must not steal again or be killable. Test: after `reached_gift`, further clicks/frames emit nothing.
4. Steal that drops warmth to 0 must show the game over screen. Existing bug found during recon: the warmth setter sets `playing = false` *before* `froze` fires, so `_end_game()` returns early and the game-over screen never shows on freezing. Fix: setter no longer sets `playing`; `_end_game()` already guards repeats. Test: warmth → 0 shows GameOver.
5. Retry (`reload_current_scene`) must not leave a Santa or a timer behind → both are children of Main, freed with it.

---

### Task 1: Santa scene

**Files:** Create `Scenes/santa.tscn`, `Scripts/santa.gd`

**Interfaces — Produces:**
- `class_name Santa extends Area2D`
- `signal reached_gift`, `signal killed`
- `@export var run_time: float = 4.0`, `@export var hits_to_kill: int = 4`
- `func start(from_x: float, to_x: float) -> void` — sets position.x and speed = distance / run_time.
- `func hit() -> void` — called on left click; flash + knockback; at `hits_to_kill` emits `killed`, fades, frees.

- [ ] Test (headless): start(200, 500); after 4.1 s `reached_gift` emitted once; 4 `hit()` calls emit `killed` once and no `reached_gift`.
- [ ] Implement: `AnimatedSprite2D` "run" loop (santa-left, santa-right, ~8 fps); states RUNNING → FLEEING (after reaching, keeps running right, frees off-screen) / DYING; frozen while `not Globals.playing`.
- [ ] Run test → pass.

### Task 2: Steal + spawning + freeze fix

**Files:** Modify `Scripts/globals.gd` (add `santa_steal`, freeze fix), `Scripts/main.gd` (timer, spawn, picking settings)

**Interfaces — Consumes:** Task 1's `Santa` API. **Produces:** `Globals.santa_steal(gift: GiftData) -> void`.

- [ ] Test (headless): run main 12 s → a Santa spawned within 9 s; when it reaches the gift, profits and warmth dropped by the stolen gift's value/warmth and a new gift is on the table; warmth → 0 shows GameOver.
- [ ] Implement per spec; spawn at the table's left edge, target = gift's left side.
- [ ] Run test → pass; take a screenshot to tune Santa's y / scale to the table.
