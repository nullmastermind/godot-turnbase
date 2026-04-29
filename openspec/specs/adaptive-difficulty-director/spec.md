# adaptive-difficulty-director Specification

## Purpose
TBD - created by archiving change add-action-points-difficulty-director. Update Purpose after archive.
## Requirements
### Requirement: Adaptive spawn planning
The difficulty director SHALL output a spawn plan for a floor based on `floor_number` and current `player_stats`, including monster count, item count, enemy weighting, elite modifier chance or eligibility data, challenge hints, and support item bias.

#### Scenario: Director creates spawn plan
- **WHEN** the game requests a difficulty plan with a floor number and valid player stats
- **THEN** the director returns a valid spawn plan with bounded monster counts, bounded item counts, enemy weighting data including any floor-eligible enemy types, elite modifier chance or eligibility data, and any item weighting data required by floor generation

#### Scenario: Plan uses post-reward stats
- **WHEN** the player selects a floor-clear reward before advancing to the next floor
- **THEN** the director calculates the next floor plan from the player stats after that reward has been applied

### Requirement: Fair light-pressure scaling
The difficulty director SHALL increase challenge modestly for stronger players, reduce pressure or increase support item bias for weak or low-HP players, gate elite modifiers off for weak players, and cap floor-to-floor changes to avoid sudden spikes.

#### Scenario: Stronger player receives modest pressure
- **WHEN** the director compares a stronger-than-baseline player state for the next floor
- **THEN** the resulting plan increases challenge only within configured count, elite chance, and scaling caps

#### Scenario: Weak player receives support bias
- **WHEN** the director receives player stats indicating low HP, weak combat power, or low survivability for the next floor
- **THEN** the resulting plan avoids punitive challenge increases, sets elite modifier chance to zero, and biases item opportunities toward support or recovery

#### Scenario: Floor-to-floor scaling is capped
- **WHEN** the director produces plans for consecutive floors
- **THEN** changes to monster count, item count, and challenge modifiers remain within capped floor-to-floor deltas

### Requirement: Director integration boundaries
The difficulty director SHALL provide planning data only and MUST NOT require complex enemy AI changes or direct map cell placement responsibilities.

#### Scenario: Director does not choose exact spawn cells
- **WHEN** the director returns a spawn plan
- **THEN** the plan contains counts and weighting data, while the floor generator remains responsible for selecting reachable placement cells

#### Scenario: Director does not overcomplicate enemy behavior
- **WHEN** enemies are spawned from a director plan
- **THEN** enemy challenge is adjusted through counts, type selection, AP/stat profiles, or simple elite stat modifiers without requiring new tactical enemy AI behavior

### Requirement: Raider spawn weighting
The difficulty director SHALL include Raider enemy weighting only for floor 3 and later so Raiders become available as a mobility/AP threat after the earliest floors.

#### Scenario: Raider excluded before floor three
- **WHEN** the director creates a spawn plan for floor 1 or floor 2
- **THEN** the enemy weights do not include Raider as a selectable enemy type

#### Scenario: Raider included from floor three
- **WHEN** the director creates a spawn plan for floor 3 or later
- **THEN** the enemy weights include Raider with a valid positive weight appropriate for the current floor and challenge state

### Requirement: Elite modifier chance
The difficulty director SHALL expose an elite modifier chance of 0% before floor 4, 0% when `weak_player` is true, and otherwise 10% plus 5% per `challenge_bonus`, capped at 25%.

#### Scenario: Elite chance is zero before floor four
- **WHEN** the director creates a spawn plan for a floor below 4
- **THEN** the elite modifier chance is zero regardless of challenge bonus

#### Scenario: Elite chance is zero for weak player
- **WHEN** the director creates a spawn plan and `weak_player` is true
- **THEN** the elite modifier chance is zero regardless of floor number or challenge bonus

#### Scenario: Elite chance scales and caps
- **WHEN** the director creates a spawn plan for floor 4 or later with `weak_player` false
- **THEN** the elite modifier chance is 10% plus 5% per challenge bonus and never exceeds 25%

