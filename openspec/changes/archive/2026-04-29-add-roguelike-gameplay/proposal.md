## Why

The current isometric demo provides a single-scene combat prototype, but it does not yet support a complete playable roguelike loop with menus, progression, rewards, items, and run reset flows. This change turns the prototype into an MVP roguelike game that can be objectively played, completed floor-by-floor, and restarted cleanly.

## What Changes

- Add a splash/main menu scene with Start, How to Play, and Exit actions.
- Add a separate isometric roguelike gameplay scene instead of keeping the full game loop in one monolithic demo script.
- Introduce game states for splash/menu, playing, reward selection, pause/menu, and game over.
- Generate infinite procedural floors with connectivity validation so every floor is playable.
- Require defeating all monsters before stairs appear; stepping on stairs opens three random stat upgrade choices, and choosing one starts the next floor.
- Add player stats for `max_hp`, `hp`, `attack`, `defense`, and `move_range`.
- Add random item pickups that immediately heal or increase stats.
- Add enemy scripts/types with `hp`, `max_hp`, `attack`, `defense`, `move_range`, and `aggro_range`.
- Improve monster movement from greedy stepping to pathfinding toward the player when appropriate.
- Show HP bars for both the player and enemies.
- Add a game over overlay with Restart and Main Menu actions.
- Ensure menu and restart flows reset run state cleanly.
- Keep the MVP playable and avoid over-engineering systems that are not needed for the initial complete loop.

## Capabilities

### New Capabilities
- `roguelike-game-loop`: Covers the playable floor progression loop, game states, level completion, reward selection, game over, and clean restart/main-menu transitions.
- `procedural-floor-generation`: Covers infinite procedural floor creation and connectivity validation.
- `character-stats-and-combat`: Covers player and monster stats, combat calculations, monster pathfinding behavior, and HP bar visibility.
- `items-and-upgrades`: Covers random item pickups and three-choice floor-clear stat upgrade rewards.
- `menu-navigation`: Covers splash/main menu interactions, How to Play, Start, Exit, pause/menu, and return-to-menu behavior.

### Modified Capabilities

None. No existing OpenSpec capabilities are present.

## Impact

- Affects the Godot 4.6 project entry flow currently using `res://iso_demo.tscn` as the main scene.
- Refactors gameplay currently concentrated in `scripts/iso_demo_game.gd` into multiple scenes/scripts, including a menu scene, gameplay scene, enemy script/class, and item script/class.
- Adds or updates Godot scenes, scripts, and project settings for the main scene and gameplay flow.
- Requires GitNexus impact analysis before implementation edits to existing symbols, especially any changes to the current demo gameplay script or reused functions.
- No external runtime dependencies are expected for the MVP.
