extends SceneTree

func _init() -> void:
	var scene: PackedScene = load("res://main.tscn")
	if scene == null:
		printerr("FAIL: Could not load res://main.tscn")
		quit(1)
		return
	var game = scene.instantiate()
	root.add_child(game)

	var passed := 0
	var failed := 0

	# 1. Pass full 8 sets + Set 9 for both presets in Observe mode (seed 20270101)
	var trace_prio: Array = []
	for preset in ["yan_pilen_priority", "yan_pilen_south_adjust"]:
		game.start_run(20270101, preset, 0) # Mode.OBSERVE
		var ok_all := true
		for s in range(1, 10):
			game.snap_all_to_targets()
			var res: Dictionary = game.resolve_current_set()
			if preset == "yan_pilen_priority":
				trace_prio.append("%d:%s" % [s, str(res.get("ok", false))])
			if not res.get("ok", false):
				printerr("FAIL full run preset=", preset, " set=", s, " err=", res)
				ok_all = false
				break
		if ok_all and game.run_finished and not game.run_failed:
			passed += 1
		else:
			failed += 1

	# 2. Determinism check: identical seed produces identical Set 1-9 resolution
	game.start_run(20270101, "yan_pilen_priority", 0)
	var trace_prio_2: Array = []
	for s in range(1, 10):
		game.snap_all_to_targets()
		var res2: Dictionary = game.resolve_current_set()
		trace_prio_2.append("%d:%s" % [s, str(res2.get("ok", false))])
	if trace_prio == trace_prio_2:
		passed += 1
	else:
		printerr("FAIL determinism")
		failed += 1

	# 3. Intentional fail case: D3 moves to wrong tower / leaves tower empty
	game.start_run(20270101, "yan_pilen_priority", 1) # Mode.GUIDED
	game.snap_all_to_targets()
	game.role_pos["D3"] = Vector2(640.0, 390.0) # Center (neither tower)
	var fail_res: Dictionary = game.resolve_current_set()
	if (not fail_res.get("ok", true)) and game.run_failed:
		passed += 1
	else:
		printerr("FAIL intentional wrong-position case did not fail: ", fail_res)
		failed += 1

	# 4. Cone angle geometry check: 50° off centerline must be SAFE under 90° full-angle cone (NOT 123°)
	var origin := Vector2.ZERO
	var facing := Vector2.RIGHT
	var pt_50 := Vector2(cos(deg_to_rad(50.0)), sin(deg_to_rad(50.0))) * 100.0
	var pt_40 := Vector2(cos(deg_to_rad(40.0)), sin(deg_to_rad(40.0))) * 100.0
	var hit_50_90: bool = game.is_hit_by_cone(origin, facing, pt_50, 90.0, 200.0)
	var hit_40_90: bool = game.is_hit_by_cone(origin, facing, pt_40, 90.0, 200.0)
	var hit_50_123: bool = game.is_hit_by_cone(origin, facing, pt_50, 123.0, 200.0)
	if (not hit_50_90) and hit_40_90 and hit_50_123:
		passed += 1
	else:
		printerr("FAIL cone boundary: 50@90=", hit_50_90, " 40@90=", hit_40_90, " 50@123=", hit_50_123)
		failed += 1

	print("STANDALONE_P2_SMOKE: passed=%d failed=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)
