## 1. Pre-Implementation Safety and Structure

- [x] 1.1 Run GitNexus impact analysis before editing any existing symbol from `scripts/iso_demo_game.gd` or other reused scripts, report blast radius, and stop for guidance if risk is HIGH or CRITICAL
- [x] 1.2 Create the initial scene/script split for main menu, gameplay, enemy class/script, and item class/script without implementing the full loop yet
- [x] 1.3 Update project entry flow to load the new splash/main menu scene instead of launching the old demo scene directly ← (verify: running the project opens the menu as specified in `menu-navigation`)

## 2. Menu and State Flow

- [x] 2.1 Implement splash/main menu UI with Start, How to Play, and Exit actions
- [x] 2.2 Implement How to Play instructions covering movement, combat, items, stairs, upgrades, and game over
- [x] 2.3 Implement explicit gameplay states for playing, reward selection, pause/menu, and game over, with input gated by state
- [x] 2.4 Implement in-game pause/menu actions for Resume, Restart, and Main Menu
- [x] 2.5 Ensure Start, Restart, and Main Menu transitions initialize or discard run state cleanly ← (verify: repeated Start/Restart/Main Menu flows never retain stale floor, enemies, items, stairs, rewards, HP, or overlays)

## 3. Procedural Floors and Progression

- [x] 3.1 Implement procedural floor generation for floor one and subsequent floors
- [x] 3.2 Add connectivity validation for player spawn, monster spawns, item pickups, and stairs placement
- [x] 3.3 Add bounded retry behavior and a connected fallback floor when generation repeatedly fails
- [x] 3.4 Add modest floor scaling for map/challenge values while keeping layouts playable
- [x] 3.5 Clear previous floor entities and transient highlights before loading each next floor ← (verify: advancing floors replaces all old floor content and every required tile is reachable)

## 4. Player, Enemies, Combat, and HP Bars

- [x] 4.1 Implement player stats `max_hp`, `hp`, `attack`, `defense`, and `move_range`
- [x] 4.2 Enforce player movement range and legal path selection using `move_range`
- [x] 4.3 Implement enemy script/class stats `hp`, `max_hp`, `attack`, `defense`, `move_range`, and `aggro_range`
- [x] 4.4 Add at least two enemy stat profiles or types with gameplay-relevant differences
- [x] 4.5 Implement attack/defense damage resolution with minimum one damage per successful attack
- [x] 4.6 Replace greedy monster movement with pathfinding toward the player within aggro range, respecting blocked and occupied tiles
- [x] 4.7 Add and update visible HP bars for player and enemies ← (verify: damage changes HP bars, enemies path around obstacles, and player death reliably enters game over)

## 5. Items, Rewards, Stairs, and Next Floor

- [x] 5.1 Implement item script/class with effect type, display information, and stat/heal application behavior
- [x] 5.2 Spawn random item pickups only on reachable valid floor tiles
- [x] 5.3 Apply item effects immediately when the player collects a pickup and remove the pickup from the floor
- [x] 5.4 Detect when all monsters are defeated and spawn stairs on a reachable floor tile
- [x] 5.5 Open reward selection only when the player steps on stairs after all monsters are defeated
- [x] 5.6 Present exactly three random upgrade choices affecting movement range, attack, defense, max HP, or HP recovery
- [x] 5.7 Apply exactly one selected upgrade, clamp stats to valid ranges, increment the floor counter, and generate the next floor ← (verify: clear monsters -> stairs -> three choices -> one upgrade -> next floor works for at least two consecutive transitions)

## 6. End-to-End Verification

- [x] 6.1 Verify the main menu Start, How to Play, and Exit actions behave according to the spec
- [x] 6.2 Verify game over overlay appears on player death and offers Restart and Main Menu actions
- [x] 6.3 Verify restart and main-menu return reset the run to floor one with default player stats
- [x] 6.4 Run Godot script validation or equivalent project checks for new and changed scripts
- [x] 6.5 Run GitNexus change detection before any commit to confirm only expected symbols and flows were affected ← (verify: final implementation satisfies all capability specs and repository GitNexus requirements before handoff)
