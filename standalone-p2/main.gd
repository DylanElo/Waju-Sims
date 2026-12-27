# Copyright 2026
# All rights reserved.
# This file is released under "GNU General Public License 3.0".
# Pure geometric, offline P2 Forsaken D3 practice drill (zero copyrighted assets).

extends Node2D

const R = preload("res://p2_pilen_resolver.gd")

enum Mode { OBSERVE, GUIDED, EXAM }

const ARENA_CENTER := Vector2(640.0, 390.0)
const ARENA_RADIUS := 250.0
const TOWER_DIST := 142.0
const TOWER_RADIUS := 42.0
const PLAYER_SPEED := 220.0
const BOT_SPEED := 260.0
const SET_DURATION := 9.0
const RESOLVE_FLASH_DURATION := 1.25

const ROLE_COLORS := {
	"MT": Color(0.28, 0.56, 0.96),
	"ST": Color(0.20, 0.44, 0.80),
	"H1": Color(0.26, 0.78, 0.42),
	"H2": Color(0.18, 0.62, 0.34),
	"D1": Color(0.88, 0.32, 0.30),
	"D2": Color(0.76, 0.24, 0.24),
	"D3": Color(0.98, 0.68, 0.18),
	"D4": Color(0.90, 0.46, 0.22),
}

const MARKER_COLORS := {
	"cone": Color(1.0, 0.58, 0.16),
	"circle": Color(0.96, 0.28, 0.42),
	"stack": Color(0.98, 0.88, 0.22),
}

var preset: String = R.PRESET_PRIORITY
var mode: int = Mode.GUIDED
var controlled_role: String = "D3"
var seed_value: int = 20270101
var rng := RandomNumberGenerator.new()

var rotation_dir: float = 1.0 # +1 CW, -1 CCW
var arena_angle_deg: float = 0.0
var groups: Dictionary = {}
var current_set: int = 1
var phase_timer: float = SET_DURATION
var paused: bool = false
var run_finished: bool = false
var run_failed: bool = false
var flash_timer: float = 0.0
var active_cones: Array = [] # [{origin, dir, full_deg, length}]
var active_circles: Array = [] # [{center, radius, color}]

var debuffs_by_set: Array = []
var set8_signs: Dictionary = {}
var past_future_by_set: Dictionary = {}
var prev_south_slots: Dictionary = {}
var current_resolution: Dictionary = {}
var trace_log: Array[String] = []
var failure_detail: String = ""

var role_pos: Dictionary = {}
var role_target: Dictionary = {}

# UI references
var ui_layer: CanvasLayer
var lbl_status: Label
var lbl_reason: Label
var lbl_log: Label
var lbl_banner: Label
var panel_hints: PanelContainer
var btn_preset: Button
var btn_mode: Button
var btn_pause: Button


