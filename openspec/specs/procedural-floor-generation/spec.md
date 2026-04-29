# procedural-floor-generation Specification

## Purpose
TBD - created by archiving change add-roguelike-gameplay. Update Purpose after archive.
## Requirements
### Requirement: Procedural floor generation
The game SHALL generate each gameplay floor procedurally at run start and after each floor-clear reward selection, using a difficulty director spawn plan to determine monster and item content for that floor.

#### Scenario: New run generates first floor
- **WHEN** the player starts a new game from the main menu
- **THEN** floor one is generated procedurally with a player spawn, director-planned monsters and items, and at least one reachable walkable area

#### Scenario: Next floor generates different floor state
- **WHEN** the player selects a reward after stepping on stairs
- **THEN** the previous floor's monsters, items, stairs, and transient highlights are cleared and replaced with a newly generated floor using a director plan based on updated player stats

### Requirement: Connectivity validation
The floor generator SHALL validate that player spawn, monster spawn positions, item positions, and stairs placement are reachable through walkable tiles, including all monsters and items placed from a director spawn plan.

#### Scenario: Generated content is reachable
- **WHEN** a floor is accepted by the generator
- **THEN** every monster spawn, item pickup, and eventual stairs tile is reachable from the player spawn through legal movement tiles

#### Scenario: Invalid generated floor is rejected
- **WHEN** a candidate floor contains disconnected required tiles
- **THEN** the generator rejects it and creates another candidate or uses a connected fallback layout

### Requirement: Bounded generation fallback
The generator MUST avoid infinite generation loops by using bounded retries and a connected fallback layout when random generation repeatedly fails.

#### Scenario: Random generation repeatedly fails
- **WHEN** random floor candidates fail connectivity validation through the retry limit
- **THEN** the game creates a known connected fallback floor and remains playable

### Requirement: Floor scaling
The game SHALL scale floor challenge modestly as floor number increases by using a difficulty director plan that adjusts monster count, monster challenge hints, item opportunities, support item bias, or map size within MVP-safe limits.

#### Scenario: Later floor remains playable
- **WHEN** the player advances to a later floor
- **THEN** the generated floor has valid reachable content and challenge values derived from floor number and current player stats without producing impossible layouts

### Requirement: Director-based floor content counts
The floor generator SHALL accept and apply a difficulty director spawn plan so monster and item placement counts follow the plan within safe generator caps and fallback limits.

#### Scenario: Generator uses director counts
- **WHEN** a new floor is generated with a director spawn plan
- **THEN** the generator attempts to place monster and item cells according to the plan's requested counts and allowed caps

#### Scenario: Fallback respects plan bounds
- **WHEN** random floor generation fails and the connected fallback layout is used
- **THEN** fallback monster and item placement respects the director plan counts or documented safe capped reductions rather than reverting to unrelated hard-coded counts

### Requirement: Director-based enemy and item spawn hints
The floor generation and spawn flow SHALL use director plan hints for enemy type or challenge weighting and item support bias while keeping enemy creation and AI simple.

#### Scenario: Enemy spawn uses plan hints
- **WHEN** enemies are spawned for a generated floor
- **THEN** enemy type selection or simple stat/challenge settings reflect the director plan without requiring complex AI changes

#### Scenario: Item spawn uses support bias
- **WHEN** items are spawned for a generated floor and the director plan contains support item bias
- **THEN** item selection favors support or recovery effects according to that bias within available item types

