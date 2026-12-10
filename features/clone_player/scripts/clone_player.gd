class_name ClonePlayer
extends NetPlayer
## 複製鬼玩家：WASD 移動、本地滑鼠瞄準、左鍵射擊請求、身分標籤與冷卻條。

const ROLE_VILLAGER: String = "villager"
const ROLE_ORIGIN_GHOST: String = "origin_ghost"
const ROLE_GHOST: String = "ghost"
const ROLE_DEAD: String = "dead"

## 操作的那台：瞄準方向（單位向量，每幀同步給主機與顯示用）
var aim_dir: Vector2 = Vector2.RIGHT
## 操作的那台：累計點擊開槍次數（變了才傳，主機收到後檢查冷卻與身分）
var shoot_count: int = 0

## 主機設定：目前跑速（每台同步）
var move_speed: float = 250.0:
	set(value):
		move_speed = value
		_apply_speed()
## 主機設定：目前身分的射擊冷卻秒數（0＝不能射擊）
var shoot_cd_max: float = 0.0
## 主機設定：成功射擊次數（變了就重置本機冷卻條並播開槍動畫）
var shoot_seq: int = 0:
	set(value):
		if shoot_seq == value:
			return
		shoot_seq = value
		_cd_left = shoot_cd_max
		_muzzle_flash = 0.12
## 主機設定：等待復活剩餘秒數（0＝不在等復活）
var respawn_shown: int = 0

var _role_label: Label
var _cd_left: float = 0.0
var _muzzle_flash: float = 0.0
var _last_facing: Vector2 = Vector2.RIGHT


func _init() -> void:
	super._init()
	var ctrl_sync: NetSync = NetSync.new()
	ctrl_sync.name = "CloneCtrlSync"
	ctrl_sync.every_frame = ["aim_dir"]
	ctrl_sync.on_change = ["shoot_count"]
	ctrl_sync.by_controller = true
	add_child(ctrl_sync)
	var host_sync: NetSync = NetSync.new()
	host_sync.name = "CloneHostSync"
	host_sync.every_frame = []
	host_sync.on_change = ["move_speed", "shoot_cd_max", "shoot_seq", "respawn_shown"]
	add_child(host_sync)


func _ready() -> void:
	super._ready()
	_role_label = Label.new()
	_role_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_role_label.size = Vector2(180, 22)
	_role_label.position = Vector2(-90, -radius - 48)
	_role_label.add_theme_font_size_override("font_size", 14)
	_role_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_role_label.add_theme_constant_override("outline_size", 4)
	add_child(_role_label)
	role_changed.connect(_on_role_changed)
	_apply_speed()
	_refresh_role_visuals()


## 是否為鬼方（包含初始鬼與普通鬼）
func is_ghost() -> bool:
	return role == ROLE_ORIGIN_GHOST or role == ROLE_GHOST


## 是否為初始鬼
func is_origin_ghost() -> bool:
	return role == ROLE_ORIGIN_GHOST


## 是否為村民
func is_villager() -> bool:
	return role == ROLE_VILLAGER


## 是否已永久陣亡（不能再復活）
func is_dead_out() -> bool:
	return role == ROLE_DEAD


## 是否為場上可戰鬥的活著玩家（沒永久陣亡、也不在等復活）
func is_alive_fighter() -> bool:
	return not is_dead_out() and not is_held()


func _physics_process(delta: float) -> void:
	if is_me():
		_update_local_aim_and_shoot()
	if is_simulated() and is_dead_out():
		_stay_in_arena()
	_update_collision()
	_cd_left = maxf(_cd_left - delta, 0.0)


func _process(delta: float) -> void:
	_muzzle_flash = maxf(_muzzle_flash - delta, 0.0)
	var waiting_respawn: bool = is_held() or respawn_shown > 0
	visible = not waiting_respawn
	modulate.a = 0.35 if is_dead_out() else 1.0
	queue_redraw()