func _ready() -> void:
	_build_ui()
	start_run(seed_value, preset, mode)


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	# Top bar
	var top_panel := PanelContainer.new()
	top_panel.position = Vector2(16, 12)
	top_panel.size = Vector2(1248, 56)
	ui_layer.add_child(top_panel)

	var top_box := HBoxContainer.new()
	top_box.add_theme_constant_override("separation", 12)
	top_panel.add_child(top_box)

	lbl_status = Label.new()
	lbl_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_status.text = "DMU P2 Forsaken Drill"
	top_box.add_child(lbl_status)

	btn_preset = Button.new()
	btn_preset.pressed.connect(_toggle_preset)
	top_box.add_child(btn_preset)

	btn_mode = Button.new()
	btn_mode.pressed.connect(_cycle_mode)
	top_box.add_child(btn_mode)

	btn_pause = Button.new()
	btn_pause.text = "Pause (P)"
	btn_pause.pressed.connect(_toggle_pause)
	top_box.add_child(btn_pause)

	var btn_retry := Button.new()
	btn_retry.text = "Retry Seed (R)"
	btn_retry.pressed.connect(func() -> void: start_run(seed_value, preset, mode))
	top_box.add_child(btn_retry)

	var btn_new := Button.new()
	btn_new.text = "New Seed (N)"
	btn_new.pressed.connect(func() -> void: start_run(int(Time.get_unix_time_from_system()) + randi() % 10000, preset, mode))
	top_box.add_child(btn_new)

	var btn_step := Button.new()
	btn_step.text = "Resolve Now (Space)"
	btn_step.pressed.connect(func() -> void: resolve_current_set())
	top_box.add_child(btn_step)

	# Left controls legend
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(16, 84)
	left_panel.size = Vector2(280, 220)
	ui_layer.add_child(left_panel)

	var left_lbl := Label.new()
	left_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_lbl.text = "Controls (Player: D3)\n• Move: WASD / Arrow Keys\n• Resolve Now: Space\n• Pause/Resume: P\n• Retry Same Seed: R\n• New Seed: N\n\nLegend:\n• Yellow ring: D3 (You)\n• Waymark A: Fixed True North\n• Cone: 90° full (±45° half)\n• Fixed Pairs: MT/H1, ST/H2, D1/D3, D2/D4\n• Group A: Sets 1,2,3,8 | B: 4,5,6,7"
	left_panel.add_child(left_lbl)

	# Right hint panel (hidden in Exam mode until failure/finish — zero answer leakage!)
	panel_hints = PanelContainer.new()
	panel_hints.position = Vector2(960, 84)
	panel_hints.size = Vector2(304, 340)
	ui_layer.add_child(panel_hints)

	lbl_reason = Label.new()
	lbl_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_hints.add_child(lbl_reason)

	# Center status banner
	lbl_banner = Label.new()
	lbl_banner.position = Vector2(340, 80)
	lbl_banner.size = Vector2(600, 34)
	lbl_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_layer.add_child(lbl_banner)

	# Bottom event log
	var log_panel := PanelContainer.new()
	log_panel.position = Vector2(16, 650)
	log_panel.size = Vector2(1248, 96)
	ui_layer.add_child(log_panel)

	lbl_log = Label.new()
	lbl_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_panel.add_child(lbl_log)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				start_run(seed_value, preset, mode)
			KEY_N:
				start_run(int(Time.get_unix_time_from_system()) + randi() % 10000, preset, mode)
			KEY_P:
				_toggle_pause()
			KEY_SPACE:
				resolve_current_set()


func _toggle_preset() -> void:
	var next_p: String = R.PRESET_SOUTH_ADJUST if preset == R.PRESET_PRIORITY else R.PRESET_PRIORITY
	start_run(seed_value, next_p, mode)


func _cycle_mode() -> void:
	var next_m: int = (mode + 1) % 3
	start_run(seed_value, preset, next_m)


func _toggle_pause() -> void:
	paused = not paused
	if btn_pause != null:
		btn_pause.text = "Resume (P)" if paused else "Pause (P)"


func _mode_name(m: int) -> String:
	match m:
		Mode.OBSERVE: return "Observe"
		Mode.GUIDED: return "Guided"
		Mode.EXAM: return "Exam"
	return "Guided"


func _preset_label(p: String) -> String:
	if p == R.PRESET_PRIORITY:
		return "Yan – Pilen priority (優先)"
	return "Yan – Pilen south-adjust (南調整)"


