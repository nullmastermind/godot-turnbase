## Why

Enemy turns currently rely on per-type `move_range`, which limits monsters to a single movement burst and a single attack opportunity. Adding a true enemy AP economy makes enemy behavior match the roguelike's player AP model and creates clearer space for mobile threats and elite variants without introducing ranged attack complexity.

## What Changes

- Add enemy AP stats: `max_ap`, current `ap`, and `attack_ap_cost`, while retaining combat stats and aggro behavior.
- Replace or augment enemy `move_range` turn handling with an AP loop where movement costs 1 AP per tile and attacks spend enemy attack AP.
- Allow enemies to repeat legal attacks during their turn while AP remains.
- Introduce a Raider enemy type that uses high AP and mobility to threaten the player, replacing the earlier ranged Archer direction.
- Add elite modifiers that can adjust enemy AP, attack, defense, or HP and display in enemy names, such as `Swift Raider` or `Fierce Brute`.
- Keep enemy UI focused on names and HP; do not add an enemy AP bar.
- Update difficulty director spawning so Raiders appear from floor 3 and elite enemies can appear from floor 4 only when the player is not weak, with elite chance based on challenge bonus and capped.

## Capabilities

### New Capabilities
- `enemy-action-points`: Enemy AP economy, repeated AP-paid attacks, Raider behavior, and elite modifier display/stat effects.

### Modified Capabilities
- `adaptive-difficulty-director`: Spawn planning adds Raider weights from floor 3 and capped elite modifier eligibility from floor 4 based on challenge bonus and weak-player state.
- `character-stats-and-combat`: Enemy combat stats and turn behavior change from `move_range`-driven movement to AP-driven movement and attacks.

## Impact

- Affected scripts: `scripts/roguelike_enemy.gd`, `scripts/roguelike_game.gd`, and `scripts/roguelike_difficulty_director.gd`.
- Affected scene/runtime: `roguelike_game.tscn` and menu path that launches it, because runtime smoke testing should cover spawning and enemy turns through the existing gameplay scene.
- Affected specs: new enemy AP capability plus deltas for existing adaptive difficulty and combat behavior.
- No new external dependencies are expected.
