## Context

The current roguelike implementation uses a one-action-per-turn model where movement and attacks advance directly into the monster phase. Player stats currently include `move_range`, and floor scaling is primarily tied to floor number in the gameplay and floor-generation flow. The requested change converts steps into a broader action point economy and adds an adaptive director that plans next-floor enemy and item pressure from the post-reward player state.

The implementation touches central run-loop, combat, item/reward, and procedural generation behavior. The design must preserve the existing lightweight roguelike architecture: `scripts/roguelike_game.gd` remains the orchestrator, enemy AI remains simple, item scripts remain responsible for pickup effects, and floor generation remains responsible for reachable placement.

## Goals / Non-Goals

**Goals:**
- Replace player `move_range` turn economy with `max_ap` and current AP, where player turns can contain multiple actions until AP is exhausted or explicitly spent by wait/defend/end turn.
- Make movement cost one AP per path step, attacks cost one AP, and approach+attack require enough AP for both movement and attack.
- Add a non-stacking defend state that consumes remaining AP, applies only during the next enemy phase, reduces incoming enemy damage, and clears before the next player turn.
- Expose AP, wait, and defend through the existing UI style.
- Convert existing movement-range rewards/items into max-AP rewards/items while safely clamping HP, AP, and other stats.
- Add a dedicated adaptive difficulty director script that produces next-floor spawn plans from floor number and current player stats after reward application.
- Keep difficulty fair with light pressure: stronger players receive modestly higher challenge, weak or low-HP players receive more support item bias, and floor-to-floor changes are capped.
- Update procedural generation so director counts and caps drive monster/item placement while preserving reachability for monsters, items, and stairs.

**Non-Goals:**
- Rewriting enemy AI into a more complex tactical system.
- Adding persistent metaprogression, save migration, or long-term profile state.
- Introducing external dependencies or engine plugins.
- Creating a full balancing simulation or data-driven content pipeline beyond the director spawn plan.
- Changing menu navigation, splash flow, or non-roguelike UI screens except as needed to expose AP/wait/defend during gameplay.

## Decisions

### 1. Store player AP in `player_stats`

Use `player_stats.max_ap` for maximum action points and `player_stats.ap` for current turn AP. The previous `move_range` meaning is retired for player turn economy and migrated to `max_ap` in rewards, item effects, UI text, and stat clamping.

Rationale: The existing code already centralizes player progression in `player_stats`, so storing AP there keeps reward/item/director logic simple and lets the difficulty director read one source of truth. Keeping current AP alongside max AP also makes UI refresh and turn-start reset explicit.

Alternative considered: Track current AP in standalone gameplay variables while keeping max AP in stats. This would reduce stat map churn but would split AP logic across two state containers and make item/reward clamping easier to miss.

### 2. Separate action completion from player-turn completion

Movement and attack resolution should spend AP and refresh UI, but they should only start monster turns when AP reaches zero. Wait, defend, and explicit end-turn behavior consume remaining AP and immediately start the enemy phase.

Rationale: This preserves the central state machine while making AP the deciding factor for phase transitions. It avoids accidental regressions where an individual move or attack still calls the old one-action end-turn path.

Alternative considered: Run a sub-state machine for each individual player action. That could help animations later, but it is unnecessary for this MVP and increases risk in the central gameplay script.

### 3. Treat approach+attack as one validated composite action

When the player selects or targets an enemy outside adjacency but reachable by moving adjacent first, validate the total AP cost as movement path steps plus one attack AP. If current AP is insufficient for both parts, reject the action before movement starts.

Rationale: Pre-validating the combined cost prevents partial movement that leaves the player unexpectedly short of AP for the intended attack, and it makes the UI/interaction rule testable.

Alternative considered: Allow approach movement whenever possible and attack only if AP remains. That is simpler but violates the selected objective that approach+attack requires the total combined AP.

### 4. Implement defend as a single enemy-phase flag