func start_run(new_seed: int, new_preset: String, new_mode: int) -> void:
	seed_value = new_seed
	preset = new_preset
	mode = new_mode
	rng.seed = seed_value

	rotation_dir = 1.0 if (rng.randi() % 2 == 0) else -1.0
	arena_angle_deg = float(rng.randi_range(0, 7)) * 45.0
	current_set = 1
	phase_timer = SET_DURATION
	paused = false
	run_finished = false
	run_failed = false
	flash_timer = 0.0
	failure_detail = ""
	active_cones.clear()
	active_circles.clear()
	prev_south_slots.clear()
	trace_log.clear()

	# Generate valid initial debuffs (1 TH stack, 1 DPS stack, opposite non-stack).
	var sup_stack_idx: int = rng.randi_range(0, 3)
	var dps_stack_idx: int = rng.randi_range(0, 3)
	var sup_other: String = R.MARKER_CONE if (rng.randi() % 2 == 0) else R.MARKER_CIRCLE
	var dps_other: String = R.MARKER_CIRCLE if sup_other == R.MARKER_CONE else R.MARKER_CONE
	var initial_debuffs := {}
	for i in range(4):
		var sr: String = R.SUPPORT_ROLES[i]
		initial_debuffs[sr] = R.MARKER_STACK if i == sup_stack_idx else sup_other
		var dr: String = R.DPS_ROLES[i]
		initial_debuffs[dr] = R.MARKER_STACK if i == dps_stack_idx else dps_other

	var grp: Dictionary = R.compute_groups(initial_debuffs)
	groups = {"A": grp["group_a"], "B": grp["group_b"]}

	# Pre-generate deterministic debuffs for sets 1..8 and Past/Future flips.
	debuffs_by_set.clear()
	debuffs_by_set.append(initial_debuffs) # index 0 = Set 1
	for s in range(2, 9):
		var active_id: String = "A" if R.GROUP_A_SETS.has(s) else "B"
		var active_roles: Array = groups[active_id]
		var d: Dictionary = debuffs_by_set[s - 2].duplicate()
		var pool: Array = [R.MARKER_STACK, R.MARKER_STACK, R.MARKER_CONE, R.MARKER_CIRCLE] if (s % 2 == 1) else [R.MARKER_CONE, R.MARKER_CONE, R.MARKER_CIRCLE, R.MARKER_CIRCLE]
		_shuffle_with_rng(pool)
		for i in range(4):
			d[active_roles[i]] = pool[i]
		debuffs_by_set.append(d)

	# Derive Set 8 overhead handoff signs from Group A's Set 3 state (Bind1/Ignore1 SW, Bind2/Ignore2 SE).
	var a_roles: Array = groups["A"]
	var set3_debuffs: Dictionary = debuffs_by_set[2]
	var a_cones: Array = []
	var a_circles: Array = []
	for r: String in a_roles:
		if debuffs_by_set[7][r] == R.MARKER_CONE:
			a_cones.append(r)
		else:
			a_circles.append(r)
	if a_cones.size() == 2 and a_circles.size() == 2:
		set8_signs = {
			a_cones[0]: "bind1",
			a_circles[0]: "ignore1",
			a_cones[1]: "bind2",
			a_circles[1]: "ignore2",
		}
	else:
		# Fallback valid partition if set 3 was odd (uses sorted A order)
		set8_signs = {
			a_roles[0]: "bind1",
			a_roles[1]: "ignore1",
			a_roles[2]: "bind2",
			a_roles[3]: "ignore2",
		}
	var _unused_set3 := set3_debuffs

	past_future_by_set.clear()
	for k in [2, 4, 6, 8, 9]:
		past_future_by_set[k] = "past" if (rng.randi() % 2 == 0) else "future"

	# Place all 8 roles around center initially.
	for i in range(R.ALL_ROLES.size()):
		var role: String = R.ALL_ROLES[i]
		var ang: float = (TAU / 8.0) * float(i)
		var p: Vector2 = ARENA_CENTER + Vector2(cos(ang), sin(ang)) * 56.0
		role_pos[role] = p
		role_target[role] = p

	_log("START seed=%d preset=%s mode=%s rot=%s A=%s B=%s" % [seed_value, preset, _mode_name(mode), ("CW" if rotation_dir > 0.0 else "CCW"), str(groups["A"]), str(groups["B"])])
	_prepare_current_set()
	_refresh_ui()
	queue_redraw()


