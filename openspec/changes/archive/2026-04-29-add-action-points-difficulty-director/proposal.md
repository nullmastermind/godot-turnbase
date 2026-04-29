## Why

The current roguelike turn loop spends an entire player turn on every movement or attack, which limits tactical choice and makes movement upgrades narrow. The next iteration should make turns more strategic by converting steps into full action points and by adding a fair adaptive floor director that keeps future floors challenging without punishing weak runs.

## What Changes

- Replace player `move_range` turn economy with `max_ap` / current AP action economy for player movement, attacks, wait, defend, and end-turn behavior.
- Movement costs 1 AP per tile/path step and cannot start when the selected path exceeds current AP.
- Player attacks cost AP, with adjacent attacks requiring the attack AP cost and approach+attack requiring movement AP plus attack AP.
- Player turns no longer automatically advance to monster turns after every movement or attack if AP remains.
- Add wait and defend actions using the existing UI style; wait consumes remaining AP and defend consumes remaining AP while reducing incoming enemy damage for the next enemy phase only.
- Convert former `move_range` rewards/items into `max_ap` rewards/items and clamp AP-related stats safely.
- Add an adaptive difficulty director script that calculates the next floor spawn plan after reward application using floor number and current player stats.
- Update floor generation to use director-provided monster/item counts and spawn weighting while preserving reachable monsters, items, stairs, and bounded fallback behavior.
- Keep enemy AI simple; difficulty changes should come primarily from spawn plans, enemy selection/bonuses, and support item bias rather than complex AI changes.

## Capabilities

### New Capabilities
- `adaptive-difficulty-director`: Defines fair, light-pressure spawn planning based on floor number and current player stats, including capped floor-to-floor scaling and support bias for weak or low-HP players.

### Modified Capabilities
- `roguelike-game-loop`: Player turn progression changes from one-action-per-turn to AP-based turns with wait/defend/end-turn behavior.
- `character-stats-and-combat`: Player movement and attacks are governed by current AP and max AP, and defend reduces incoming enemy-phase damage without stacking or persisting indefinitely.
- `items-and-upgrades`: Movement range item/reward effects become max AP effects and stat safety includes AP clamping.
- `procedural-floor-generation`: Floor generation uses director spawn plans while keeping all spawned content reachable and fallback counts bounded.

## Impact

- High-risk central turn loop changes in `scripts/roguelike_game.gd`, especially around `finish_player_action()`, movement completion, attack resolution, monster turn start, item pickup, reward application, stat clamping, and UI refresh.
- Affected enemy/item/floor generation scripts include `scripts/roguelike_enemy.gd`, `scripts/roguelike_item.gd`, and `scripts/roguelike_floor_generator.gd`.
- A new director script will be added for floor spawn planning and consumed by floor generation / new-floor setup.
- Existing saved or in-run assumptions about `move_range` are replaced with `max_ap`; any references to `move_range` in player stats, rewards, items, UI, or tests need migration.
- Impact analysis was manually assessed because the repository instructions referenced stale GitNexus repo name `mcp-project`, the current GitNexus repo was reported as `godot-turnbase`, and GDScript symbols were not indexed for symbol-level impact.
