## Context

The project is a Godot 4.6 isometric demo whose current main scene is `res://iso_demo.tscn`. The existing gameplay is concentrated in `scripts/iso_demo_game.gd`, where one `Node2D` script draws the isometric grid, player, enemies, path highlights, feedback, UI, click movement, BFS player pathfinding, greedy enemy movement, and combat.

The feature should turn this prototype into a complete but minimal roguelike loop. The implementation must be split into multiple scenes/scripts immediately: a menu scene, a game scene, an enemy class/script, and an item class/script. Before implementation edits to existing symbols, the apply agent must run GitNexus impact analysis and report blast radius as required by the repository instructions.

## Goals / Non-Goals

**Goals:**

- Provide a playable MVP with a main menu, gameplay scene, infinite floor progression, item pickups, upgrade rewards, HP bars, smarter monsters, game over, restart, and main-menu return.
- Keep the game objectively verifiable through clear state transitions and visible UI feedback.
- Separate responsibilities across scenes/scripts so future gameplay work does not expand the current monolithic demo script.
- Preserve the isometric click-to-move tactical feel from the prototype while replacing the single-floor demo loop with a full run loop.

**Non-Goals:**

- Do not build a full content pipeline, save system, inventory system, character classes, or complex AI behavior trees for the MVP.
- Do not add external runtime dependencies.
- Do not require hand-authored floor maps for progression; procedural generation is required.
- Do not implement code during this spec phase.

## Decisions

### Split into scene-level responsibilities

Create a splash/main menu scene and a separate gameplay scene. The gameplay scene should own run/floor state and coordinate grid generation, actors, items, UI overlays, rewards, and game over. Enemy and item behavior should live in their own scripts/classes.

Rationale: The current script already mixes rendering, state, UI, movement, and combat. Splitting now reduces risk as the roguelike loop adds multiple interacting systems.

Alternative considered: Extend `scripts/iso_demo_game.gd` in place. This is faster initially but would make the MVP harder to verify and maintain.

### Use explicit game states

Represent runtime flow with explicit states: splash/menu, playing, reward selection, pause/menu, and game over. Input handling and UI visibility must be gated by the current state.

Rationale: Reward selection, pause/menu, and game over all need to block normal movement/combat input. Explicit states make reset and transition behavior testable.

Alternative considered: Infer state from overlay visibility. This is less reliable and makes clean reset harder to validate.

### Generate one validated floor at a time

Each floor should be generated procedurally when the run starts or the player accepts a floor-clear upgrade. The generator must validate connectivity between player spawn, monsters, items, and eventual stair placement. If validation fails, regenerate within a bounded retry loop and fall back to a simple connected layout if needed.

Rationale: Infinite levels require generation to be repeatable and safe, but MVP scope does not need persistent previous floors.

Alternative considered: Use prebuilt maps. This would not satisfy infinite floor progression.

### Gate next floor behind stairs and reward choice

After all monsters are defeated, stairs appear on a reachable tile. When the player steps on stairs, gameplay enters reward selection and presents exactly three random stat upgrades. Choosing one applies it and starts the next floor.

Rationale: This gives each floor a clear objective and a verifiable progression moment.

Alternative considered: Immediately show rewards when monsters die. The confirmed decision requires stairs and makes level completion spatially visible.

### Keep stats compact and deterministic enough to verify

Use the minimum stat set: player `max_hp`, `hp`, `attack`, `defense`, and `move_range`; enemies `hp`, `max_hp`, `attack`, `defense`, `move_range`, and `aggro_range`. Combat damage should always deal at least one damage when an attack lands.

Rationale: A compact stat model supports visible upgrades and monster variation without over-engineering.

Alternative considered: Add speed, crits, armor types, or resistances. These increase complexity without being needed for MVP verification.

### Pathfind monsters toward the player

Enemy turns should use grid pathfinding toward the player when the player is within aggro range and reachable. Enemies outside aggro range can idle or use simple limited movement. Monster movement must respect blocked tiles and occupied tiles.

Rationale: This directly improves the current greedy movement while keeping AI understandable and testable.

Alternative considered: Full tactical AI with target scoring. This is beyond MVP.

## Risks / Trade-offs

- Existing demo coupling could make extraction risky -> Run GitNexus impact analysis before editing existing symbols and keep changes incremental.
- Procedural generation can create invalid or unfair maps -> Validate connectivity and provide a fallback connected layout.
- Infinite scaling can become unbalanced -> Use modest floor-based stat/count scaling and ensure early floors are playable.
- UI generated entirely in code can become hard to maintain -> Prefer scene nodes for menu/overlays where practical, with scripts controlling state.
- Restart/main-menu flows can leak state across runs -> Centralize run state initialization and require tests that restart from game over and from menu.
