extends SceneTree
## What a fight costs the server as it wears on: four bot players (two strong
## channellers, two Warders, kept alive) through a whole round, and every minute of
## fight time the cost of a tick (mean and worst), how many foes and effects, and
## where the time goes (Perf's parts) plus the snapshot that goes out.
##   godot --headless --path . -s tests/bench_sim.gd -- [activity] [minutes] [seed]
func _init() -> void:
	Rules.load_data()
	var a := OS.get_cmdline_user_args()
	var act: String = a[0] if a.size() > 0 else "tarwins_gap_watch"
	var minutes := float(a[1]) if a.size() > 1 else 25.0
	var sim := Sim.new(act, int(a[2]) if a.size() > 2 else 7)
	Perf.on = true
	var ids := []
	for i in 4:
		var p: Dictionary
		if i < 2:
			p = Profile.create({name = "C%d" % i, potential_pts = 8, affinity_pts = {fire = 4, air = 2}})
			for w in ["fireball", "hammer_of_air", "lightning", "blossoms_of_fire", "arrows_of_fire", "wall_of_air"]:
				p.weaves[w] = {known = true, xp = 0.0}
		else:
			p = Profile.create({name = "W%d" % i, cls = "warder", stat_pts = {might = 4, quickness = 3, endurance = 3}, kit = Rules.CLASSES.warder.kit})
		ids.append(sim.add_player(p))
	var dt := 1.0 / 30.0
	var win := {n = 0, sum = 0, worst = 0, snap = 0}
	var next := 60.0
	var t_all := Time.get_ticks_msec()
	print("BENCH %s, %d players" % [act, ids.size()])
	while sim.t < minutes * 60.0 and not sim.over:
		for id in ids:
			var p: Dictionary = sim.ents[id]
			p.hp = p.max_hp   # kept alive: the load of a round that lasts
			p.downed = false; p.alive = true
			Bot.drive(sim, id)
		var before: Dictionary = Perf._acc.duplicate()
		var nev := 0
		var us := Time.get_ticks_usec()
		sim.step(dt)
		var cost := Time.get_ticks_usec() - us
		nev = sim.events.size()
		if cost > win.worst:
			var parts := []
			for k in Perf._acc:
				var d: int = int(Perf._acc[k]) - int(before.get(k, 0))
				if d > 2000: parts.append("%s %.1f" % [k, d / 1000.0])
			var kinds := {}
			for e in sim.events: kinds[e.e] = kinds.get(e.e, 0) + 1
			win.why = "%s, %d events %s" % [", ".join(parts), nev, str(kinds) if nev > 50 else ""]
		sim.events.clear()
		win.n += 1; win.sum += cost; win.worst = maxi(win.worst, cost)
		if win.n % 2 == 0:
			us = Time.get_ticks_usec()
			var s := sim.snapshot()
			var flat := PackedFloat32Array()
			for e in s.ents:
				flat.append_array(PackedFloat32Array(e))
			var bytes := var_to_bytes([s.t, flat, s.fx, s.round]).size()
			win.snap += Time.get_ticks_usec() - us
			win.bytes = bytes
		if sim.t >= next:
			next += 60.0
			var foes := 0
			for id in sim.ents:
				if sim.ents[id].alive and sim.ents[id].kind == "enemy": foes += 1
			var parts := []
			for k in Perf._acc:
				parts.append("%s %.2f" % [k, Perf._acc[k] / 1000.0 / win.n])
			print("      worst tick: %s" % win.get("why", ""))
			print("t=%4d s  tick mean %.2f ms worst %.1f ms  foes %3d  fx %3d  snap %.2f ms %d B  | %s" % [int(sim.t), win.sum / 1000.0 / win.n, win.worst / 1000.0, foes, sim.effects.size(), win.snap / 1000.0 / (win.n / 2.0), win.get("bytes", 0), ", ".join(parts)])
			Perf._acc = {}
			win = {n = 0, sum = 0, worst = 0, snap = 0}
	print("BENCH done: %.0f s of fight in %.1f s (over=%s)" % [sim.t, (Time.get_ticks_msec() - t_all) / 1000.0, sim.over])
	quit()
