# ChromebookRPG (Godot)

A starter scaffold for a UI-first 2D RPG:

- World map -> region hub (towns/cities + quests with Start/Continue)
- VN-style dialogue with choices, a sample skill check, and state effects
- Simple turn-based combat prototype

## Requirements

- Godot 4.2+ (recommended: 4.2.x stable)

## Run

1. Open Godot.
2. Import this folder as a project (it contains `project.godot`).
3. Press Play.

## Chromebook note

To play on Chromebook, export to Web (HTML5) and run the exported build in Chrome.

## Character creator

On first boot (or after **New Game**), the game shows a simple character creator where you choose:

- Player name
- A portrait (SVG assets in-repo)
- A background (modifies starting Persuasion)

## Save data

The game autosaves to `user://save.json` (Godot user data folder), including character info (name/portrait/background/skills).

## Assets

- Portrait SVGs in `assets/portraits/` are released under **CC0 1.0** (see `assets/portraits/README.md`).

## Validation

- Dialogue files are validated on load; errors are printed to the Godot output and shown in the dialogue UI.
- Dialogue supports:
  - effects: `quest_stage`, `approval`, `party_add` (recruit), `party_remove` (dismiss), `flag`
  - flow: `goto:` on nodes
  - conditions: `when:` on nodes, and `[if ...]` / `[if_not ...]` on choices
  - condition predicates: `active_has <companion_id>`, `recruited_has <companion_id>`, `quest_stage_is <quest_id> <stage>`, `quest_stage_at_least <quest_id> <stage>`, `flag_set <flag_id>`, `flag_is <flag_id> <value>`
  - multiple `when:` lines on the same node are treated as AND
- Region/quest JSON is lightly validated when loaded; errors are printed to the Godot output.

## Core structure

- Data: `scripts/game_data.gd` loads `data/*.json`
- Rules: `scripts/world_rules.gd` (quest/location availability)
  - Locations/quests can declare `required_companions: ["sera"]` in `data/regions.json`.
    - If required companions are recruited but not in `active_party`, the UI prompts to bring them.
    - If required companions aren’t recruited, the action is blocked.
    - While you’re in a location/quest that requires someone, the Party UI won’t let you remove them from `active_party`.
- State/save: `scripts/game_state.gd` (autoload) saves to `user://save.json`
  - `game_state.current_location_id` / `game_state.current_quest_id` track what you’re currently doing (used for required-companion enforcement).
- Feedback:
  - `scripts/quest_feedback.gd` (autoload) shows toast notifications for quest start/update/complete and companion recruitment.
- Party/companions:
  - `data/companions.json` (definitions, including basic combat stats)
  - `game_state.roster` (recruited companions)
  - `game_state.active_party` (companions brought on the current outing; can be empty unless something is required)
  - `game_state.companion_approval`
- Narrative:
  - `scripts/dialogue_text_db.gd` parses `data/dialogue/*.dlg`
  - `scripts/dialogue_validator.gd` validates node targets and start node
  - `scripts/dialogue_runner.gd` runs dialogue logic (UI-agnostic)
- Combat:
  - `scripts/combat_engine.gd` runs turn logic (UI-agnostic)

## Next steps

- Write dialogue in `data/dialogue/*.dlg` (plain text) and keep IDs stable.
  - Entering a location looks for `data/dialogue/<location_id>.dlg` (falls back to `intro.dlg`).
  - Starting a quest looks for `data/dialogue/<quest_id>.dlg`.
  - Convention: quest stage >= `WorldRules.QUEST_COMPLETE_STAGE` (currently 999) means “complete” (clears `current_quest_id` when dialogue ends).
- Edit regions/locations in `data/regions.json` and quest names in `data/quests.json`.
- Expand combat to an action economy, abilities, targeting, statuses, and AI.
