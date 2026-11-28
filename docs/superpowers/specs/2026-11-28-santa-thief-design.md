# Santa Thief — Design

**Date:** 2026-11-28
**Size:** small change

## Intent
Add a recurring threat that pulls the player's attention away from the
Send/Burn decision. Santa runs along the table toward the gift; if he gets
there, the player loses what that gift was worth. The crosshair already in
the game becomes his counter: click him enough times and he's gone.

## Behaviour (decided with the team)
- **Spawning:** one Santa at a time, every **5–9 s** (random) after the
  previous one is gone. He appears at the **left edge of the table**.
- **Movement:** runs right in a straight line, reaching the gift's x
  position in **4 s**. Two-frame run cycle (`santa-left.png`,
  `santa-right.png`).
- **Shooting:** needs **4 clicks** to kill. Once killed, nothing happens to
  the game state — no reward, he just goes away.
- **Reaching the gift:** steals whatever gift is on the counter at that
  moment, wrapped or not. Player loses that gift's `warmth` and Scrooge's
  profits lose its `value`. The gift is removed and the next one arrives
  (existing `_finish_gift()` flow). Can trigger the existing freeze /
  bankrupt game over.
- **No turning back:** there is always a gift on the table, so if the player
  sends or burns the current one, Santa just keeps running and takes the
  next one.
- **Game over:** no spawning and Santa stops once `Globals.playing` is false.

## Approaches
1. **Area2D + AnimatedSprite2D, spawned by a Timer in `main.gd`** —
   *chosen.* Matches how gifts already detect clicks; straight-line movement
   needs no physics.
2. CharacterBody2D — rejected: physics body for a non-physical straight run.
3. Path2D / PathFollow2D — rejected: built for curved routes; adds editor
   setup for a straight line.

## Parts
- `Scenes/santa.tscn` + `Scripts/santa.gd` (new): `Area2D` root,
  `AnimatedSprite2D` ("run" animation, both frames, looping),
  `CollisionShape2D`. Exports: `run_time` (4.0), `hits_to_kill` (4).
  Signals: `reached_gift`, `killed`. Main tells it its start and target x.
- `Scripts/globals.gd`: `santa_steal(gift: GiftData)` — subtracts the gift's
  warmth and value.
- `Scripts/main.gd`: a `Timer` (one-shot, random 5–9 s) spawns Santa; on
  `reached_gift` → `Globals.santa_steal(current_gift.gift)` then
  `_finish_gift()`; on `reached_gift` or `killed`, restart the timer.

## Builder's calls (not discussed — adjust freely)
- **Hit feedback:** each click flashes Santa white and nudges him back a
  little, so the player can tell clicks register. Death: quick fade-out
  (visual only).
- **Steal feedback:** after stealing, Santa runs on off the right side of
  the screen carrying nothing visible, then is freed.
- Clicks on Santa are consumed so they don't also unwrap a gift behind him.
- Santa draws above the gift (higher `z_index`).
