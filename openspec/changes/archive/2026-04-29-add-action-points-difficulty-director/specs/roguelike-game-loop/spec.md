## ADDED Requirements

### Requirement: Player AP turn economy
The game SHALL start each player turn by setting current AP to the player's `max_ap`, and normal movement or attack actions MUST spend AP without ending the player phase while AP remains.

#### Scenario: New player turn refreshes AP
- **WHEN** a new player turn begins after run start or after the enemy phase completes
- **THEN** current AP equals `max_ap` and gameplay input is accepted while the run state is playing

#### Scenario: Action with remaining AP keeps player phase active
- **WHEN** the player completes a legal movement or attack and current AP remains above zero
- **THEN** the run remains in playing state and monsters do not start their turn yet

#### Scenario: AP exhaustion starts enemy phase
- **WHEN** a legal movement or attack reduces current AP to zero
- **THEN** the player phase ends and the monster turn sequence starts

### Requirement: Wait and defend turn actions
The game SHALL expose wait and defend actions during gameplay; wait MUST consume remaining AP and start the monster phase, while defend MUST consume remaining AP, set the defend state for the next monster phase, and then start the monster phase.

#### Scenario: Wait ends player phase
- **WHEN** the player chooses wait with any current AP above zero
- **THEN** current AP becomes zero and the monster turn sequence starts without moving or attacking

#### Scenario: Defend ends player phase with defend state
- **WHEN** the player chooses defend with any current AP above zero
- **THEN** current AP becomes zero, the player is marked defending for the next monster phase, and the monster turn sequence starts

#### Scenario: Defend does not stack
- **WHEN** the player chooses defend on multiple separate player turns
- **THEN** only one defend state applies during each following monster phase and no additional stacked damage reduction carries over

### Requirement: AP gameplay UI
The gameplay UI SHALL show current AP and max AP and SHALL expose wait and defend actions clearly using the existing UI style.

#### Scenario: AP display updates after spending AP
- **WHEN** player AP changes because of movement, attack, wait, defend, turn refresh, reward, or item effect
- **THEN** the gameplay UI displays the current AP and max AP values accurately

#### Scenario: Wait and defend controls are visible during gameplay
- **WHEN** the run state is playing and it is the player phase
- **THEN** wait and defend actions are clearly available using controls that match the existing UI style

## MODIFIED Requirements

### Requirement: Infinite floor advancement
The game SHALL support advancing to a new procedurally generated floor after each reward selection without a fixed maximum floor count, and the next floor difficulty plan MUST be calculated after the selected reward is applied to current player stats.

#### Scenario: Reward selection starts next floor
- **WHEN** the player selects one of the three floor-clear upgrades
- **THEN** the selected upgrade is applied, the floor counter increases by one, a difficulty plan is calculated from the updated player stats, and a new floor is generated with the player alive

#### Scenario: Multiple floor transitions work in one run
- **WHEN** the player clears at least two floors and selects rewards after each floor
- **THEN** each transition creates a new playable floor without returning to the splash menu or resetting player progression
