## MODIFIED Requirements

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
