# roguelike-game-loop Specification

## Purpose
TBD - created by archiving change add-roguelike-gameplay. Update Purpose after archive.
## Requirements
### Requirement: Run state machine
The game SHALL use explicit states for splash/menu, playing, reward selection, pause/menu, and game over, and normal gameplay input MUST only affect the run while the state is playing.

#### Scenario: Reward state blocks gameplay input
- **WHEN** the reward selection overlay is visible after the player steps on stairs
- **THEN** click movement, attacks, enemy turns, and item pickup resolution do not continue until a reward is selected

#### Scenario: Game over state blocks gameplay input
- **WHEN** the player's HP reaches zero and the game over overlay is visible
- **THEN** normal gameplay input no longer moves the player, attacks enemies, advances enemy turns, or changes floor state

### Requirement: Floor objective and stairs progression
The game SHALL require the player to defeat all monsters on the current floor before stairs appear, and stepping on reachable stairs SHALL open the reward selection flow for advancing to the next floor.

#### Scenario: Stairs appear after all monsters are defeated
- **WHEN** the last living monster on a floor is defeated
- **THEN** stairs appear on a reachable floor tile and the player remains on the current floor until stepping on them

#### Scenario: Stepping on stairs opens rewards
- **WHEN** the player moves onto the stairs tile after all monsters are defeated
- **THEN** the game enters reward selection and shows three upgrade choices

### Requirement: Infinite floor advancement
The game SHALL support advancing to a new procedurally generated floor after each reward selection without a fixed maximum floor count.

#### Scenario: Reward selection starts next floor
- **WHEN** the player selects one of the three floor-clear upgrades
- **THEN** the selected upgrade is applied, the floor counter increases by one, and a new floor is generated with the player alive

#### Scenario: Multiple floor transitions work in one run
- **WHEN** the player clears at least two floors and selects rewards after each floor
- **THEN** each transition creates a new playable floor without returning to the splash menu or resetting player progression

### Requirement: Game over flow
The game SHALL enter game over when player HP reaches zero and SHALL display a game over overlay with restart and main menu actions.

#### Scenario: Player death shows game over overlay
- **WHEN** enemy attacks reduce the player's HP to zero or below
- **THEN** the game state becomes game over and the game over overlay shows restart and main menu choices

#### Scenario: Restart from game over starts a clean run
- **WHEN** the player chooses Restart from the game over overlay
- **THEN** a new run starts at floor one with default player stats, no stale enemies, no stale items, and no stale stairs

