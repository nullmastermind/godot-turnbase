# enemy-action-points Specification

## Purpose
TBD - created by archiving change add-enemy-ap-system. Update Purpose after archive.
## Requirements
### Requirement: Enemy AP stats
Each enemy SHALL have `max_ap`, current `ap`, and `attack_ap_cost` stats, with valid positive maximum AP and attack AP cost values, and current AP MUST be clamped between zero and `max_ap` whenever initialized, refreshed, spent, or modified.

#### Scenario: Enemy spawns with AP stats
- **WHEN** an enemy is created for a floor
- **THEN** it has positive `max_ap`, current `ap` no greater than `max_ap`, and positive `attack_ap_cost`

#### Scenario: Enemy AP refreshes for its turn
- **WHEN** an enemy begins its enemy-phase action sequence
- **THEN** its current AP is set to `max_ap` before it moves or attacks

#### Scenario: Enemy AP remains clamped
- **WHEN** enemy AP is initialized, refreshed, spent, or changed by an elite modifier
- **THEN** current AP remains between zero and `max_ap`, and `max_ap` remains positive

### Requirement: Enemy AP movement and attacks
Enemy movement SHALL cost one enemy AP per moved tile, enemy attacks SHALL cost `attack_ap_cost`, and an enemy MUST continue taking legal AP-paid actions during its turn while AP remains and a legal movement or attack is available.

#### Scenario: Enemy movement spends AP per tile
- **WHEN** an enemy moves along a valid path during its turn
- **THEN** it spends one AP for each tile moved and cannot move more tiles than its current AP allows

#### Scenario: Enemy repeats attacks while AP remains
- **WHEN** an enemy is adjacent to the player and has enough current AP to pay `attack_ap_cost` after an attack
- **THEN** it may attack again during the same enemy turn after spending the attack AP cost for each attack

#### Scenario: Enemy stops when it cannot afford an action
- **WHEN** an enemy is adjacent to the player but current AP is below `attack_ap_cost`
- **THEN** it does not attack again during that turn

#### Scenario: Enemy preserves pathfinding constraints
- **WHEN** an enemy spends AP to move toward the player
- **THEN** each moved tile respects blocked tiles, occupied actor tiles, aggro behavior, and reachable path constraints

### Requirement: Raider enemy type
The game SHALL support a Raider enemy type that threatens the player through higher AP and melee mobility rather than ranged attacks.

#### Scenario: Raider spawns with high AP profile
- **WHEN** a Raider enemy is created
- **THEN** it has an enemy AP profile with higher mobility potential than a basic Grunt and uses melee movement and attack rules

#### Scenario: Raider has no ranged attack behavior
- **WHEN** a Raider takes its enemy turn while not adjacent to the player
- **THEN** it uses AP to move toward the player if pathfinding permits and does not perform a ranged attack

### Requirement: Elite enemy modifiers
The game SHALL support elite modifiers that can adjust enemy stats and display as part of the enemy name, including Swift for increased AP, Fierce for increased attack, Armored for increased defense, and Vital for increased HP.

#### Scenario: Elite modifier adjusts stats
- **WHEN** an enemy is spawned with an elite modifier
- **THEN** the modifier applies its configured stat change to that enemy before combat begins

#### Scenario: Elite display name includes modifier
- **WHEN** the UI displays an enemy name for an elite enemy
- **THEN** the name includes the modifier before the base type, such as `Swift Raider` or `Fierce Brute`

#### Scenario: Non-elite display name remains base type
- **WHEN** the UI displays an enemy name for a non-elite enemy
- **THEN** the name uses the base enemy type without an elite prefix

#### Scenario: Enemy UI does not show AP bar
- **WHEN** an enemy is visible during gameplay
- **THEN** the UI shows the supported enemy name and HP presentation without adding an enemy AP bar
