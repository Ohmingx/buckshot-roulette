# Project Rules — Tabletop Horror Roulette (Godot 4)
- Engine version: Godot 4.8 (match APIs to this exact build).
- Language: GDScript with strict static typing where practical.
- Architecture: Decouple turn/shell state machine, item logic, and Dealer AI (pure RefCounted/Node scripts in `res://scripts/core/`) from 3D scene nodes (`res://scenes/`).
- Post-processing: Any fullscreen ColorRect shader (pixelation, Bayer dithering, grain, chromatic aberration) MUST set `mouse_filter = Control.MOUSE_FILTER_IGNORE` so raycast clicks reach 3D tabletop colliders.
- Verification: After every script or `.tscn` edit, run/check via Beckett (`play_scene`, `game_logs` for live runtime errors, `logs_read` for the log file, and `screenshot`) — do not assume exit code 0 means zero errors.
- Safety: Never edit two unrelated `.tscn` files in parallel. After each working milestone, stop and tell me to run a git commit checkpoint.
- Assets: Build everything first with greybox primitive meshes (`BoxMesh`, `CylinderMesh`, `CapsuleMesh`) and simple `StandardMaterial3D` placeholders. Leave clean anchor nodes so `.glb` props and audio can be swapped in later.
