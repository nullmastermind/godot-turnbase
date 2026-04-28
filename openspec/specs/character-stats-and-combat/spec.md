# character-stats-and-combat Specification

## Purpose
TBD - created by archiving change add-roguelike-gameplay. Update Purpose after archive.
## Requirements
### Requirement: Player combat stats
The player SHALL have `max_hp`, `hp`, `attack`, `defense`, and `move_range` stats that affect survivability, damage, and legal movement distance.

#### Scenario: Player movement uses move range
- **WHEN** the player selects a reachable destination within `move_range`
- **THEN** the player moves along the valid path and the turn can advance

#### Scenario: Player cannot exceed move range
- **WHEN** the player selects a destination beyond `move_range` for the current turn
- **THEN** the destination is not accepted as a legal move

### Requirement: Enemy combat stats and types
Each monster SHALL be represented by an enemy script/class with `hp`, `max_hp`, `attack`, `defense`, `move_range`, and `aggro_range`, and the game SHALL support multiple enemy stat profiles or types.

#### Scenario: Enemy spawns with stats
- **WHEN** a monster is spawned on a floor
- **THEN** it has valid positive `max_hp`, current `hp`, `attack`, `defense`, `move_range`, and `aggro_range` values

#### Scenario: Enemy type affects behavior or difficulty
- **WHEN** different enemy types spawn on a floor
- **THEN** their stat profiles differ in at least one gameplay-relevant value

### Requirement: Combat damage resolution
Combat SHALL use attack and defense stats to reduce target HP, and a successful attack MUST deal at least one damage.

#### Scenario: Player attacks enemy
- **WHEN** the player attacks an enemy in a legal attack situation
- **THEN** the enemy HP is reduced by damage derived from player attack and enemy defense, with a minimum of one damage

#### Scenario: Enemy attacks player
- **WHEN** an enemy attacks the player in a legal attack situation
- **THEN** the player HP is reduced by damage derived from enemy attack and player defense, with a minimum of one damage

### Requirement: Enemy pathfinding
Enemies SHALL use grid pathfinding toward the player when the player is within `aggro_range` and reachable, while respecting blocked and occupied tiles.

#### Scenario: Enemy pathfinds around obstacle
- **WHEN** the player is within an enemy's `aggro_range` and an obstacle blocks the direct route
- **THEN** the enemy moves along a valid path around the obstacle instead of greedily stepping into the blocked route

#### Scenario: Enemy respects occupied tiles
- **WHEN** an enemy path would pass through another occupied actor tile
- **THEN** the enemy chooses a legal alternative step or waits rather than occupying the same tile

### Requirement: HP bars
The game SHALL display HP bars for the player and visible enemies, and the bars MUST update when HP changes.

#### Scenario: Player HP bar updates after damage
- **WHEN** the player takes damage
- **THEN** the player HP bar reflects the reduced current HP relative to `max_hp`

#### Scenario: Enemy HP bar updates after damage
- **WHEN** an enemy takes damage but remains alive
- **THEN** that enemy's HP bar reflects the reduced current HP relative to `max_hp`

