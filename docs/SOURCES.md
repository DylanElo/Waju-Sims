# Sources, Baseline Pin & Stage 0 Inventory

**Prepared:** 2026-12-27 JST  
**Branch:** `feat/mana-p2-pilen` (local workspace: `C:\Users\dylan\Projects\Waju-Sims-dmu`)  
**Status:** Stage 0 complete (source inventory & docs only; **no feature code yet**; Godot 4.7 editor **not installed** locally — baseline import/run blocked until installed).

---

## 1. Pinned Upstream Sources

| Source | Repository / URL | Pinned Commit / Revision | License / Rights |
|---|---|---|---|
| **Waju-Sims (engine baseline)** | https://github.com/WCGH/Waju-Sims | `c1145bc7da121babf684c8b8bb8c85cb56560404` (pushed `2026-06-30T00:50:32Z`) | **GPL-3.0** (`LICENSE`, 35,149 bytes, FSF v3, 29 June 2007). Retain license and upstream copyright headers on all derivatives. |
| **Japanese P2 Drill (reference only)** | https://github.com/uz777/dancing-mad-sims (`p2-missing/`) | `499dbc5a3308599a878b5779e3243e2d6df5879c` (24 Aug) | Site permits modification/redistribution (`index.html`). Do **not** use as sole oracle for priority, transitions, cone angles, or timing (see §4 below). |
| **Yan Flash P2 Guide (primary JP strategy source)** | https://yan-flash.com/ultimate/yosei-ranbu#ult-phase-2 | Checked `2026-12-27T07:05:08+09:00` (HTTP 200) | Reference only; do not redistribute guide images. |
| **Thaliak UMAD Timeline** | https://thaliak.com/ultimates/umad/ | Checked `2026-12-27T07:05:08+09:00` (HTTP 200) | Reference only; WIP timeline pending POV check. |
| **Hona Ikoka Lodestone notes** | https://jp.finalfantasyxiv.com/lodestone/character/57771207/blog/5693119/ | Checked `2026-12-27` (HTTP 200) | Supporting Mana personal memo only. |
| **Other Lodestone links (`5750208`, `5749193`, `5739544`)** | See implementation brief §2 | Checked `2026-12-27` (**HTTP 404**) | Unavailable at check time. |

> **Repo size note:** GitHub API reports `WCGH/Waju-Sims` as `2,697,788 KB` (~2.7 GB). A full `git clone` stalled, and even `git fetch --depth 1` stalled before streaming. This workspace therefore uses a blobless shallow fetch of `c1145bc7da121babf684c8b8bb8c85cb56560404` on branch `feat/mana-p2-pilen`, with the P2 baseline files fetched verbatim from `raw.githubusercontent.com/WCGH/Waju-Sims/c1145bc7da121babf684c8b8bb8c85cb56560404/...`. Notably, `waju-sim/scenes/dmu/p2/p2_fors_main.tscn` alone is **36,473,984 bytes (~36.5 MB)**.

---

## 2. Engine, Runtime & Asset / Rights Notes

- **Engine:** Godot 4.7 (`waju-sim/project.godot`: `config/features=PackedStringArray("4.7", "Forward Plus")`, `config/version="1.8.1"`, `config/custom_user_dir_name="Waju Sims"`).
- **Renderer default:** `d3d12` on Windows (`rendering_device/driver="d3d12"`). Upstream `README.md` documents `--rendering-driver vulkan` and `--rendering-driver opengl3` fallbacks.
- **Local runtime evidence (read-only):** Prior exported Waju runs under `C:\Users\dylan\AppData\Roaming\Waju Sims\logs\godot.log` report:
  `Godot Engine v4.7.beta3.official.860821708 - https://godotengine.org` (`D3D12 12_0 - Forward+`).
