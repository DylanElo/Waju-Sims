# Stage 1→2 Integration Edit Map & Godot 4.7 Checklist

**Repo:** `C:\Users\dylan\Projects\Waju-Sims-dmu` (`feat/mana-p2-pilen` @ `c1145bc7da121babf684c8b8bb8c85cb56560404`)  
**Status:** Ready for integration once **Godot 4.7.x** is installed locally. Existing baseline files (`p2_fors_seq.gd`, `p2_fors_positions.gd`, `p2_fors_enc_menu.gd`, `dmu_saved_variables.gd`) have **not** been modified yet.

---

## 1. Exact Line-by-Line Edit Plan (Preserve Existing Presets)

### A. `waju-sim/scripts/autoload/dmu/dmu_saved_variables.gd`
1. **Lines 64–66 (`get_data_and_check_int`) — fix strict `>` bug:**
   - Current:
     ```gdscript
     and save_data[category][key] > range_min and save_data[category][key] < range_max:
     ```
   - Replace `>` with `>=` so valid `0` enum indices (including `Strat.RIN = 0`) do not rewrite `user://dmu_config.cfg` on every read.
2. **Lines 17–26 (`save_data["settings"]`):**
   - Keep all existing key names and default values intact.
   - Add `"p2_fors_rng_seed": 0` (optional deterministic seed override) and `"p2_fors_mode": 0` (`0=Observe`, `1=Guided`, `2=Exam`).
   - Do **not** shift or renumber existing `Strat` / `AdjustPrio` / `OddTowerPos` / `EvenTowerPos` / `FinalBait` integer indices.
3. **Lines 103–106 (`set_defaults`):**
   - Only call `config_file.set_value(...)` when `not config_file.has_section_key(section, key)` so saved user preferences are not overwritten on startup.

### B. `waju-sim/scenes/dmu/p2/p2_fors_positions.gd`
- **Do not overwrite** `LINEUP_POS_RIN`, `V1_*`, `V2_*`, or `EU`/`ABBA`/`BOSS_ALIGN` tables.
- Append new source-backed coordinate dictionaries for Pilen (Stage 2, after verifying tower-local transform & Waymark A orientation in Godot):
  - `LINEUP_POS_PILEN`
  - `V1_IN_POS_PILEN` / `V1_STACK_POS_PILEN` (odd towers: SW cone rear + stack inner, SE circle rear + stack inner; non-soakers `TH← / DPS→`)
  - `V2_IN_POS_PILEN` / `V2_BAIT_POS_PILEN` (even towers: 1 cone inner + 1 circle rear per tower; non-soakers `H` left cone, `T` NW clone, `M` NE clone, `R` right cone)
  - `FINAL_BAIT_WAYMARK_A_POS` (arena-fixed true north, **not** rotated by `arena_rotation_deg`)

### C. `waju-sim/scenes/dmu/p2/p2_fors_seq.gd`
1. **Lines 12–18 (Enums — append only, never reorder):**
   - `enum Strat {RIN, SOUTH, EU, ABBA, PILEN_PRIORITY, PILEN_SOUTH_ADJUST}`
   - `enum AdjustPrio {RMMR, FLEX, SOUTH, PILEN_PRIO, PILEN_SOUTH}`
   - `enum OddTowerPos {RIN, EU, BOSS, NS, PILEN}`
   - `enum EvenTowerPos {RIN, EU, OUTTER, BOSS, PILEN}`
   - `enum FinalBait {DEFAULT, REL_SOUTH, TRUE_NORTH, WAYMARK_A}`
2. **Lines 21–54 (`STRAT_PRESET`):**
   - Add `Strat.PILEN_PRIORITY` (default for JP preset menu) and `Strat.PILEN_SOUTH_ADJUST`, both using `SoakOrder.AAAB`, `OddTowerPos.PILEN`, `EvenTowerPos.PILEN`, `special_rule: false`, `final_bait: FinalBait.WAYMARK_A`.
3. **Line 104 (`CONE_ANGLE_DEG`):**
   - Keep `CONE_ANGLE_DEG := 123.0` untouched for baseline NA/EU presets if needed during transition, and define `const PILEN_CONE_ANGLE_DEG := 90.0` (45° half-angle) used only when `strat` is a Pilen preset. Verify hit-boundary visually in Stage 2 before changing any shared constant.
