## 1. Player AP State and Turn Flow

- [x] 1.1 Replace player `move_range` turn-economy initialization with `max_ap` and current `ap` in the player stats setup.
- [x] 1.2 Add turn-start AP refresh so each new player turn sets current AP to `max_ap` and clears stale defend state.
- [x] 1.3 Refactor movement completion to spend one AP per tile/path step and keep the player phase active while AP remains.
- [x] 1.4 Refactor attack completion to spend one AP and keep the player phase active while AP remains.
- [x] 1.5 Ensure monster turns start only when AP reaches zero or when the player chooses wait, defend, or explicit end-turn. ← (verify: movement or attack with AP remaining leaves the game in PLAYING and does not start monsters immediately)

## 2. Movement, Attack, Wait, and Defend Rules

- [x] 2.1 Reject movement before it starts when selected path length exceeds current AP.
- [x] 2.2 Require at least one current AP for adjacent attacks and reject attacks without changing enemy HP when AP is insufficient.
- [x] 2.3 Validate approach+attack as total movement path cost plus one attack AP before movement starts.
- [x] 2.4 Add wait behavior that consumes all remaining AP and starts the monster phase.
- [x] 2.5 Add defend behavior that consumes all remaining AP, sets a non-stacking next-enemy-phase defend state, and starts the monster phase.
- [x] 2.6 Apply defend damage reduction to incoming enemy attacks, then clear defend after the enemy phase or before the next player turn. ← (verify: defend reduces only next enemy-phase damage, does not stack, and does not persist into later phases)

## 3. UI, Items, Rewards, and Stat Safety

- [x] 3.1 Update gameplay UI to display current AP and max AP and refresh it whenever AP or max AP changes.
- [x] 3.2 Add clear wait and defend UI actions using the existing gameplay UI style.
- [x] 3.3 Convert movement-range reward options to max-AP reward options and update player-facing labels/descriptions.
- [x] 3.4 Convert movement-range item effects to max-AP item effects and update item display information.
- [x] 3.5 Update stat clamping so `max_hp`, `hp`, `attack`, `defense`, `max_ap`, and current `ap` remain valid after initialization, item pickup, reward selection, AP spending, and floor transitions. ← (verify: no remaining player-facing reward/item/stat path relies on `move_range`, and AP clamps safely after every stat change)

## 4. Adaptive Difficulty Director

- [x] 4.1 Add a new difficulty director script that accepts `floor_number` and current `player_stats` and returns a plain spawn plan.
- [x] 4.2 Include bounded monster count, item count, enemy weighting or challenge hints, and support item bias in the spawn plan.
- [x] 4.3 Calculate stronger-player pressure modestly from effective player strength, including AP, attack, defense, max HP, and current HP.
- [x] 4.4 Bias weak or low-HP player plans toward support/recovery items and avoid punitive challenge increases.
- [x] 4.5 Cap floor-to-floor changes in counts and challenge modifiers so difficulty changes remain fair and light-pressure. ← (verify: consecutive floor plans cannot spike monster counts/challenge beyond configured caps, and low-HP plans increase support bias)

## 5. Floor Generation and Spawn Integration

- [x] 5.1 Generate the next floor's director plan after the selected reward has been applied to current player stats.
- [x] 5.2 Pass the director spawn plan into floor generation and use it for monster and item counts.
- [x] 5.3 Apply director enemy weighting or simple challenge hints during enemy creation without adding complex enemy AI.
- [x] 5.4 Apply director support item bias during item selection where available.
- [x] 5.5 Update random generation and connected fallback placement so monster/item counts respect the director plan or documented safe capped reductions.
- [x] 5.6 Validate accepted generated floors keep player spawn, all monsters, all items, and eventual stairs reachable. ← (verify: random and fallback floors respect director counts/caps and every spawned monster/item/stairs tile is reachable)

## 6. Validation

- [x] 6.1 Run Godot script validation or project checks for changed scripts and resolve reported syntax or compile errors.
- [x] 6.2 Manually verify AP turn behavior: multi-step movement, movement rejection, adjacent attack, approach+attack, wait, defend, and monster phase timing.
- [x] 6.3 Manually verify floor progression: reward applies before director planning, next floor uses the director plan, and items/enemies/stairs remain reachable.
- [x] 6.4 Run `openspec validate --changes "add-action-points-difficulty-director" --strict` and resolve spec validation issues. ← (verify: OpenSpec strict validation passes and Godot validation/project checks pass before implementation is considered complete)
