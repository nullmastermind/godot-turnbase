## 2026-04-29 Round 1 (from apply auto-verify)

### Verifier
- Fixed: Extracted procedural floor candidate generation, fallback generation, connectivity validation, and spawn-distance selection from `scripts/roguelike_game.gd` into `scripts/roguelike_floor_generator.gd` to reduce the gameplay scene controller's monolithic risk while preserving the existing generated floor data contract.
- Fixed: Updated reachable monster/item placement filtering to compare against the candidate spawn/start cell passed into `choose_reachable_cells()`, rather than the previous floor's `player_cell`.
