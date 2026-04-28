# items-and-upgrades Specification

## Purpose
TBD - created by archiving change add-roguelike-gameplay. Update Purpose after archive.
## Requirements
### Requirement: Random item pickups
The game SHALL spawn random item pickups on reachable floor tiles, and each pickup SHALL apply an immediate stat or heal effect when collected by the player.

#### Scenario: Player collects item
- **WHEN** the player moves onto a tile containing an item pickup
- **THEN** the item effect is applied immediately and the item is removed from the floor

#### Scenario: Item modifies player state
- **WHEN** an item effect is applied
- **THEN** at least one player value such as `hp`, `max_hp`, `attack`, `defense`, or `move_range` changes according to the item effect

### Requirement: Item script/class
Each pickup SHALL be represented by an item script/class that defines its effect type, display information, and application behavior.

#### Scenario: Item has defined effect
- **WHEN** an item pickup is spawned
- **THEN** it has an effect that can be applied to the player without relying on hard-coded per-tile special cases in the main gameplay loop

### Requirement: Floor-clear upgrade choices
After stepping on stairs, the game SHALL present exactly three random upgrade choices that can affect movement range, attack, defense, max HP, or HP recovery.

#### Scenario: Three choices shown
- **WHEN** the player steps on stairs after clearing all monsters
- **THEN** the reward overlay displays exactly three selectable upgrade choices

#### Scenario: Upgrade choice applies once
- **WHEN** the player selects one upgrade choice
- **THEN** only that selected upgrade is applied once before the next floor starts

### Requirement: Reward selection safety
The game SHALL prevent reward choices from producing invalid player stats.

#### Scenario: Upgrade maintains valid stats
- **WHEN** any reward upgrade is applied
- **THEN** `max_hp` remains positive, `hp` remains between zero and `max_hp`, `attack` remains positive, `defense` remains non-negative, and `move_range` remains positive