Defend consumes remaining AP, sets a non-stacking defend state for the next enemy phase, reduces incoming enemy damage during that phase, and clears after the enemy phase or at the start of the next player turn. Damage reduction should still respect the existing minimum-damage rule unless specs or balancing explicitly define a zero-damage guard.

Rationale: A phase-scoped flag is simple to reason about, avoids stacking exploits, and fits the existing enemy attack flow without changing enemy AI.

Alternative considered: Make defend a duration counter or stackable buff. That adds complexity and more balancing concerns than needed for the requested light tactical option.

### 5. Add a dedicated director script that returns a spawn plan

Create a new difficulty director script with a stable function that accepts `floor_number`, `player_stats`, and optionally the previous plan or previous challenge values, and returns a plain spawn plan dictionary/resource containing monster counts, item counts, enemy weight hints, support item bias, and any stat/challenge modifiers needed by generation/spawn code.

Rationale: A dedicated script keeps adaptive balancing out of procedural layout code and out of enemy AI. A simple data shape also makes the plan easy to validate, log, and test.

Alternative considered: Embed adaptive difficulty directly in the floor generator. That would reduce file count but would mix balancing decisions with map connectivity and placement responsibilities.

### 6. Compute the next-floor plan after rewards are applied

The next floor's director plan must be calculated only after the player selects and applies a floor-clear reward. New runs can use default stats to produce the floor-one plan.

Rationale: This ensures the director responds to actual player strength, including max AP rewards and HP recovery, and avoids stale pre-reward balance decisions.

Alternative considered: Precompute the next-floor plan when stairs appear. That is earlier in the flow but cannot account for the selected reward.

### 7. Cap floor-to-floor plan changes

The director should combine floor number and player strength into a challenge budget, then clamp changes against the previous or expected floor budget so monster/item counts and challenge modifiers do not spike sharply. Low HP or low effective strength should bias toward support items and avoid punitive monster increases.

Rationale: The requested style is fair with light pressure. Capping deltas prevents sudden difficulty cliffs while still letting strong players see modestly increased pressure.

Alternative considered: Scale directly from current player stats every floor. That is responsive but can overreact to a single reward or damage event and feel unfair.

### 8. Floor generator owns reachable placement and fallback count enforcement

The director decides requested counts and weights; the floor generator places the requested monsters/items on reachable floor cells and enforces fallback counts/caps if random generation fails. Accepted floors must have reachable player spawn, monsters, items, and eventual stairs.

Rationale: This preserves the generator's existing responsibility for connectivity and prevents the director from needing map-layout knowledge.

Alternative considered: Let the director choose exact spawn cells. That would overcomplicate the director and duplicate floor generator logic.

## Risks / Trade-offs

- Central turn-loop regression -> Mitigation: replace old end-turn calls behind movement/attack with AP-spend checks and add validation tasks around movement-with-AP-remaining and attack-with-AP-remaining.
- AP stat migration misses a `move_range` reference -> Mitigation: audit rewards, items, UI, stat clamps, and player stat initialization; validate that player-facing movement range text no longer appears for player upgrades.
- Defend damage reduction conflicts with minimum-damage combat rule -> Mitigation: specify that defend reduces incoming enemy damage while preserving existing combat safety, then validate actual behavior against the spec.
- Difficulty director overreacts to strong or weak player stats -> Mitigation: use capped per-floor deltas, bounded counts, and support item bias rather than aggressive enemy stat inflation.
- Generator fallback ignores director counts -> Mitigation: make fallback consume the same spawn plan counts/caps and add verification around fallback floors remaining reachable and bounded.
- UI becomes crowded with AP/wait/defend controls -> Mitigation: reuse existing UI style and layout patterns, prefer concise labels, and keep controls visible only in gameplay state if needed.
- Existing tests or manual validation assume one action ends the turn -> Mitigation: update validation scenarios around AP exhaustion and explicit wait/defend/end-turn behavior.