func _shuffle_with_rng(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _tower_centers() -> Dictionary:
	var base_sw: Vector2 = Vector2(-1.0, 1.0).normalized() * TOWER_DIST
	var base_se: Vector2 = Vector2(1.0, 1.0).normalized() * TOWER_DIST
	var rad: float = deg_to_rad(arena_angle_deg)
	return {
		"SW": ARENA_CENTER + base_sw.rotated(rad),
		"SE": ARENA_CENTER + base_se.rotated(rad),
	}


func _waymark_a_pos() -> Vector2:
	return ARENA_CENTER + Vector2(0.0, -ARENA_RADIUS + 28.0)


func _compute_slot_position(tower_center: Vector2, position_kind: String, _tower_side: String) -> Vector2:
	var to_center: Vector2 = (ARENA_CENTER - tower_center).normalized()
	if position_kind == R.POS_INNER:
		return tower_center + to_center * 28.0
	return tower_center - to_center * 28.0


func _compute_non_soaker_position(slot_name: String) -> Vector2:
	var rad: float = deg_to_rad(arena_angle_deg)
	var local := Vector2.ZERO
	match slot_name:
		"sw_cone_bait": local = Vector2(-148.5, 91.9)
		"sw_stack_help": local = Vector2(-46.0, 56.0)
		"se_stack_help": local = Vector2(46.0, 56.0)
		"left_cone_bait": local = Vector2(-110.3, 50.9)
		"nw_clone_bait": local = Vector2(-88.0, -108.0)
		"ne_clone_bait": local = Vector2(88.0, -108.0)
		"right_cone_bait": local = Vector2(110.3, 50.9)
		_: local = Vector2(0.0, 0.0)
	return ARENA_CENTER + local.rotated(rad)


func _prepare_current_set() -> void:
	phase_timer = SET_DURATION
	var state := {
		"preset": preset,
		"tower_set": current_set,
		"groups": groups,
	}
	if current_set == 9:
		state["past_future"] = past_future_by_set[9]
	else:
		state["debuffs"] = debuffs_by_set[current_set - 1]
		if current_set == 8:
			state["set8_signs"] = set8_signs
		if preset == R.PRESET_SOUTH_ADJUST and not prev_south_slots.is_empty():
			state["previous_slots"] = prev_south_slots

	current_resolution = R.resolve_set(state)
	if not current_resolution.get("ok", false):
		run_failed = true
		failure_detail = "RESOLVER ERROR: %s (%s)" % [current_resolution.get("fault", ""), current_resolution.get("error", "")]
		_log(failure_detail)
		return

	# Assign target positions for all 8 roles.
	if current_set == 9:
		var wa: Vector2 = _waymark_a_pos()
		var pf: String = past_future_by_set[9]
		for i in range(R.ALL_ROLES.size()):
			var role: String = R.ALL_ROLES[i]
			var offset := Vector2(float(i - 3.5) * 14.0, 0.0 if pf == "past" else 16.0)
			role_target[role] = wa + offset
	else:
		var towers: Dictionary = _tower_centers()
		for entry: Dictionary in current_resolution["sw"]:
			role_target[entry["role"]] = _compute_slot_position(towers["SW"], entry["position"], R.TOWER_SW)
		for entry: Dictionary in current_resolution["se"]:
			role_target[entry["role"]] = _compute_slot_position(towers["SE"], entry["position"], R.TOWER_SE)
		var ns: Dictionary = current_resolution["non_soakers"]
		for role: String in ns.keys():
			role_target[role] = _compute_non_soaker_position(ns[role]["slot"])

	_refresh_ui()


func _process(delta: float) -> void:
	if flash_timer > 0.0:
		flash_timer = max(0.0, flash_timer - delta)
		if flash_timer <= 0.0:
			active_cones.clear()
			active_circles.clear()

	if paused or run_finished or run_failed:
		queue_redraw()
		return

	# Move player D3 via WASD / Arrows (NEVER auto-move D3 except in Observe mode).
	if mode == Mode.OBSERVE:
		role_pos[controlled_role] = (role_pos[controlled_role] as Vector2).move_toward(role_target[controlled_role], BOT_SPEED * delta)
	else:
		var mv := Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): mv.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv.x += 1.0
		if mv.length_squared() > 0.0:
			var np: Vector2 = (role_pos[controlled_role] as Vector2) + mv.normalized() * PLAYER_SPEED * delta
			var from_c: Vector2 = np - ARENA_CENTER
			if from_c.length() > ARENA_RADIUS - 12.0:
				np = ARENA_CENTER + from_c.normalized() * (ARENA_RADIUS - 12.0)
			role_pos[controlled_role] = np

	# Move the 7 simulated bot teammates.
	for role: String in R.ALL_ROLES:
		if role == controlled_role:
			continue
		role_pos[role] = (role_pos[role] as Vector2).move_toward(role_target[role], BOT_SPEED * delta)

	phase_timer -= delta
	if phase_timer <= 0.0:
		resolve_current_set()

	_refresh_ui()
	queue_redraw()


## Snap-moves all roles to targets (used by headless smoke test for deterministic step checks).
func snap_all_to_targets() -> void:
	for role: String in R.ALL_ROLES:
		role_pos[role] = role_target[role]


