@tool
class_name CloneArena
extends StaticBody2D
## 複製鬼場地：外圍一圈牆＋兼顧遮蔽與迷宮轉角的障礙物（足以容納 5～16 人對戰）。
## 供玩家移動碰撞、子彈擋牆、以及離敵人較遠的安全復活點選點使用。

## 場地大小（像素），左上角在這個節點的位置
@export var size: Vector2 = Vector2(2240, 1440):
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
	Rect2(900, 500, 150, 24),
	Rect2(900, 524, 24, 120),
	Rect2(1190, 500, 150, 24),
	Rect2(1316, 524, 24, 120),
	Rect2(900, 916, 150, 24),
	Rect2(900, 796, 24, 120),
	Rect2(1190, 916, 150, 24),
	Rect2(1316, 796, 24, 120),
	Rect2(1084, 684, 72, 72),
	# 左側轉角掩體區
	Rect2(416, 160, 24, 250),
	Rect2(416, 540, 24, 360),
	Rect2(416, 1030, 24, 250),
	Rect2(180, 386, 236, 24),
	Rect2(180, 1030, 236, 24),
	Rect2(440, 708, 180, 24),
	# 右側轉角掩體區
	Rect2(1800, 160, 24, 250),
	Rect2(1800, 540, 24, 360),
	Rect2(1800, 1030, 24, 250),
	Rect2(1824, 386, 236, 24),
	Rect2(1824, 1030, 236, 24),
	Rect2(1620, 708, 180, 24),
	# 中間對射區遮蔽柱子
	Rect2(660, 230, 80, 80),
	Rect2(660, 1130, 80, 80),
	Rect2(1500, 230, 80, 80),
	Rect2(1500, 1130, 80, 80),
	Rect2(640, 520, 64, 64),
	Rect2(640, 856, 64, 64),
	Rect2(1536, 520, 64, 64),
	Rect2(1536, 856, 64, 64),
	Rect2(1096, 190, 48, 130),
	Rect2(1096, 1120, 48, 130),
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
	var cols: int = 14
	var rows: int = 9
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