func _update_local_aim_and_shoot() -> void:
	if input != null and input.move != Vector2.ZERO:
		_last_facing = input.move.normalized()
	if is_guest():
		aim_dir = _last_facing
	else:
		var mouse_offset: Vector2 = get_global_mouse_position() - global_position
		if mouse_offset.length_squared() > 4.0:
			aim_dir = mouse_offset.normalized()
	if not NetRound.is_playing(self):
		return
	if is_held() or is_dead_out():
		return
	var wants_shoot: bool = false
	if is_guest():
		wants_shoot = input != null and (input.action_held or input.interact_held)
	else:
		wants_shoot = Input.is_action_pressed("mouse_left")
	if wants_shoot and shoot_cd_max > 0.0 and _cd_left <= 0.0:
		_cd_left = 0.2
		shoot_count += 1


func _apply_speed() -> void:
	var mover: TopDownMover = get_node_or_null("Mover") as TopDownMover
	if mover != null:
		mover.speed = move_speed


func _on_role_changed(_new_role: String) -> void:
	_refresh_role_visuals()
	_update_collision()


func _refresh_role_visuals() -> void:
	if _role_label == null:
		return
	match role:
		ROLE_ORIGIN_GHOST:
			_role_label.text = "[初始鬼]"
			_role_label.modulate = Color(1.0, 0.25, 0.35)
		ROLE_GHOST:
			_role_label.text = "[鬼]"
			_role_label.modulate = Color(1.0, 0.55, 0.25)
		ROLE_VILLAGER:
			_role_label.text = "[村民]"
			_role_label.modulate = Color(0.45, 0.85, 1.0)
		ROLE_DEAD:
			_role_label.text = "[已陣亡]"
			_role_label.modulate = Color(0.7, 0.7, 0.7)
		_:
			_role_label.text = ""
	queue_redraw()


func _update_collision() -> void:
	if is_held():
		return
	var layer: int = 4
	var mask: int = 1
	if is_dead_out():
		layer = 0
		mask = 0
	if collision_layer != layer or collision_mask != mask:
		collision_layer = layer
		collision_mask = mask


## 永久陣亡旁觀者穿牆時，限制不能飛出場地外牆
func _stay_in_arena() -> void:
	var arena: Node = get_tree().get_first_node_in_group("arena")
	if arena == null or not arena.has_method("inner_rect"):
		return
	var area: Rect2 = (arena.call("inner_rect") as Rect2).grow(-radius)
	var at: Vector2 = global_position.clamp(area.position, area.end)
	if at == global_position:
		return
	var velocity: Vector2 = linear_velocity
	if at.x != global_position.x:
		velocity.x = 0.0
	if at.y != global_position.y:
		velocity.y = 0.0
	global_position = at
	linear_velocity = velocity
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, at))
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY, velocity)


func _body_color() -> Color:
	match role:
		ROLE_ORIGIN_GHOST:
			return Color(0.85, 0.16, 0.24)
		ROLE_GHOST:
			return Color(0.92, 0.44, 0.18)
		ROLE_VILLAGER:
			return Color(0.24, 0.68, 0.94)
		ROLE_DEAD:
			return Color(0.55, 0.58, 0.64)
		_:
			return color