## Pure geometry check: true if pt is inside a full-angle cone (default 90° full / 45° half).
static func is_hit_by_cone(origin: Vector2, facing_dir: Vector2, pt: Vector2, full_angle_deg: float, length: float) -> bool:
	var v: Vector2 = pt - origin
	var dist: float = v.length()
	if dist <= 0.001:
		return true
	if dist > length:
		return false
	var angle_deg: float = rad_to_deg(acos(clampf(facing_dir.normalized().dot(v.normalized()), -1.0, 1.0)))
	return angle_deg <= (full_angle_deg * 0.5)


func resolve_current_set() -> Dictionary:
	if run_finished or run_failed:
		return {"ok": not run_failed, "fault": "already_ended"}

	if current_set == 9:
		var d3_pos: Vector2 = role_pos[controlled_role]
		var wa: Vector2 = _waymark_a_pos()
		if d3_pos.distance_to(wa) > 75.0:
			return _fail_run("wrong_final_bait", "Set 9 (Final Bait): D3 was %.1fpx from Waymark A (max 75px)." % d3_pos.distance_to(wa))
		run_finished = true
		_log("PASS: Completed all 8 tower sets + Set 9 Waymark A final bait (%s)!" % preset)
		_refresh_ui()
		queue_redraw()
		return {"ok": true, "finished": true}

	# Determine which bodies are actually inside SW / SE towers.
	var towers: Dictionary = _tower_centers()
	var sw_bodies: Array = []
	var se_bodies: Array = []
	for role: String in R.ALL_ROLES:
		var p: Vector2 = role_pos[role]
		if p.distance_to(towers["SW"]) <= TOWER_RADIUS:
			sw_bodies.append(role)
		if p.distance_to(towers["SE"]) <= TOWER_RADIUS:
			se_bodies.append(role)

	var active_group_id: String = current_resolution["group"]
	var expected_group: Array = groups[active_group_id]
	var soak_check: Dictionary = R.validate_tower_soak(current_set, expected_group, sw_bodies, se_bodies)
	if not soak_check["ok"]:
		return _fail_run(soak_check["fault"], "Set %d (%s): %s" % [current_set, active_group_id, soak_check["error"]])

	# Verify active tower side matches resolved slot for each soaking role (not just body counts!).
	for entry: Dictionary in current_resolution["sw"]:
		if not sw_bodies.has(entry["role"]):
			return _fail_run("wrong_tower_side", "Set %d: %s expected in SW tower (%s) but was not inside SW." % [current_set, entry["role"], entry["marker"]])
	for entry: Dictionary in current_resolution["se"]:
		if not se_bodies.has(entry["role"]):
			return _fail_run("wrong_tower_side", "Set %d: %s expected in SE tower (%s) but was not inside SE." % [current_set, entry["role"], entry["marker"]])

	# Spawn visual 90° full-angle cones / circles for flash feedback.
	active_cones.clear()
	active_circles.clear()
	var cur_debuffs: Dictionary = debuffs_by_set[current_set - 1]
	for role: String in expected_group:
		var m: String = cur_debuffs[role]
		var origin: Vector2 = role_pos[role]
		if m == R.MARKER_CONE:
			# Aim toward nearest OTHER player (real Spellwave bait rule).
			var nearest_pos: Vector2 = origin + (origin - ARENA_CENTER).normalized()
			var best_dist: float = INF
			for other: String in R.ALL_ROLES:
				if other == role:
					continue
				var d: float = origin.distance_to(role_pos[other])
				if d < best_dist:
					best_dist = d
					nearest_pos = role_pos[other]
			var facing: Vector2 = (nearest_pos - origin).normalized()
			active_cones.append({"origin": origin, "dir": facing, "full_deg": R.SPELLWAVE_CONE_FULL_DEG, "length": 220.0})
		elif m == R.MARKER_CIRCLE:
			active_circles.append({"center": origin, "radius": 38.0, "color": MARKER_COLORS["circle"]})
		elif m == R.MARKER_STACK:
			active_circles.append({"center": origin, "radius": 44.0, "color": MARKER_COLORS["stack"]})
	flash_timer = RESOLVE_FLASH_DURATION

	# Check whether D3 was clipped by another player's 90° cone (skip when D3 is the designated cone baiter).
	var d3_ns: Dictionary = current_resolution["non_soakers"]
	var d3_slot: String = d3_ns.get(controlled_role, {}).get("slot", "")
	var d3_is_cone_baiter: bool = (d3_slot == "sw_cone_bait" or d3_slot == "left_cone_bait" or d3_slot == "right_cone_bait")
	if not d3_is_cone_baiter:
		var d3_p: Vector2 = role_pos[controlled_role]
		for c: Dictionary in active_cones:
			if (c["origin"] as Vector2).distance_to(d3_p) > 2.0 and is_hit_by_cone(c["origin"], c["dir"], d3_p, c["full_deg"], c["length"]):
				return _fail_run("clipped_90deg_cone", "Set %d: D3 was clipped by a 90° Spellwave cone." % current_set)

	# Commit south-adjust previous slots only AFTER valid resolution.
	if preset == R.PRESET_SOUTH_ADJUST:
		prev_south_slots = {"SW": current_resolution["sw"], "SE": current_resolution["se"]}

	_log("Set %d PASS (Group %s) — %s" % [current_set, active_group_id, current_resolution["reason"]])
	current_set += 1
	arena_angle_deg = fmod(arena_angle_deg + 45.0 * rotation_dir, 360.0)
	_prepare_current_set()
	queue_redraw()
	return {"ok": true, "next_set": current_set}


