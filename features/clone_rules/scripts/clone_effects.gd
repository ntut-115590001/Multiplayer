class_name CloneEffects
extends Node2D
## 複製鬼場上特效（每台自己畫）：開槍光圈、子彈相撞火花、命中感染波紋、復活光環。

var _bursts: Array[Dictionary] = []


func _ready() -> void:
	Net.instance().event.connect(_on_event)


func _process(delta: float) -> void:
	if _bursts.is_empty():
		return
	var kept: Array[Dictionary] = []
	for item: Dictionary in _bursts:
		var age: float = float(item["age"]) + delta
		if age < float(item["life"]):
			item["age"] = age
			kept.append(item)
	_bursts = kept
	queue_redraw()


func _on_event(event_name: String, data: Dictionary, _from_id: int) -> void:
	match event_name:
		"clone_shoot":
			var is_ghost_shot: bool = String(data.get("team", "")) == CloneBullet.TEAM_GHOST
			_bursts.append({
				"pos": data.get("at", Vector2.ZERO),
				"color": Color(1.0, 0.35, 0.4) if is_ghost_shot else Color(0.45, 0.92, 1.0),
				"radius": 18.0 if is_ghost_shot else 12.0,
				"age": 0.0,
				"life": 0.16,
				"sparks": false,
			})
		"clone_cancel":
			_bursts.append({
				"pos": data.get("at", Vector2.ZERO),
				"color": Color(1.0, 0.92, 0.50),
				"radius": 28.0,
				"age": 0.0,
				"life": 0.28,
				"sparks": true,
			})
		"clone_hit":
			var origin_died: bool = bool(data.get("origin_died", false))
			var c: Color = Color(1.0, 0.2, 0.35) if origin_died else Color(1.0, 0.55, 0.2)
			if String(data.get("new_role", "")) == ClonePlayer.ROLE_DEAD and not origin_died:
				c = Color(0.45, 0.9, 1.0)
			_bursts.append({
				"pos": data.get("at", Vector2.ZERO),
				"color": c,
				"radius": 84.0 if origin_died else 46.0,
				"age": 0.0,
				"life": 0.45 if origin_died else 0.32,
				"sparks": origin_died,
			})
		"clone_respawn":
			_bursts.append({
				"pos": data.get("at", Vector2.ZERO),
				"color": Color(0.75, 0.55, 1.0),
				"radius": 38.0,
				"age": 0.0,
				"life": 0.34,
				"sparks": false,
			})
	queue_redraw()


func _draw() -> void:
	for item: Dictionary in _bursts:
		var t: float = clampf(float(item["age"]) / float(item["life"]), 0.0, 1.0)
		var pos: Vector2 = to_local(item["pos"] as Vector2)
		var c: Color = item["color"] as Color
		var max_r: float = float(item["radius"])
		var r: float = lerpf(6.0, max_r, t)
		draw_arc(pos, r, 0.0, TAU, 24, Color(c, 1.0 - t), 3.0)
		draw_circle(pos, r * 0.42, Color(1.0, 1.0, 1.0, (1.0 - t) * 0.45))
		if bool(item.get("sparks", false)):
			for i: int in 4:
				var angle: float = (float(i) + 0.5) * (TAU / 4.0)
				var dir: Vector2 = Vector2.RIGHT.rotated(angle)
				draw_line(pos + dir * (r * 0.55), pos + dir * (r * 1.15), Color(c, 1.0 - t), 2.5)
