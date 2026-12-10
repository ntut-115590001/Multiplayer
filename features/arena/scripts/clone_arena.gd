@tool
class_name CloneArena
extends StaticBody2D
## 複製鬼場地：外圍一圈牆＋兼顧遮蔽與迷宮轉角的障礙物。
## 供玩家移動碰撞、子彈擋牆、以及離敵人較遠的安全復活點選點使用。

## 場地大小（像素），左上角在這個節點的位置
@export var size: Vector2 = Vector2(1920, 1280):
	set(value):
		size = value
		_rebuild()
## 外牆厚度（像素）
@export_range(8, 200, 1, "suffix:px") var wall_thickness: float = 24.0:
	set(value):
		wall_thickness = value
		_rebuild()
## 場內障礙物（每一塊是一個長方形：位置 x、y，寬、高）
@export var obstacles: Array[Rect2] = [
	# 中央轉角迷宮區（四個方向都有寬通道可以繞）
	Rect2(760, 440, 140, 24),
	Rect2(760, 464, 24, 110),
	Rect2(1020, 440, 140, 24),
	Rect2(1136, 464, 24, 110),
	Rect2(760, 816, 140, 24),
	Rect2(760, 706, 24, 110),
	Rect2(1020, 816, 140, 24),
	Rect2(1136, 706, 24, 110),
	Rect2(928, 608, 64, 64),
	# 左側轉角掩體區
	Rect2(360, 160, 24, 220),
	Rect2(360, 500, 24, 280),
	Rect2(360, 900, 24, 220),
	Rect2(160, 360, 200, 24),
	Rect2(160, 896, 200, 24),
	Rect2(384, 628, 150, 24),
	# 右側轉角掩體區
	Rect2(1536, 160, 24, 220),
	Rect2(1536, 500, 24, 280),
	Rect2(1536, 900, 24, 220),
	Rect2(1560, 360, 200, 24),
	Rect2(1560, 896, 200, 24),
	Rect2(1386, 628, 150, 24),
	# 中間對射區遮蔽柱子
	Rect2(560, 220, 72, 72),
	Rect2(560, 988, 72, 72),
	Rect2(1288, 220, 72, 72),
	Rect2(1288, 988, 72, 72),
	Rect2(540, 480, 56, 56),
	Rect2(540, 744, 56, 56),
	Rect2(1324, 480, 56, 56),
	Rect2(1324, 744, 56, 56),
	Rect2(936, 180, 48, 110),
	Rect2(936, 990, 48, 110),
]:
	set(value):
		obstacles = value
		_rebuild()
## 地板顏色
@export var floor_color: Color = Color(0.12, 0.14, 0.18)
## 地板格線顏色
@export var grid_color: Color = Color(0.16, 0.19, 0.24)
## 牆壁和障礙物顏色
@export var wall_color: Color = Color(0.36, 0.40, 0.48)
## 牆壁高光邊框顏色
@export var wall_highlight_color: Color = Color(0.50, 0.55, 0.65)


func _ready() -> void:
	add_to_group("arena")
	_rebuild()


## 外牆裡面的可行走範圍（全域座標）
func inner_rect() -> Rect2:
	var margin: Vector2 = Vector2(wall_thickness, wall_thickness)
	return Rect2(global_position + margin, size - margin * 2.0)


## 某個全域座標是不是空地（不碰外牆也不碰任何障礙物）
func is_point_clear(pos: Vector2, pad: float = 28.0) -> bool:
	var area: Rect2 = inner_rect().grow(-pad)
	if not area.has_point(pos):
		return false
	var local_pos: Vector2 = to_local(pos)
	for rect: Rect2 in obstacles:
		if rect.grow(pad).has_point(local_pos):
			return false
	return true


## 找離 avoid_positions 盡量遠的安全復活座標（全域座標）
func find_safe_spawn(avoid_positions: Array[Vector2], pad: float = 34.0) -> Vector2:
	var area: Rect2 = inner_rect().grow(-pad)
	var best_point: Vector2 = area.get_center()
	var best_score: float = -1.0
	var cols: int = 12
	var rows: int = 8
	for ix: int in cols:
		var tx: float = (float(ix) + 0.5) / float(cols)
		for iy: int in rows:
			var ty: float = (float(iy) + 0.5) / float(rows)
			var candidate: Vector2 = Vector2(
				lerpf(area.position.x, area.end.x, tx),
				lerpf(area.position.y, area.end.y, ty)
			)
			if not is_point_clear(candidate, pad):
				continue
			var min_dist: float = INF
			for enemy_pos: Vector2 in avoid_positions:
				min_dist = minf(min_dist, candidate.distance_to(enemy_pos))
			# 加一點微小隨機值，讓同等安全的角落不會永遠落在同一點
			var score: float = (min_dist if min_dist < INF else 1000.0) + randf() * 24.0
			if score > best_score:
				best_score = score
				best_point = candidate
	return best_point


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child: Node in get_children():
		if child is CollisionShape2D:
			remove_child(child)
			child.queue_free()
	for rect: Rect2 in _wall_rects():
		var shape: CollisionShape2D = CollisionShape2D.new()
		var box: RectangleShape2D = RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.position = rect.get_center()
		add_child(shape)
	queue_redraw()


func _wall_rects() -> Array[Rect2]:
	var t: float = wall_thickness
	var rects: Array[Rect2] = [
		Rect2(0.0, 0.0, size.x, t),
		Rect2(0.0, size.y - t, size.x, t),
		Rect2(0.0, 0.0, t, size.y),
		Rect2(size.x - t, 0.0, t, size.y),
	]
	rects.append_array(obstacles)
	return rects


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), floor_color)
	var step: float = 64.0
	var x: float = step
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), grid_color, 1.0)
		x += step
	var y: float = step
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), grid_color, 1.0)
		y += step
	for rect: Rect2 in _wall_rects():
		draw_rect(rect, wall_color)
		draw_rect(rect, wall_highlight_color, false, 2.0)
