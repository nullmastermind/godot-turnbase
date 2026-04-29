## 1. Enemy Data Model

- [x] 1.1 Add `max_ap`, `ap`, `attack_ap_cost`, elite modifier metadata, and display-name support to `scripts/roguelike_enemy.gd`.
- [x] 1.2 Replace or deprecate enemy `move_range` profile tuning with AP-based profiles for Grunt, Scout, Brute, and Raider.
- [x] 1.3 Implement enemy AP clamping and refresh helpers so AP stays within valid bounds after creation, refresh, spending, and elite changes. ← (verify: all enemy types spawn with valid HP/combat/AP stats and no code path leaves enemy AP negative or above max)

## 2. Enemy Turn AP Loop

- [x] 2.1 Update `scripts/roguelike_game.gd` enemy turn execution to refresh each enemy's AP at turn start.
- [x] 2.2 Change enemy movement to spend 1 AP per path tile while preserving aggro, blocked-tile, occupied-tile, and pathfinding constraints.
- [x] 2.3 Change enemy attacks to spend `attack_ap_cost` and repeat adjacent attacks while enough AP remains.
- [x] 2.4 Ensure an enemy turn ends when the enemy has no AP, cannot afford an attack, cannot make legal progress, dies, or the player dies. ← (verify: enemy turns cannot infinite-loop and repeated attacks/movement match the enemy-action-points and combat specs)

## 3. Raider and Elite Spawning

- [x] 3.1 Add Raider as a melee high-AP enemy profile in `scripts/roguelike_enemy.gd` with no ranged behavior.
- [x] 3.2 Update `scripts/roguelike_difficulty_director.gd` enemy weights so Raider is excluded before floor 3 and included from floor 3 onward.
- [x] 3.3 Add elite modifier chance data to director spawn plans: 0% before floor 4, 0% when `weak_player` is true, otherwise 10% plus 5% per `challenge_bonus` capped at 25%.
- [x] 3.4 Apply elite modifier selection during enemy spawning in `scripts/roguelike_game.gd` using the director plan and random selection from Swift, Fierce, Armored, and Vital. ← (verify: generated floor plans and spawned enemies respect floor gates, weak-player gate, chance cap, and modifier stat effects)

## 4. Enemy Name and UI Integration

- [x] 4.1 Replace raw enemy type display usage with the enemy display-name support where enemy names are shown.
- [x] 4.2 Confirm enemy UI continues to show names and HP without adding an enemy AP bar. ← (verify: elite names such as `Swift Raider` and `Fierce Brute` display correctly and non-elite names remain unchanged)

## 5. Validation and Runtime Checks

- [x] 5.1 Validate changed GDScript files where possible, especially `scripts/roguelike_enemy.gd`, `scripts/roguelike_game.gd`, and `scripts/roguelike_difficulty_director.gd`.
- [x] 5.2 Run a gameplay smoke test from `roguelike_game.tscn` or the main menu path if feasible, covering normal enemy turns, Raider availability on floor 3+, and elite eligibility on floor 4+.
- [x] 5.3 Review code for remaining `move_range` turn-economy assumptions and remove or adapt them to AP semantics. ← (verify: no remaining enemy-turn logic uses `move_range` as the action economy and all relevant scripts validate or have documented validation limitations)
