# adaptive-difficulty-director Specification

## Purpose
TBD - created by archiving change add-action-points-difficulty-director. Update Purpose after archive.
## Requirements
### Requirement: Adaptive spawn planning
The difficulty director SHALL output a spawn plan for a floor based on `floor_number` and current `player_stats`, including monster count, item count, enemy weighting or challenge hints, and support item bias.

#### Scenario: Director creates spawn plan
- **WHEN** the game requests a difficulty plan with a floor number and valid player stats
- **THEN** the director returns a valid spawn plan with bounded monster counts, bounded item counts, and any enemy or item weighting data required by floor generation

#### Scenario: Plan uses post-reward stats
- **WHEN** the player selects a floor-clear reward before advancing to the next floor
- **THEN** the director calculates the next floor plan from the player stats after that reward has been applied

### Requirement: Fair light-pressure scaling
The difficulty director SHALL increase challenge modestly for stronger players, reduce pressure or increase support item bias for weak or low-HP players, and cap floor-to-floor changes to avoid sudden spikes.

#### Scenario: Stronger player receives modest pressure
- **WHEN** the director compares a stronger-than-baseline player state for the next floor
- **THEN** the resulting plan increases challenge only within configured count and scaling caps

#### Scenario: Weak player receives support bias
- **WHEN** the director receives player stats indicating low HP, weak combat power, or low survivability for the next floor
- **THEN** the resulting plan avoids punitive challenge increases and biases item opportunities toward support or recovery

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
- **THEN** enemy challenge is adjusted through counts, type selection, or simple stat/challenge hints without requiring new tactical enemy AI behavior

