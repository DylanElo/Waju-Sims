# Copyright 2026
# All rights reserved.
# This file is released under "GNU General Public License 3.0".
# Please see the LICENSE file that should have been included as part of this package.

## Pure, deterministic, engine-independent resolver for Dancing Mad (Ultimate)
## Phase 2 Forsaken — Yan Flash Pilen presets.
##
## No scene tree, Node, or global RNG dependencies. Mirrors:
##   C:\Users\dylan\Projects\dmu-plans\dmu-p2-fixtures-v1.json (schemaVersion 1.0.0)
##
## Existing Waju baseline presets (Strat.RIN..ABBA) are NOT modified by this file.

class_name P2PilenResolver
extends RefCounted

const PRESET_PRIORITY := "yan_pilen_priority"
const PRESET_SOUTH_ADJUST := "yan_pilen_south_adjust"

const MARKER_CONE := "cone"
const MARKER_CIRCLE := "circle"
const MARKER_STACK := "stack"

const TOWER_SW := "SW"
const TOWER_SE := "SE"

const POS_INNER := "inner"
const POS_REAR := "rear"

const GROUP_A_SETS := [1, 2, 3, 8]
const GROUP_B_SETS := [4, 5, 6, 7]

const SPELLWAVE_CONE_FULL_DEG := 90.0
const SPELLWAVE_CONE_HALF_DEG := 45.0
const ALL_THINGS_ENDING_CONE_FULL_DEG := 180.0
const ALL_THINGS_ENDING_CONE_HALF_DEG := 90.0

## Role mapping (JP/canonical <-> Waju internal keys)
const ROLE_TO_WAJU := {
	"MT": "t1",
	"ST": "t2",
	"H1": "h1",
	"H2": "h2",
	"D1": "m1",
	"D2": "m2",
	"D3": "r1",
	"D4": "r2",
}

const WAJU_TO_ROLE := {
	"t1": "MT",
	"t2": "ST",
	"h1": "H1",
	"h2": "H2",
	"m1": "D1",
	"m2": "D2",
	"r1": "D3",
	"r2": "D4",
}

const SUPPORT_ROLES := ["MT", "ST", "H1", "H2"]
const DPS_ROLES := ["D1", "D2", "D3", "D4"]
const ALL_ROLES := ["MT", "ST", "H1", "H2", "D1", "D2", "D3", "D4"]

## Within-family tiebreak pending recorded JP POV confirmation.
const PRIORITY_ORDER := ["H1", "H2", "MT", "ST", "D1", "D2", "D3", "D4"]

## Yan Flash fixed pairs (matches Waju get_lp_partner_key).
const FIXED_PARTNER := {
	"MT": "H1",
	"H1": "MT",
	"ST": "H2",
	"H2": "ST",
	"D1": "D3",
	"D3": "D1",
	"D2": "D4",
	"D4": "D2",
}

const UNRESOLVED_FLAGS := {
	"withinFamilyTiebreakSource": "bmr_and_hona_pending_pov",
	"cloneFacing": "unverified_random_vs_closest",
	"finalBaitSnapshotTiming": "pending_recorded_jp_pov",
}


static func normalize_role(role_or_waju_key: String) -> String:
	if WAJU_TO_ROLE.has(role_or_waju_key):
		return WAJU_TO_ROLE[role_or_waju_key]
	if ROLE_TO_WAJU.has(role_or_waju_key):
		return role_or_waju_key
	return ""


static func to_waju_key(role_or_waju_key: String) -> String:
	var canonical := normalize_role(role_or_waju_key)
	if canonical.is_empty():
		return ""
	return ROLE_TO_WAJU[canonical]


static func _prio_index(role: String) -> int:
	return PRIORITY_ORDER.find(role)


static func _sort_by_priority(roles: Array) -> Array:
	var copy := roles.duplicate()
	copy.sort_custom(func(a: String, b: String) -> bool:
		return _prio_index(a) < _prio_index(b)
	)
	return copy


