# menu-navigation Specification

## Purpose
TBD - created by archiving change add-roguelike-gameplay. Update Purpose after archive.
## Requirements
### Requirement: Splash main menu
The game SHALL open to a splash/main menu scene with Start, How to Play, and Exit actions.

#### Scenario: Main menu is first screen
- **WHEN** the project runs from the configured main scene
- **THEN** the player sees the splash/main menu before gameplay begins

#### Scenario: Start begins gameplay
- **WHEN** the player activates Start from the main menu
- **THEN** a clean new gameplay run starts at floor one

#### Scenario: How to Play displays instructions
- **WHEN** the player activates How to Play from the main menu
- **THEN** the game displays concise instructions explaining movement, combat, items, stairs, upgrades, and game over

#### Scenario: Exit quits from main menu
- **WHEN** the player activates Exit from the main menu
- **THEN** the game requests application quit through Godot's quit flow

### Requirement: Pause or in-game menu
The gameplay scene SHALL provide an in-game pause/menu state that lets the player resume, restart, or return to the main menu.

#### Scenario: Pause menu blocks gameplay
- **WHEN** the in-game menu is open
- **THEN** normal gameplay input is blocked until the player resumes, restarts, or returns to the main menu

#### Scenario: Resume returns to playing
- **WHEN** the player chooses Resume from the in-game menu
- **THEN** the gameplay scene returns to the playing state without resetting the current floor

### Requirement: Return to main menu resets run state
Returning to the main menu from gameplay or game over SHALL discard the current run so the next Start begins cleanly.

#### Scenario: Main menu return clears run
- **WHEN** the player returns to the main menu from an active or game over run and then chooses Start
- **THEN** the new gameplay run starts at floor one with default player stats and without stale enemies, items, stairs, reward choices, or overlays

### Requirement: Project entry scene
The project SHALL configure its run main scene to the new splash/main menu scene for the completed MVP.

#### Scenario: Running project opens menu
- **WHEN** the Godot project is launched normally
- **THEN** the configured main scene loads the splash/main menu rather than the old isometric demo scene directly