func _fail_run(fault: String, detail: String) -> Dictionary:
	run_failed = true
	failure_detail = "%s [%s]" % [detail, fault]
	_log("FAIL: " + failure_detail)
	_refresh_ui()
	queue_redraw()
	return {"ok": false, "fault": fault, "error": detail}


func _log(msg: String) -> void:
	trace_log.append(msg)
	if trace_log.size() > 4:
		trace_log.pop_front()


func _refresh_ui() -> void:
	if lbl_status == null:
		return
	var pf_text: String = ""
	if past_future_by_set.has(current_set):
		pf_text = " | %s's End" % String(past_future_by_set[current_set]).capitalize()
	lbl_status.text = "Seed %d | Set %d/9%s | %.1fs | %s" % [
		seed_value,
		current_set,
		pf_text,
		maxf(0.0, phase_timer),
		("PAUSED" if paused else ("PASS" if run_finished else ("FAIL" if run_failed else "LIVE"))),
	]
	btn_preset.text = "Preset: " + _preset_label(preset)
	btn_mode.text = "Mode: " + _mode_name(mode)

	# Exam mode hides all hints/reasons until run fails or finishes (zero answer leakage).
	var show_hints: bool = (mode != Mode.EXAM) or run_failed or run_finished
	panel_hints.visible = show_hints
	if show_hints:
		if run_failed:
			lbl_reason.text = "FAILURE EVIDENCE\n" + failure_detail + "\n\nPress R to retry the same seed without mutating state."
		elif run_finished:
			lbl_reason.text = "COMPLETE!\nAll 8 tower sets + Set 9 Waymark A final bait cleared.\nPreset: " + _preset_label(preset)
		else:
			var grp_id: String = current_resolution.get("group", "-")
			var d3_m: String = "-"
			if current_set <= 8:
				d3_m = String(debuffs_by_set[current_set - 1].get(controlled_role, "-"))
			var sign_line: String = ""
			if current_set == 8 and set8_signs.has(controlled_role):
				sign_line = "\nD3 Handoff Sign: " + String(set8_signs[controlled_role]).to_upper()
			lbl_reason.text = "Mode: %s\nPreset: %s\nActive Group: %s\nGroup A (1,2,3,8): %s\nGroup B (4,5,6,7): %s\n\nD3 Marker: %s%s\n\nRule:\n%s" % [
				_mode_name(mode),
				_preset_label(preset),
				grp_id,
				str(groups.get("A", [])),
				str(groups.get("B", [])),
				d3_m,
				sign_line,
				current_resolution.get("reason", ""),
			]

	if run_failed:
		lbl_banner.text = "FAIL — " + failure_detail
	elif run_finished:
		lbl_banner.text = "CLEAR! All 8 tower sets + Final Bait complete."
	elif mode == Mode.EXAM:
		lbl_banner.text = "EXAM MODE — No hints shown until resolution."
	else:
		lbl_banner.text = ""

	lbl_log.text = "\n".join(trace_log)