static func _fail(fault: String, message: String) -> Dictionary:
	return {
		"ok": false,
		"fault": fault,
		"error": message,
		"unresolved_flags": UNRESOLVED_FLAGS.duplicate(),
	}


## Validates initial 8 debuffs and returns Group A (sets 1,2,3,8) and Group B (sets 4,5,6,7).
## Contract: exactly 1 stack among supports and 1 among DPS; remaining 3 supports share
## one type (cone or circle) and remaining 3 DPS share the opposite type.
static func compute_groups(initial_debuffs: Dictionary) -> Dictionary:
	if initial_debuffs.size() != 8:
		return _fail("invalid_debuff_count", "Expected 8 role debuffs, got %d." % initial_debuffs.size())

	var sup_stack: Array[String] = []
	var sup_other: Array[String] = []
	var dps_stack: Array[String] = []
	var dps_other: Array[String] = []

	for role in ALL_ROLES:
		if not initial_debuffs.has(role):
			return _fail("missing_role_debuff", "Missing initial debuff for role %s." % role)
		var m: String = initial_debuffs[role]
		if m != MARKER_CONE and m != MARKER_CIRCLE and m != MARKER_STACK:
			return _fail("invalid_marker", "Invalid marker '%s' for role %s." % [m, role])
		if SUPPORT_ROLES.has(role):
			if m == MARKER_STACK:
				sup_stack.append(role)
			else:
				sup_other.append(m)
		else:
			if m == MARKER_STACK:
				dps_stack.append(role)
			else:
				dps_other.append(m)

	if sup_stack.size() != 1 or dps_stack.size() != 1:
		return _fail("invalid_stack_distribution", "Expected 1 support stack and 1 DPS stack.")

	for m in sup_other:
		if m != sup_other[0]:
			return _fail("inconsistent_support_markers", "Non-stack supports must share one marker type.")
	for m in dps_other:
		if m != dps_other[0]:
			return _fail("inconsistent_dps_markers", "Non-stack DPS must share one marker type.")
	if sup_other[0] == dps_other[0]:
		return _fail("same_side_markers", "Support and DPS non-stack markers must be opposite.")

	var sup_s := sup_stack[0]
	var dps_s := dps_stack[0]
	var group_a := _sort_by_priority([sup_s, FIXED_PARTNER[sup_s], dps_s, FIXED_PARTNER[dps_s]])
	var group_b: Array = []
	for role in PRIORITY_ORDER:
		if not group_a.has(role):
			group_b.append(role)

	return {
		"ok": true,
		"group_a": group_a,
		"group_b": group_b,
		"group_a_sets": GROUP_A_SETS.duplicate(),
		"group_b_sets": GROUP_B_SETS.duplicate(),
	}


static func _active_group_for_set(tower_set: int) -> String:
	if GROUP_A_SETS.has(tower_set):
		return "A"
	if GROUP_B_SETS.has(tower_set):
		return "B"
	return ""


static func _slot(role: String, marker: String, tower: String, position: String) -> Dictionary:
	return {
		"role": role,
		"waju_key": ROLE_TO_WAJU[role],
		"marker": marker,
		"tower": tower,
		"position": position,
	}


static func _non_soakers_for_set(inactive_roles: Array, is_odd: bool) -> Dictionary:
	var out := {}
	for role: String in inactive_roles:
		var is_healer: bool = (role == "H1" or role == "H2")
		var is_tank: bool = (role == "MT" or role == "ST")
		var is_melee: bool = (role == "D1" or role == "D2")
		if is_odd:
			if is_healer:
				out[role] = {"side": "left", "slot": "sw_cone_bait"}
			elif is_tank:
				out[role] = {"side": "left", "slot": "sw_stack_help"}
			else:
				out[role] = {"side": "right", "slot": "se_stack_help"}
		else:
			if is_healer:
				out[role] = {"side": "left", "slot": "left_cone_bait"}
			elif is_tank:
				out[role] = {"side": "left", "slot": "nw_clone_bait"}
			elif is_melee:
				out[role] = {"side": "right", "slot": "ne_clone_bait"}
			else:
				out[role] = {"side": "right", "slot": "right_cone_bait"}
	return out