- **Godot editor availability:** **NOT installed** on this machine (not found in `PATH`, `Program Files`, `Program Files (x86)`, `WinGet`, `Choco`, `Downloads`, `Desktop`, `Start Menu`, `C:\Users\dylan\Projects`, or `D:\`). `editor_settings-4.7.tres` exists in `%APPDATA%\Godot`, indicating Godot 4.7 was previously used on this system.
- **Assets & rights:** Do not redistribute any copyrighted FFXIV game audio, textures, or extracted assets in a new standalone release without verified rights. `p2_fors_main.tscn` is 36.5 MB and likely embeds binary assets/meshes/textures; audit or replace with geometric placeholders before packaging (Stage 5).
- **Offline / zero game connectivity verified:** Inspected `project.godot`, `dmu_global.gd`, `dmu_saved_variables.gd`, `p2_fors_enc_menu.gd`, `p2_fors_main.gd`, `p2_fors_positions.gd`, and `p2_fors_seq.gd`. No HTTP, WebSocket, socket, FFXIV process, or Dalamud hooks exist.
- **Existing automated tests / CLI harnesses:** None found in the repository tree (file path scan for `test|spec|harness|cli|headless|net|http|socket|ws` returned only `arrows_*` and `spectate_button.gd`).

---

## 3. Repeatable Commands

```powershell
# Inspect pinned branch & HEAD
cd C:\Users\dylan\Projects\Waju-Sims-dmu
git status
git log -1 --oneline

# Once Godot 4.7.x (e.g. 4.7-beta3 or matching 4.7 release) is installed:
# Headless project import / check (requires full checkout or local assets)
godot --headless --path C:\Users\dylan\Projects\Waju-Sims-dmu\waju-sim --quit

# Launch P2 Forsaken scene directly (desktop GUI)
godot --path C:\Users\dylan\Projects\Waju-Sims-dmu\waju-sim res://scenes/dmu/p2/p2_fors_main.tscn

# Renderer fallbacks (per upstream README.md)
godot --path C:\Users\dylan\Projects\Waju-Sims-dmu\waju-sim --rendering-driver vulkan
godot --path C:\Users\dylan\Projects\Waju-Sims-dmu\waju-sim --rendering-driver opengl3
```

---

## 4. Baseline P2 Forsaken File Inventory

All files below were fetched at `c1145bc7da121babf684c8b8bb8c85cb56560404`:

| File | Bytes | Purpose / Stage 0 Findings |
|---|---:|---|
| `LICENSE` | 35,149 | GPL-3.0 verbatim text. |
| `README.md` | 1,195 | Release links (`dmu-0.3.x`), DX12/Vulkan/OpenGL3 renderer notes. |
| `waju-sim/project.godot` | 10,031 | Godot `4.7` / `Forward Plus`, autoloads (`Global`, `DmuGlobal`, `DmuSavedVariables`, `GameEvents`, `GlobalRes`, etc.), WASD + joypad input mappings. |
| `waju-sim/export_presets.cfg` | 228,870 | Export configurations (unmodified). |
| `waju-sim/scenes/dmu/p2/p2_fors_main.gd` | 209 | Minimal `extends Sequence` stub. |
| `waju-sim/scenes/dmu/p2/p2_fors_main.tscn` | 36,473,984 | Main P2 Forsaken scene (very large embedded resources). |
| `waju-sim/scenes/dmu/p2/p2_fors_enc_menu.gd` | 4,124 | Preset menu wiring; reads `P2ForsSequence.STRAT_PRESET[index]` and saves 6 settings keys via `GameEvents.emit_encounter_variable_saved`. |
| `waju-sim/scenes/dmu/p2/p2_fors_positions.gd` | 10,379 | Tower/bait coordinate tables for `RIN`, `EU`, `BOSS_ALIGN`, `OUTTER`, `ABBA`, plus `FUTURE_BAIT_POS`, `PAST_BAIT_POS`, `BAIT_MIDDLE_POS`, `BAIT_TRUE_NORTH_POS`, `BAIT_TRUE_SOUTH_POS`. **No Pilen coordinate tables.** |
| `waju-sim/scenes/dmu/p2/p2_fors_seq.gd` | 38,794 | Core P2 sequence (1,147 lines). See gap inventory below. |
| `waju-sim/scripts/autoload/dmu/dmu_global.gd` | 1,246 | Waymark presets (`Diamond`, `Cross (X13)`, `Circle`). |
| `waju-sim/scripts/autoload/dmu/dmu_saved_variables.gd` | 3,453 | Saves `user://dmu_config.cfg`. See persistence bug below. |

### Key Code Inventory & Verified Gaps (`p2_fors_seq.gd` & `dmu_saved_variables.gd`)

1. **Role identifiers:** `t1`, `t2`, `h1`, `h2`, `m1`, `m2`, `r1`, `r2` (mapping: `MT/ST/H1/H2/D1/D2/D3/D4`).
   - `RMMR_PRIO := ["h1", "h2", "t1", "t2", "m1", "m2", "r1", "r2"]` (matches BMR `H1, H2, MT, OT, M1, M2, R1, R2`).
   - `get_lp_partner_key()` pairs `t1<->h1`, `t2<->h2`, `m1<->r1`, `m2<->r2` — matches Yan Flash fixed pairs.
2. **Existing presets (`STRAT_PRESET`):** `Strat {RIN, SOUTH, EU, ABBA}`, `SoakOrder {AAAB, ABBA}`, `AdjustPrio {RMMR, FLEX, SOUTH}`, `OddTowerPos {RIN, EU, BOSS, NS}`, `EvenTowerPos {RIN, EU, OUTTER, BOSS}`, `FinalBait {DEFAULT, REL_SOUTH, TRUE_NORTH}`. **No Pilen priority or Pilen south-adjust preset exists.**
3. **Tower soak schedule (`A_TOWER_SOAKS`):** `SoakOrder.AAAB: [1, 2, 3, 8]` (matches Yan Group A; Group B = `[4, 5, 6, 7]`).
4. **`CONE_ANGLE_DEG` discrepancy (`p2_fors_seq.gd:104`):** `CONE_ANGLE_DEG := 123.0` (vs confirmed **90° full / 45° half-angle** across Yan/Pilen `pilen_90deg.jpg`, Thaliak, and BMR `Phase2.cs:837`). `CLONE_CONE_ANGLE := 179.0` (close to 180° half-room). Do **not** globally overwrite existing presets; isolate verified JP geometry in Stage 2.
5. **`check_towers(tower_set)` (`p2_fors_seq.gd:950-980`):**
   - Only checks `bodies_hit.size() > 2` / `< 2` with generic fail messages.
   - Does **not** check wrong group membership, duplicate soaks, role/marker collisions, or wrong tower side.
   - Immediately triggers lockons and pops/assigns new shuffled lockons even after an invalid soak (and silently refills `new_lockons_keys` when empty if >4 players soaked).
6. **`future_cast()` (`p2_fors_seq.gd:931-939`):** Uses non-deterministic `randi() % 2 == 0` (no seed control) and has `# TODO: Cast Animation`.
7. **Clone behavior & final bait (`p2_fors_seq.gd:803-849`, `998-1044`):**
   - `ending_cast()` comment explicitly notes: `# Clones snapshot 4 random people (needs confirmation)`.
   - `spawn_clones()` jumps to the 4 *nearest* players to `(0, 0)`, skipping movement for `boss`.
   - `move_final_bait_pos()` / `move_final_pos()` use `FinalBait.TRUE_NORTH` only on `Strat.EU`; no Waymark A Pilen final-bait preset.
8. **Saved variables bug (`dmu_saved_variables.gd:64-66`):** `get_data_and_check_int` uses strict `>` (`save_data[category][key] > range_min and save_data[category][key] < range_max`), so a valid `0` fails the check and triggers an unnecessary config save back to `range_min` on every read. Also, `set_defaults()` unconditionally writes `save_data` back to `config_file` in `_ready()`.
9. **Non-deterministic RNG:** `instantiate_party()` and `future_cast()` call global `randi()` / `randi_range()` / `shuffle()` without a seedable `RandomNumberGenerator`.
10. **AdjustPrio.SOUTH mismatch (`p2_fors_seq.gd:305-355`):** Implements NA Kroxy-Rinon south-adjust, not Yan Flash Pilen south-adjust (Set 4 `H/M left, T/R right`).
11. **Shared P2 fixture spec:** Cross-reference `C:\Users\dylan\Projects\dmu-plans\dmu-p2-fixtures-v1.json` (verified in Gate A2) for Stage 1 resolver tests.
