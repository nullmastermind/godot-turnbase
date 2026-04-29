# character-stats-and-combat Specification

## Purpose
TBD - created by archiving change add-roguelike-gameplay. Update Purpose after archive.
## Requirements
### Requirement: Player combat stats
The player SHALL have `max_hp`, `hp`, `attack`, `defense`, `max_ap`, and current `ap` stats that affect survivability, damage, and legal player turn actions.

#### Scenario: Player movement uses current AP
- **WHEN** the player selects a reachable destination within current AP
- **THEN** the player moves along the valid path, spends one AP per tile/path step, and the turn can continue if AP remains

#### Scenario: Player cannot exceed current AP
- **WHEN** the player selects a destination beyond current AP for the current turn
- **THEN** the destination is not accepted as a legal move

### Requirement: Enemy combat stats and types
Each monster SHALL be represented by an enemy script/class with `hp`, `max_hp`, `attack`, `defense`, `max_ap`, current `ap`, `attack_ap_cost`, and `aggro_range`, and the game SHALL support multiple enemy stat profiles or types.

#### Scenario: Enemy spawns with stats
- **WHEN** a monster is spawned on a floor
- **THEN** it has valid positive `max_hp`, current `hp`, `attack`, `max_ap`, current `ap`, `attack_ap_cost`, and `aggro_range` values, plus a valid `defense` value

#### Scenario: Enemy type affects behavior or difficulty
- **WHEN** different enemy types spawn on a floor
- **THEN** their stat profiles differ in at least one gameplay-relevant value

### Requirement: Combat damage resolution
Combat SHALL use attack and defense stats to reduce target HP, a successful attack MUST deal valid damage, player defend state SHALL reduce incoming enemy-phase damage without stacking or persisting beyond the defended enemy phase, and enemy attacks MUST spend enemy attack AP when executed during the enemy phase.

#### Scenario: Player attacks enemy
- **WHEN** the player attacks an enemy in a legal attack situation and has enough current AP for the attack cost
- **THEN** the enemy HP is reduced by damage derived from player attack and enemy defense, with a minimum of one damage, and the player spends one AP

#### Scenario: Enemy attacks player
- **WHEN** an enemy attacks the player in a legal attack situation while the player is not defending and has enough current AP for its enemy attack AP cost
- **THEN** the player HP is reduced by damage derived from enemy attack and player defense, with a minimum of one damage, and the enemy spends its attack AP cost

#### Scenario: Enemy attacks defending player
- **WHEN** an enemy attacks the player during an enemy phase started by defend and has enough current AP for its enemy attack AP cost
- **THEN** the player HP is reduced by damage derived from enemy attack, player defense, and the defend reduction, the enemy spends its attack AP cost, and the defend state does not stack per attacker

### Requirement: Enemy pathfinding
Enemies SHALL use grid pathfinding toward the player when the player is within `aggro_range` and reachable, while respecting blocked and occupied tiles, and enemy movement during enemy turns MUST spend one enemy AP per tile moved.

#### Scenario: Enemy pathfinds around obstacle
- **WHEN** the player is within an enemy's `aggro_range` and an obstacle blocks the direct route
- **THEN** the enemy moves along a valid path around the obstacle instead of greedily stepping into the blocked route

#### Scenario: Enemy respects occupied tiles
- **WHEN** an enemy path would pass through another occupied actor tile
- **THEN** the enemy chooses a legal alternative step or waits rather than occupying the same tile

#### Scenario: Enemy path movement spends AP
- **WHEN** an enemy moves along a valid path during its turn
- **THEN** it moves no more tiles than its current enemy AP allows and spends one AP for each tile moved

### Requirement: HP bars
The game SHALL display HP bars for the player and visible enemies, and the bars MUST update when HP changes.

#### Scenario: Player HP bar updates after damage
- **WHEN** the player takes damage
- **THEN** the player HP bar reflects the reduced current HP relative to `max_hp`

#### Scenario: Enemy HP bar updates after damage
- **WHEN** an enemy takes damage but remains alive
- **THEN** that enemy's HP bar reflects the reduced current HP relative to `max_hp`

### Requirement: Player action point stats
The player SHALL have `max_ap` and current `ap` stats that govern legal player movement and attack actions during the player phase, replacing player `move_range` as the player turn economy stat.

#### Scenario: Player movement uses current AP
- **WHEN** the player selects a reachable destination with a valid path length less than or equal to current AP
- **THEN** the player moves along the valid path and spends one AP per tile/path step

#### Scenario: Player cannot exceed current AP for movement
- **WHEN** the player selects a destination whose valid path length exceeds current AP
- **THEN** the destination is not accepted as a legal move and current AP is unchanged

#### Scenario: Current AP is clamped safely
- **WHEN** current AP is initialized, refreshed, spent, or affected by a stat change
- **THEN** current AP remains between zero and `max_ap`, and `max_ap` remains positive

### Requirement: Player attack AP cost
Player attacks SHALL cost one AP, and the game MUST reject adjacent or approach+attack attempts that cannot be fully paid by current AP before the action starts.

#### Scenario: Adjacent attack requires AP
- **WHEN** the player targets an adjacent enemy with current AP of at least one
- **THEN** the player attacks the enemy and spends one AP

#### Scenario: Adjacent attack rejected without AP
- **WHEN** the player targets an adjacent enemy with current AP below the attack cost
- **THEN** the attack is not performed and no enemy HP changes

#### Scenario: Approach and attack requires total AP
- **WHEN** the player targets an enemy that requires movement to become adjacent before attacking
- **THEN** the action is legal only if current AP is at least the movement path cost plus one attack AP

#### Scenario: Insufficient AP rejects approach and attack
- **WHEN** the player targets an enemy and current AP is enough to move part or all of the way but not enough for both approach movement and one attack AP
- **THEN** the approach+attack action is rejected before movement starts and current AP is unchanged

### Requirement: Defend damage mitigation
Defend SHALL reduce incoming enemy damage during the next enemy phase only, MUST NOT stack, and MUST clear after that enemy phase or before the next player turn begins.

#### Scenario: Defend reduces next enemy phase damage
- **WHEN** the player is defending and an enemy attacks during the following enemy phase
- **THEN** incoming damage is reduced according to the defend rule while preserving valid combat damage resolution

#### Scenario: Defend clears after enemy phase
- **WHEN** the enemy phase following a defend action completes
- **THEN** the defend state is cleared before the next player turn accepts input

#### Scenario: Defend does not persist into later phases
- **WHEN** the player defended on a prior turn but did not choose defend for the current enemy phase
- **THEN** enemy attacks are resolved without the defend damage reduction

