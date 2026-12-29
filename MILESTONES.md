# Buckshot Roulette (Godot 4.8) — Implementation Milestones

## Locked Design Decisions
- **Starter Items (Classic 5, max 8 per side):** Magnifying Glass, Handcuffs, Hand Saw, Beer, Cigarettes.
- **Round Escalation:** R1 (`2` HP, `0` items), R2 (`4` HP, `2` items/load), R3 (`6` HP, `4` items/load, Sudden Death / wires cut at `<= 2` HP).
- **Controls:** Hybrid 3D raycast + HUD fallback (click items/shotgun on table, then Shoot Dealer or Shoot Self via 3D target or prompt button).
- **Post-Processing:** `480x270` virtual resolution, `4x4` Bayer dithering, sickly olive-amber palette crushing, grain, subtle chromatic aberration (`MOUSE_FILTER_IGNORE`).
- **AI & Readouts:** Probability-optimal Dealer AI + diegetic tabletop charge monitor + minimal corner HUD prompts.

---

## Milestones

- [x] **Milestone 1: Pure Core Types, Shell Queue & Turn State Machine**
  - **Files:** `res://scripts/core/game_types.gd`, `res://scripts/core/game_state.gd`, `res://scripts/core/shell_chamber.gd`, `res://scripts/core/item_effects.gd`, `res://scripts/core/game_controller.gd`, `res://tests/test_core_rules.gd`, `res://tests/test_runner.tscn`
  - **Verification Note:** Passed `96` assertions in Beckett (`play_scene` on `res://tests/test_runner.tscn`), 0 errors in `game_logs`/`logs_read`.

- [x] **Milestone 2: Probability-Optimal Dealer AI**
  - **Files:** `res://scripts/core/dealer_ai.gd`, `res://scripts/core/game_controller.gd` (AI turn hook), `res://tests/test_dealer_ai.gd`, `res://tests/test_runner.tscn`
  - **Verification Note:** Passed `142` Dealer AI assertions (+ `96` core assertions) via Beckett `play_scene("res://tests/test_runner.tscn")`, 0 errors in `game_logs`/`logs_read`.

- [x] **Milestone 3: Greybox Room, Overhead Lighting & Retro Shader (`res://scenes/main.tscn`)**
  - **Files:** `project.godot` (`run/main_scene`), `res://shaders/retro_horror.gdshader`, `res://scenes/main.tscn`
  - **Verification Note:** Verified `res://scenes/main.tscn` via Beckett `play_scene`, `game_logs`, `logs_read`, and `screenshot`; 0 errors, confirmed 480x270 4x4 Bayer olive-amber framing and `mouse_filter = 2` (`MOUSE_FILTER_IGNORE`).

- [x] **Milestone 4: Raycast Controls, Shotgun/Dealer Tweens, Charge Monitor & Audio Hooks**
  - **Files:** `res://scripts/audio/audio_director.gd`, `res://assets/audio/.gitkeep`, `res://scripts/visual/table_raycaster.gd`, `res://scripts/visual/shotgun_rig.gd`, `res://scripts/visual/dealer_rig.gd`, `res://scripts/visual/charge_monitor.gd`, `res://scripts/visual/hud_overlay.gd`, `res://scripts/visual/match_director.gd`, `res://scenes/main.tscn`
  - **Verification Note:** Verified `res://scenes/main.tscn` via Beckett `play_scene`, `game_logs`, `logs_read`, and `screenshot`; 0 errors, confirmed live HUD (`ROUND 1 / 3 | YOUR TURN`, bottom prompt) and glowing 2v2 diegetic ChargeMonitor pips.

- [x] **Milestone 5: Tabletop Items (Classic 5) & Visual Dealer Turn Loop**
  - **Files:** `res://scripts/visual/item_prop_factory.gd`, `res://scripts/visual/table_items_presenter.gd`, `res://scripts/visual/match_director.gd`, `res://scenes/main.tscn`
  - **Verification Note:** Verified Round 3 item spawning/shell tray and Round 1 default start via Beckett `play_scene`, `game_logs`, `logs_read`, and `screenshot`; fixed transient shell-tray material lifecycle error and confirmed 0 errors.

- [x] **Milestone 6: 3-Round Escalation, Sudden Death & Match Reset Polish**
  - **Files:** `res://scripts/visual/camera_rig.gd`, `res://scripts/visual/charge_monitor.gd`, `res://scripts/visual/hud_overlay.gd`, `res://scripts/visual/match_director.gd`, `res://scenes/main.tscn`
  - **Verification Note:** Verified `res://scenes/main.tscn` (`play_scene`, `game_logs`, `logs_read`, `screenshot`) and `res://tests/test_runner.tscn` (`96` core + `142` AI assertions passed) with 0 errors.