4. **Lines 199–271 (`instantiate_party` & `repopulate_groups`):**
   - Add an injectable `var rng := RandomNumberGenerator.new()` so runs are deterministically reproducible by seed.
   - When `strat` is `PILEN_PRIORITY` or `PILEN_SOUTH_ADJUST`, delegate group/slot calculation to `P2PilenResolver.compute_groups(...)` and `P2PilenResolver.resolve_set(...)` (pure `RefCounted` in `p2_pilen_resolver.gd`).
   - Persist `set8_signs` (`Bind1`/`Ignore1`/`Bind2`/`Ignore2`) after Set 3 resolves.
   - Do **not** route `PILEN_SOUTH_ADJUST` through the existing `AdjustPrio.SOUTH` NA Kroxy-Rinon branch (lines 305–355).
5. **Lines 778–813 (`move_final_bait_pos` / `move_final_pos`):**
   - Add `FinalBait.WAYMARK_A` branch moving to arena-fixed Waymark A (`move_party`, **not** `move_party_rtd`).
6. **Lines 931–939 (`future_cast`):**
   - Use `rng.randi() % 2 == 0` instead of global `randi()`; record cast decision in trace log.
7. **Lines 950–980 (`check_towers`):**
   - For Pilen presets, call `P2PilenResolver.validate_tower_soak(tower_set, expected_group_roles, sw_bodies, se_bodies)` **before** triggering lockons or mutating debuffs/markers.
   - On failure: emit exact evidence-based message (`wrong_group_member`, `invalid_tower_count`, `duplicate_soaker`), halt mutation, and offer instant reset / retry same seed.
8. **Lines 821–849 & 998–1044 (Clones):**
   - Keep `spawn_clones()` / `ending_cast()` flagged as pending JP POV verification (`cloneFacing: "unverified_random_vs_closest"`). Do not claim exact in-game clone targeting until confirmed.

### D. `waju-sim/scenes/dmu/p2/p2_fors_enc_menu.gd`
- Populate `StratButton` with explicit EN+JP labels:
  - `Yan – Pilen Priority (ヤーン・ぴれん優先)` (default)
  - `Yan – Pilen South-Adjust (ヤーン・ぴれん南調整)`
  - Preserve existing `RIN`, `SOUTH`, `EU`, `ABBA` entries unchanged.
- Add `Reset Settings` and `Observe / Guided / Exam` selector (Stage 3), ensuring no answer leakage in Exam mode.

---

## 2. Godot 4.7 Install & Stage 2–5 Checklist

1. **Install Godot 4.7.x (e.g. `4.7.beta3` matching `%APPDATA%\Waju Sims\logs\godot.log`):**
   - Add `godot` to `PATH` (or record absolute path).
   - Verify version: `godot --version`.
2. **Gate G0 Completion (unblock runtime):**
   - Ensure full project assets are present (note: `WCGH/Waju-Sims` is ~2.7 GB; prefer sparse checkout of `waju-sim/` or targeted asset pack).
   - Run headless import:
     `godot --headless --path C:\Users\dylan\Projects\Waju-Sims-dmu\waju-sim --quit`
   - Run P2 scene desktop check and capture baseline preset menu screenshot + 1 run log.
3. **Stage 1 Verification in Godot:**
   - Run a headless GDScript runner executing `p2_pilen_resolver.gd` against all **64** initial-state fixtures + diverging 8-set trace + 4 negative cases from `C:\Users\dylan\Projects\dmu-plans\dmu-p2-fixtures-v1.json`.
4. **Stage 2 Geometry & NPC Integration:**
   - Add Pilen odd/even tower-relative offsets + Waymark A transform.
   - Verify `90°` cone hit boundary (`50°` off centerline = SAFE).
   - Verify all 7 NPCs move per resolved slots; player defaults to D3 (`r1`).
   - Run deterministic same-seed replay test and negative soak failure tests.
5. **Stage 3 UX & Modes:**
   - Observe / Guided / Exam modes, instant retry same seed / new seed, bilingual EN/JP labels, 1080p + smaller window legibility.
6. **Stage 4–5 Accuracy & Packaging:**
   - 30 repeated resets with zero stale timers/markers/exceptions.
   - Manual D3 playtest by Dylan + visual snapshot review against Yan diagrams/POV.
   - Audit 36.5 MB `p2_fors_main.tscn` embedded assets for rights before any standalone packaging. Retain GPL-3.0 `LICENSE` and upstream notices.
