## Context

The roguelike already has a player AP economy, wait/defend actions, enemy combat stats, multiple enemy types, and an adaptive difficulty director. Enemy turn execution is still based on `move_range` in `scripts/roguelike_enemy.gd` and `scripts/roguelike_game.gd`, so enemy movement and attacking do not share the same AP model as the player. The difficulty director currently outputs enemy weights and challenge hints, which is the right integration point for introducing Raider availability and elite modifier chances.

## Goals / Non-Goals

**Goals:**
- Add enemy AP fields and use them as the enemy turn economy.
- Make enemy movement spend 1 AP per tile and enemy attacks spend `attack_ap_cost` AP.
- Allow repeated adjacent enemy attacks while AP remains.
- Introduce Raider as a high-AP melee/mobility threat available from floor 3.
- Add elite modifiers that alter enemy stats and display in names without adding AP bars.
- Keep difficulty director responsibilities to spawn planning data, not exact placement or tactical AI.

**Non-Goals:**
- No ranged attack behavior for Raider or any Archer-style enemy.
- No enemy AP UI bar or per-enemy AP visualization beyond existing status/name presentation.
- No overhaul of player AP, reward flow, map generation, or menu navigation.
- No new external dependency or save/migration system.

## Decisions

1. Use `max_ap`, `ap`, and `attack_ap_cost` on enemy data instead of continuing to rely on `move_range`.
   - Rationale: AP aligns enemy behavior with the existing player turn economy and enables mobility plus repeated attacks through one stat model.
   - Alternative considered: Keep `move_range` and add a separate multi-attack counter. This would duplicate turn-economy rules and make Raider/elite scaling less coherent.

2. Treat enemy movement as an AP loop over path steps, spending 1 AP per moved tile.
   - Rationale: This directly matches the requested rule and makes high-AP enemies naturally more mobile.
   - Alternative considered: Spend one AP for an entire path segment. This would preserve current `move_range` semantics too closely and make AP less meaningful.

3. Let adjacent enemies attack repeatedly while they can afford `attack_ap_cost`, with the suggested default cost of 2.
   - Rationale: This creates clear pressure from high-AP enemies while keeping the tuning knob explicit per type/modifier.
   - Alternative considered: Limit enemies to one attack per turn regardless of AP. This would make attack AP mostly cosmetic and reduce the impact of Swift/Raider tuning.

4. Model Raider as a melee high-AP enemy introduced by difficulty weights from floor 3.
   - Rationale: Raider replaces the Archer idea by threatening via movement and repeated AP-paid actions without adding ranged-combat complexity.
   - Alternative considered: Add ranged attacks. This is explicitly out of scope and would require new targeting, line-of-sight, and UI feedback requirements.

5. Apply elite modifiers at spawn time as stat adjustments plus display-name metadata.
   - Rationale: Spawn-time modification keeps enemy runtime behavior simple and makes names such as `Swift Raider` deterministic for UI display. Recommended modifiers are Swift (+AP), Fierce (+attack), Armored (+defense), and Vital (+HP).
   - Alternative considered: Let elites be separate enemy types in the director weights. This would multiply type entries and complicate tuning without adding behavioral variety.

6. Put elite eligibility and chance in the difficulty director plan.
   - Rationale: The director already evaluates floor number, challenge bonus, and `weak_player`, so it can cap elite pressure centrally. Use 0% when `weak_player` is true or floor is below 4, otherwise base 10% plus 5% per challenge bonus capped at 25%.
   - Alternative considered: Decide elite status entirely in enemy factory code. That would hide difficulty policy outside the director and make spawn planning harder to reason about.

## Risks / Trade-offs

- Enemy AP loops could produce long or overly punishing enemy phases if not bounded by current AP and affordable action checks. Mitigation: clamp AP fields to valid positive values, end each enemy turn when no legal AP-paid action remains, and cap elite chance.
- Repeated attacks can spike damage against weak players. Mitigation: gate elites off for weak players, tune attack AP cost to 2, and keep Raider/Swift introduction floor-gated.
- Replacing `move_range` may break existing assumptions in pathfinding or status text. Mitigation: update all direct `move_range` turn-economy references in enemy and game scripts, while preserving aggro/pathfinding occupancy rules.
- Elite display naming could be inconsistent if UI uses raw `enemy_type`. Mitigation: add a display-name accessor or stored display name and use it wherever enemy names are shown.
