class_name CloneEffects
extends Node2D
## 複製鬼場上特效（每台自己畫）：子彈相撞抵消火花、開槍光圈。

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
	if event_name == "clone_cancel":
		_bursts.append({
			"pos": data.get("at", Vector2.ZERO),
			"color": Color(1.0, 0.92, 0.50),
			"radius": 26.0,
			"age": 0.0,
			"life": 0.28,
		})
		queue_redraw()


func _draw() -> void:
	for item: Dictionary in _bursts:
		var t: float = clampf(float(item["age"]) / float(item["life"]), 0.0, 1.0)
		var pos: Vector2 = to_local(item["pos"] as Vector2)
		var c: Color = item["color"] as Color
		var r: float = lerpf(6.0, float(item["radius"]), t)
		draw_arc(pos, r, 0.0, TAU, 24, Color(c, 1.0 - t), 3.0)
		draw_circle(pos, r * 0.45, Color(1.0, 1.0, 1.0, (1.0 - t) * 0.6))