func _draw() -> void:
	var fill: Color = _body_color()
	draw_circle(Vector2.ZERO, radius, fill)
	var rim: Color = Color.WHITE if is_me() else fill.darkened(0.45)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, rim, 3.0 if is_me() else 2.0)

	# 畫出瞄準方向（村民、初始鬼、或還沒分配身分的骨架階段都有槍口指標）
	var dir: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.01 else Vector2.RIGHT
	if role != ROLE_GHOST and role != ROLE_DEAD:
		var tip: Vector2 = dir * (radius + 10.0)
		var gun_color: Color = Color(1.0, 0.35, 0.4) if is_origin_ghost() else Color(0.85, 0.95, 1.0)
		draw_line(dir * (radius * 0.4), tip, gun_color, 5.0)
		if _muzzle_flash > 0.0:
			draw_circle(tip, 7.0, Color(1.0, 0.92, 0.45, _muzzle_flash / 0.12))

	# 眼睛朝瞄準方向微偏
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	draw_circle(dir * (radius * 0.35) + perp * (radius * 0.28), radius * 0.14, Color.BLACK)
	draw_circle(dir * (radius * 0.35) - perp * (radius * 0.28), radius * 0.14, Color.BLACK)

	# 鬼的外觀標記
	if is_origin_ghost():
		var pulse: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.008)
		var crimson: Color = Color(1.0, 0.2, 0.3)
		draw_arc(Vector2.ZERO, radius + 9.0, 0.0, TAU, 32, Color(crimson, 0.35 * pulse), 2.0)
		draw_arc(Vector2.ZERO, radius + 5.0, 0.0, TAU, 32, crimson, 3.5)
		for side: float in [-1.0, 1.0]:
			var base: Vector2 = Vector2(side * radius * 0.5, -radius * 0.78)
			draw_colored_polygon(
				PackedVector2Array([base + Vector2(-5.0, 0.0), base + Vector2(5.0, 0.0), base + Vector2(side * 6.0, -14.0)]),
				crimson
			)
	elif role == ROLE_GHOST:
		var orange: Color = Color(1.0, 0.58, 0.2)
		draw_arc(Vector2.ZERO, radius + 3.0, 0.0, TAU, 32, orange, 2.5)
		for side: float in [-1.0, 1.0]:
			var base: Vector2 = Vector2(side * radius * 0.45, -radius * 0.75)
			draw_colored_polygon(
				PackedVector2Array([base + Vector2(-4.0, 0.0), base + Vector2(4.0, 0.0), base + Vector2(side * 4.0, -10.0)]),
				orange
			)

	# 自己畫面的準星與射擊冷卻條
	if is_me() and not is_dead_out() and not is_held():
		var ready_to_shoot: bool = shoot_cd_max > 0.0 and _cd_left <= 0.0
		if not is_guest() and role != ROLE_GHOST:
			var mouse_local: Vector2 = to_local(get_global_mouse_position())
			var sight_color: Color = Color(0.55, 0.95, 1.0, 0.9) if ready_to_shoot else Color(1.0, 1.0, 1.0, 0.45)
			if is_origin_ghost():
				sight_color = Color(1.0, 0.4, 0.45, 0.95) if ready_to_shoot else Color(1.0, 0.7, 0.7, 0.45)
			var sight_r: float = 9.0 if ready_to_shoot else 7.0
			draw_arc(mouse_local, sight_r, 0.0, TAU, 20, sight_color, 1.8)
			draw_line(mouse_local + Vector2(-13.0, 0.0), mouse_local + Vector2(-5.0, 0.0), sight_color, 1.5)
			draw_line(mouse_local + Vector2(5.0, 0.0), mouse_local + Vector2(13.0, 0.0), sight_color, 1.5)
			draw_line(mouse_local + Vector2(0.0, -13.0), mouse_local + Vector2(0.0, -5.0), sight_color, 1.5)
			draw_line(mouse_local + Vector2(0.0, 5.0), mouse_local + Vector2(0.0, 13.0), sight_color, 1.5)
		if shoot_cd_max > 0.0 and _cd_left > 0.0:
			var w: float = radius * 2.4
			var y: float = radius + 8.0
			var ratio: float = clampf(1.0 - _cd_left / shoot_cd_max, 0.0, 1.0)
			var bar_color: Color = Color(1.0, 0.45, 0.45) if is_origin_ghost() else Color(0.45, 0.95, 1.0)
			draw_rect(Rect2(-w * 0.5, y, w, 5.0), Color(0.0, 0.0, 0.0, 0.6))
			draw_rect(Rect2(-w * 0.5, y, w * ratio, 5.0), bar_color)