func _draw() -> void:
	# Background
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 760)), Color(0.08, 0.09, 0.12), true)
	# Arena floor
	draw_circle(ARENA_CENTER, ARENA_RADIUS, Color(0.14, 0.16, 0.21))
	draw_arc(ARENA_CENTER, ARENA_RADIUS, 0.0, TAU, 64, Color(0.42, 0.46, 0.56), 2.5)
	# Subtle guide crosshairs
	draw_line(ARENA_CENTER + Vector2(-ARENA_RADIUS, 0), ARENA_CENTER + Vector2(ARENA_RADIUS, 0), Color(0.22, 0.25, 0.32), 1.0)
	draw_line(ARENA_CENTER + Vector2(0, -ARENA_RADIUS), ARENA_CENTER + Vector2(0, ARENA_RADIUS), Color(0.22, 0.25, 0.32), 1.0)

	# Fixed North Waymark A
	var wa: Vector2 = _waymark_a_pos()
	draw_circle(wa, 16.0, Color(0.86, 0.24, 0.28, 0.35))
	draw_arc(wa, 16.0, 0.0, TAU, 24, Color(0.98, 0.42, 0.44), 2.0)
	draw_string(ThemeDB.fallback_font, wa + Vector2(-5, 5), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

	# Towers for Sets 1..8
	if current_set <= 8:
		var towers: Dictionary = _tower_centers()
		for k: String in ["SW", "SE"]:
			var tc: Vector2 = towers[k]
			draw_circle(tc, TOWER_RADIUS, Color(0.20, 0.55, 0.72, 0.22))
			draw_arc(tc, TOWER_RADIUS, 0.0, TAU, 36, Color(0.36, 0.80, 0.96), 2.5)
			draw_string(ThemeDB.fallback_font, tc + Vector2(-10, -TOWER_RADIUS - 6), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.92, 1.0))

	# Resolution flash AoEs (90° full-angle cones & circles)
	for c: Dictionary in active_cones:
		_draw_cone(c["origin"], c["dir"], c["full_deg"], c["length"], Color(1.0, 0.55, 0.14, 0.28))
	for cir: Dictionary in active_circles:
		var col: Color = cir["color"]
		draw_circle(cir["center"], cir["radius"], Color(col.r, col.g, col.b, 0.20))
		draw_arc(cir["center"], cir["radius"], 0.0, TAU, 28, col, 1.5)

	# Guided ghost target & dashed line for D3 (never in Exam mode)
	if mode != Mode.EXAM and role_target.has(controlled_role):
		var tgt: Vector2 = role_target[controlled_role]
		draw_line(role_pos[controlled_role], tgt, Color(0.98, 0.82, 0.22, 0.65), 1.5)
		draw_arc(tgt, 18.0, 0.0, TAU, 24, Color(0.98, 0.82, 0.22, 0.9), 2.0)

	# Draw 8 party tokens
	for role: String in R.ALL_ROLES:
		if not role_pos.has(role):
			continue
		var p: Vector2 = role_pos[role]
		var col: Color = ROLE_COLORS[role]
		draw_circle(p, 14.0, col)
		if role == controlled_role:
			draw_arc(p, 18.0, 0.0, TAU, 24, Color(1.0, 0.92, 0.30), 2.5)
		draw_string(ThemeDB.fallback_font, p + Vector2(-9, 5), role, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		# Overhead marker badge
		if current_set <= 8:
			var m: String = debuffs_by_set[current_set - 1].get(role, "")
			if not m.is_empty():
				var mcol: Color = MARKER_COLORS.get(m, Color.WHITE)
				var tag: String = m.substr(0, 2).to_upper()
				if current_set == 8 and set8_signs.has(role):
					tag = String(set8_signs[role]).to_upper()
				draw_string(ThemeDB.fallback_font, p + Vector2(-10, -19), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, mcol)


func _draw_cone(origin: Vector2, dir: Vector2, full_deg: float, length: float, color: Color) -> void:
	var half_rad: float = deg_to_rad(full_deg * 0.5)
	var base_ang: float = dir.angle()
	var pts := PackedVector2Array([origin])
	var segs: int = 20
	for i in range(segs + 1):
		var a: float = base_ang - half_rad + (half_rad * 2.0 * float(i) / float(segs))
		pts.append(origin + Vector2(cos(a), sin(a)) * length)
	draw_colored_polygon(pts, color)