## Resolves one tower set (1..8) or final bait (9).
## Required keys in state:
##   preset: PRESET_PRIORITY or PRESET_SOUTH_ADJUST
##   tower_set: int (1..9)
##   groups: { "A": Array[String], "B": Array[String] }
##   debuffs: Dictionary (role -> "cone"|"circle"|"stack") for the 4 active soakers
## Optional keys:
##   previous_slots: { "SW": Array[Dictionary], "SE": Array[Dictionary] } (for south-adjust sets 2,3,5,6,7)
##   set8_signs: Dictionary (role -> "Bind1"|"Ignore1"|"Bind2"|"Ignore2") (required for Set 8)
##   past_future: "past" or "future" (used for Set 9 final bait)
static func resolve_set(state: Dictionary) -> Dictionary:
	var preset: String = state.get("preset", "")
	if preset != PRESET_PRIORITY and preset != PRESET_SOUTH_ADJUST:
		return _fail("unknown_preset", "Unknown preset '%s'." % preset)

	var tower_set: int = int(state.get("tower_set", 0))
	if tower_set < 1 or tower_set > 9:
		return _fail("invalid_tower_set", "tower_set must be 1..9, got %d." % tower_set)

	if tower_set == 9:
		var pf: String = state.get("past_future", "")
		if pf != "past" and pf != "future":
			return _fail("invalid_past_future", "Set 9 requires past_future 'past' or 'future'.")
		return {
			"ok": true,
			"preset": preset,
			"tower_set": 9,
			"coordinate_frame": "arena_fixed_waymark_A_true_north",
			"target": "Waymark A",
			"wait_rule": "wait_close_at_A" if pf == "past" else "wait_far_cross_then_A",
			"reason": "Final bait moves to Waymark A (true north) after Set 8.",
			"unresolved_flags": UNRESOLVED_FLAGS.duplicate(),
		}

	var groups: Dictionary = state.get("groups", {})
	var group_id := _active_group_for_set(tower_set)
	var other_group_id := "B" if group_id == "A" else "A"
	var active_roles: Array = groups.get(group_id, [])
	var inactive_roles: Array = groups.get(other_group_id, [])
	if active_roles.size() != 4 or inactive_roles.size() != 4:
		return _fail("invalid_group_size", "Both groups must contain exactly 4 roles.")

	var debuffs: Dictionary = state.get("debuffs", {})
	for role in active_roles:
		if not debuffs.has(role):
			return _fail("missing_active_debuff", "Missing debuff for active role %s on Set %d." % [role, tower_set])

	var is_odd := (tower_set % 2 == 1)

	# Set 8: both presets resolve via Set 3 handoff signs (Bind1/Ignore1 -> SW, Bind2/Ignore2 -> SE).
	if tower_set == 8:
		var signs: Dictionary = state.get("set8_signs", {})
		var seen := {}
		var sw8: Array = []
		var se8: Array = []
		for role in active_roles:
			if not signs.has(role):
				return _fail("missing_handoff_sign", "Missing Set 8 handoff sign for role %s." % role)
			var sign: String = String(signs[role]).to_lower()
			if seen.has(sign):
				return _fail("duplicate_handoff_sign", "Duplicate Set 8 sign '%s' assigned to %s and %s." % [sign, seen[sign], role])
			seen[sign] = role
			var m: String = debuffs[role]
			if sign == "bind1":
				sw8.append(_slot(role, m, TOWER_SW, POS_INNER))
			elif sign == "ignore1":
				sw8.append(_slot(role, m, TOWER_SW, POS_REAR))
			elif sign == "bind2":
				se8.append(_slot(role, m, TOWER_SE, POS_INNER))
			elif sign == "ignore2":
				se8.append(_slot(role, m, TOWER_SE, POS_REAR))
			else:
				return _fail("invalid_handoff_sign", "Invalid Set 8 sign '%s' for role %s." % [sign, role])
		if sw8.size() != 2 or se8.size() != 2:
			return _fail("invalid_handoff_partition", "Set 8 signs must partition 2 SW and 2 SE.")
		return {
			"ok": true,
			"preset": preset,
			"tower_set": 8,
			"group": group_id,
			"parity": "even",
			"sw": sw8,
			"se": se8,
			"non_soakers": _non_soakers_for_set(inactive_roles, false),
			"reason": "Set 8 resolves by Set 3 handoff signs (Bind1/Ignore1 SW, Bind2/Ignore2 SE).",
			"unresolved_flags": UNRESOLVED_FLAGS.duplicate(),
		}

	# Validate active marker counts before assigning.
	var cones: Array = []
	var circles: Array = []
	var stacks: Array = []
	for role in active_roles:
		match debuffs[role]:
			MARKER_CONE:
				cones.append(role)
			MARKER_CIRCLE:
				circles.append(role)
			MARKER_STACK:
				stacks.append(role)
			_:
				return _fail("invalid_marker", "Invalid marker '%s' for role %s." % [debuffs[role], role])

	if is_odd:
		if stacks.size() != 2 or cones.size() != 1 or circles.size() != 1:
			return _fail("invalid_odd_markers", "Odd Set %d requires 2 stack, 1 cone, 1 circle." % tower_set)
	else:
		if cones.size() != 2 or circles.size() != 2:
			return _fail("invalid_even_markers", "Even Set %d requires 2 cone, 2 circle." % tower_set)

	var sw: Array = []
	var se: Array = []
	var reason := ""

	if preset == PRESET_PRIORITY:
		if is_odd:
			var sorted_stacks := _sort_by_priority(stacks)
			sw = [
				_slot(cones[0], MARKER_CONE, TOWER_SW, POS_REAR),
				_slot(sorted_stacks[0], MARKER_STACK, TOWER_SW, POS_INNER),
			]
			se = [
				_slot(circles[0], MARKER_CIRCLE, TOWER_SE, POS_REAR),
				_slot(sorted_stacks[1], MARKER_STACK, TOWER_SE, POS_INNER),
			]
			reason = "Pilen priority odd: cone SW rear, circle SE rear; stacks H>T>M>R."
		else:
			# Per-marker sorting (NOT flat sort — fixes BMR Phase2.cs:625 latent bug).
			var sorted_cones := _sort_by_priority(cones)
			var sorted_circles := _sort_by_priority(circles)
			sw = [
				_slot(sorted_cones[0], MARKER_CONE, TOWER_SW, POS_INNER),
				_slot(sorted_circles[0], MARKER_CIRCLE, TOWER_SW, POS_REAR),
			]
			se = [
				_slot(sorted_cones[1], MARKER_CONE, TOWER_SE, POS_INNER),
				_slot(sorted_circles[1], MARKER_CIRCLE, TOWER_SE, POS_REAR),
			]
			reason = "Pilen priority even: per-marker H>T>M>R (1 cone inner + 1 circle rear per tower)."
	else:
		# PRESET_SOUTH_ADJUST
		if tower_set == 1:
			var left_stack := ""
			var right_stack := ""
			for s in stacks:
				if SUPPORT_ROLES.has(s):
					left_stack = s
				else:
					right_stack = s
			if left_stack.is_empty() or right_stack.is_empty():
				return _fail("invalid_set1_stacks", "Set 1 requires 1 support stack (SW) and 1 DPS stack (SE).")
			sw = [
				_slot(cones[0], MARKER_CONE, TOWER_SW, POS_REAR),
				_slot(left_stack, MARKER_STACK, TOWER_SW, POS_INNER),
			]
			se = [
				_slot(circles[0], MARKER_CIRCLE, TOWER_SE, POS_REAR),
				_slot(right_stack, MARKER_STACK, TOWER_SE, POS_INNER),
			]
			reason = "Pilen south-adjust Set 1: support left (SW), DPS right (SE)."
		elif tower_set == 4:
			# Explicit Yan Flash Set 4 rule: Healer/Melee left (SW), Tank/Ranged right (SE).
			var left_roles: Array = []
			var right_roles: Array = []
			for role in active_roles:
				if role == "H1" or role == "H2" or role == "D1" or role == "D2":
					left_roles.append(role)
				else:
					right_roles.append(role)
			if left_roles.size() != 2 or right_roles.size() != 2:
				return _fail("invalid_set4_partition", "Set 4 H/M vs T/R rule requires 2 left and 2 right.")
			if debuffs[left_roles[0]] == debuffs[left_roles[1]]:
				return _fail("set4_same_marker_collision", "Set 4 left pair has identical markers; requires explicit collision rule.")
			sw = _order_even_slots(left_roles, debuffs, TOWER_SW)
			se = _order_even_slots(right_roles, debuffs, TOWER_SE)
			reason = "Pilen south-adjust Set 4: Healer/Melee left (SW), Tank/Ranged right (SE)."
		else:
			var prev: Dictionary = state.get("previous_slots", {})
			if not prev.has(TOWER_SW) or not prev.has(TOWER_SE):
				return _fail("missing_previous_slots", "South-adjust Set %d requires previous_slots." % tower_set)
			var prev_sw: Array = prev[TOWER_SW]
			var prev_se: Array = prev[TOWER_SE]
			var side_of := {}
			var pos_of := {}
			for entry in prev_sw:
				side_of[entry["role"]] = TOWER_SW
				pos_of[entry["role"]] = entry["position"]
			for entry in prev_se:
				side_of[entry["role"]] = TOWER_SE
				pos_of[entry["role"]] = entry["position"]

			if is_odd:
				var s_sw: Array = []
				var s_se: Array = []
				for s in stacks:
					if side_of.get(s, "") == TOWER_SW:
						s_sw.append(s)
					else:
						s_se.append(s)
				var sw_stack := ""
				var se_stack := ""
				if s_sw.size() == 2:
					# Both stacks on SW -> southern (rear) stack swaps to SE.
					sw_stack = s_sw[0] if pos_of.get(s_sw[0], "") == POS_INNER else s_sw[1]
					se_stack = s_sw[1] if sw_stack == s_sw[0] else s_sw[0]
					reason = "South-adjust odd: both stacks on SW; rear player (%s) swapped to SE." % se_stack
				elif s_se.size() == 2:
					se_stack = s_se[0] if pos_of.get(s_se[0], "") == POS_INNER else s_se[1]
					sw_stack = s_se[1] if se_stack == s_se[0] else s_se[0]
					reason = "South-adjust odd: both stacks on SE; rear player (%s) swapped to SW." % sw_stack
				else:
					sw_stack = s_sw[0]
					se_stack = s_se[0]
					reason = "South-adjust odd: stacks already split; sides retained."
				sw = [
					_slot(cones[0], MARKER_CONE, TOWER_SW, POS_REAR),
					_slot(sw_stack, MARKER_STACK, TOWER_SW, POS_INNER),
				]
				se = [
					_slot(circles[0], MARKER_CIRCLE, TOWER_SE, POS_REAR),
					_slot(se_stack, MARKER_STACK, TOWER_SE, POS_INNER),
				]
			else:
				var c_sw: Array = []
				var c_se: Array = []
				for c in cones:
					if side_of.get(c, "") == TOWER_SW:
						c_sw.append(c)
					else:
						c_se.append(c)
				var sw_cone := ""
				var se_cone := ""
				var sw_circle := ""
				var se_circle := ""
				if c_sw.size() == 2:
					# Both cones on SW -> rear cone swaps to SE; rear circle swaps to SW.
					sw_cone = c_sw[0] if pos_of.get(c_sw[0], "") == POS_INNER else c_sw[1]
					se_cone = c_sw[1] if sw_cone == c_sw[0] else c_sw[0]
					sw_circle = circles[0] if pos_of.get(circles[0], "") == POS_REAR else circles[1]
					se_circle = circles[1] if sw_circle == circles[0] else circles[0]
					reason = "South-adjust even: cone collision on SW; rear players swapped sides."
				elif c_se.size() == 2:
					se_cone = c_se[0] if pos_of.get(c_se[0], "") == POS_INNER else c_se[1]
					sw_cone = c_se[1] if se_cone == c_se[0] else c_se[0]
					se_circle = circles[0] if pos_of.get(circles[0], "") == POS_REAR else circles[1]
					sw_circle = circles[1] if se_circle == circles[0] else circles[0]
					reason = "South-adjust even: cone collision on SE; rear players swapped sides."
				else:
					sw_cone = c_sw[0]
					se_cone = c_se[0]
					sw_circle = circles[0] if side_of.get(circles[0], "") == TOWER_SW else circles[1]
					se_circle = circles[1] if sw_circle == circles[0] else circles[0]
					reason = "South-adjust even: no collision; previous sides retained."
				sw = [
					_slot(sw_cone, MARKER_CONE, TOWER_SW, POS_INNER),
					_slot(sw_circle, MARKER_CIRCLE, TOWER_SW, POS_REAR),
				]
				se = [
					_slot(se_cone, MARKER_CONE, TOWER_SE, POS_INNER),
					_slot(se_circle, MARKER_CIRCLE, TOWER_SE, POS_REAR),
				]

	return {
		"ok": true,
		"preset": preset,
		"tower_set": tower_set,
		"group": group_id,
		"parity": "odd" if is_odd else "even",
		"sw": sw,
		"se": se,
		"non_soakers": _non_soakers_for_set(inactive_roles, is_odd),
		"reason": reason,
		"unresolved_flags": UNRESOLVED_FLAGS.duplicate(),
	}


