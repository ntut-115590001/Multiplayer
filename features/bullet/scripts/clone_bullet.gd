class_name CloneBullet
extends Node2D
## 複製鬼遠程子彈：只在主機移動與判定碰撞，透過 NetSync 同步給所有電腦顯示。
## 規則：速度可閃躲、無友傷、撞牆消失、雙方陣營子彈相撞抵消、打中敵人一擊斃命。

const TEAM_VILLAGER: String = "villager"
const TEAM_GHOST: String = "ghost"

## 屬於哪一方的子彈（"villager" 或 "ghost"）
var team: String = TEAM_VILLAGER:
	set(value):
		team = value
		queue_redraw()
## 飛行方向（單位向量，同步給客戶端畫尾巴方向）
var direction: Vector2 = Vector2.RIGHT:
	set(value):
		direction = value
		queue_redraw()

## 主機用：射出者的玩家編號
var shooter_id: int = 0
## 主機用：飛行速度（像素／秒）
var speed: float = 400.0
## 主機用：碰撞半徑（像素）
var hit_radius: float = 7.0
## 主機用：最長存活秒數
var max_lifetime: float = 4.5
## 主機用：對應規則節點
var rules: CloneRules

var _age: float = 0.0
var _consumed: bool = false


func _init() -> void:
	var sync: NetSync = NetSync.new()
	sync.name = "BulletSync"
	sync.every_frame = ["position"]
	sync.on_change = ["team", "direction"]
	add_child(sync)


func _ready() -> void:
	add_to_group("bullets")
	if team == TEAM_GHOST:
		hit_radius = 9.0


func _physics_process(delta: float) -> void:
	if not Net.is_host() or _consumed:
		return
	_age += delta
	if _age >= max_lifetime:
		_consume()
		return

	var prev_pos: Vector2 = global_position
	var dir: Vector2 = direction.normalized() if direction.length_squared() > 0.01 else Vector2.RIGHT
	var next_pos: Vector2 = prev_pos + dir * speed * delta

	# 1. 檢查是否與敵方陣營子彈相撞抵消
	for node: Node in get_tree().get_nodes_in_group("bullets"):
		var other: CloneBullet = node as CloneBullet
		if other == null or other == self or other._consumed:
			continue
		if other.team == team:
			continue
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(other.global_position, prev_pos, next_pos)
		if closest.distance_to(other.global_position) <= hit_radius + other.hit_radius + 4.0:
			var mid: Vector2 = (closest + other.global_position) * 0.5
			_consumed = true
			other._consumed = true
			Net.send("clone_cancel", {"at": mid})
			other.queue_free()
			queue_free()
			return

	# 2. 檢查是否撞到牆壁或障礙物（第 1 物理層）
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space != null:
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(prev_pos, next_pos + dir * hit_radius, 1)
		var wall_hit: Dictionary = space.intersect_ray(query)
		if not wall_hit.is_empty():
			_consume()
			return

	global_position = next_pos

	# 3. 檢查是否打中敵方玩家（無友傷）
	for node: Node in get_tree().get_nodes_in_group("players"):
		var cp: ClonePlayer = node as ClonePlayer
		if cp == null or not cp.is_alive_fighter():
			continue
		if team == TEAM_VILLAGER and cp.is_villager():
			continue
		if team == TEAM_GHOST and cp.is_ghost():
			continue
		if cp.peer_id == shooter_id:
			continue
		var closest_p: Vector2 = Geometry2D.get_closest_point_to_segment(cp.global_position, prev_pos, next_pos)
		if closest_p.distance_to(cp.global_position) <= hit_radius + cp.radius:
			_consumed = true
			if rules != null:
				rules.on_bullet_hit(shooter_id, team, cp)
			queue_free()
			return


func _consume() -> void:
	_consumed = true
	queue_free()


func _draw() -> void:
	var dir: Vector2 = direction.normalized() if direction.length_squared() > 0.01 else Vector2.RIGHT
	var is_ghost_shot: bool = team == TEAM_GHOST
	var r: float = 9.0 if is_ghost_shot else 7.0
	var outer: Color = Color(0.95, 0.22, 0.30) if is_ghost_shot else Color(0.28, 0.85, 1.0)
	var inner: Color = Color(1.0, 0.82, 0.72) if is_ghost_shot else Color(0.92, 0.99, 1.0)
	draw_line(-dir * (r * 2.2), Vector2.ZERO, Color(outer, 0.55), r * 1.1)
	draw_circle(Vector2.ZERO, r + 2.0, Color(outer, 0.35))
	draw_circle(Vector2.ZERO, r, outer)
	draw_circle(Vector2.ZERO, r * 0.5, inner)