static func _order_even_slots(pair: Array, debuffs: Dictionary, tower: String) -> Array:
	var r0: String = pair[0]
	var r1: String = pair[1]
	if debuffs[r0] == MARKER_CONE:
		return [
			_slot(r0, MARKER_CONE, tower, POS_INNER),
			_slot(r1, MARKER_CIRCLE, tower, POS_REAR),
		]
	return [
		_slot(r1, MARKER_CONE, tower, POS_INNER),
		_slot(r0, MARKER_CIRCLE, tower, POS_REAR),
	]


## Non-mutating soak validator replacing Waju's count-only check_towers() for Pilen drills.
static func validate_tower_soak(
	tower_set: int,
	expected_group_roles: Array,
	sw_bodies: Array,
	se_bodies: Array
) -> Dictionary:
	if sw_bodies.size() != 2 or se_bodies.size() != 2:
		return _fail(
			"invalid_tower_count",
			"Set %d expected 2+2 bodies, got SW=%d, SE=%d." % [tower_set, sw_bodies.size(), se_bodies.size()]
		)
	var seen := {}
	for role in sw_bodies + se_bodies:
		if seen.has(role):
			return _fail("duplicate_soaker", "Set %d role %s soaked more than one tower." % [tower_set, role])
		seen[role] = true
		if not expected_group_roles.has(role):
			return _fail("wrong_group_member", "Set %d role %s is not in the active soaking group." % [tower_set, role])
	return {"ok": true, "tower_set": tower_set}


## Verifies Spellwave cone full angle matches confirmed 90° (flags Waju's 123° outlier).
static func validate_cone_angle(full_angle_deg: float) -> Dictionary:
	if not is_equal_approx(full_angle_deg, SPELLWAVE_CONE_FULL_DEG):
		return _fail(
			"cone_angle_mismatch",
			"Expected confirmed %.1f deg full Spellwave cone (45 deg half), got %.1f deg." % [SPELLWAVE_CONE_FULL_DEG, full_angle_deg]
		)
	return {"ok": true, "full_angle_deg": full_angle_deg}
