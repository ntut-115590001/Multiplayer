class_name CloneRules
extends Node
## 複製鬼規則（只在主機判斷）：
##   開局隨機抽 1 名「初始鬼」，其餘皆為「村民」。
##   鬼方近戰碰觸村民即擊倒，村民冷卻後於遠離敵人的安全空地重生成「普通鬼」。
##   初始鬼存活時，鬼方被打中可冷卻復活；一旦初始鬼陣亡，全體鬼失去復活資格。
##   一方全滅（或 5 分鐘時間到仍有存活村民）即結束並結算雙陣營殺敵排行。

@export_group("移動速度")
## 村民跑速（像素／秒）
@export_range(50, 800, 10, "suffix:px/s") var villager_speed: float = 250.0
## 初始鬼跑速（像素／秒）
@export_range(50, 800, 10, "suffix:px/s") var origin_ghost_speed: float = 275.0
## 普通鬼跑速（像素／秒）
@export_range(50, 800, 10, "suffix:px/s") var ghost_speed: float = 270.0
## 永久陣亡旁觀者移動速度（像素／秒）
@export_range(50, 800, 10, "suffix:px/s") var dead_speed: float = 310.0

@export_group("射擊冷卻與復活")
## 村民遠程射擊冷卻（秒，中低冷卻）
@export_range(0.1, 10.0, 0.05, "suffix:秒") var villager_shoot_cd: float = 0.85
## 初始鬼遠程射擊冷卻（秒，高冷卻）
@export_range(0.5, 20.0, 0.1, "suffix:秒") var origin_ghost_shoot_cd: float = 3.5
## 村民被打中後重生成普通鬼的冷卻（秒）
@export_range(0.2, 15.0, 0.2, "suffix:秒") var villager_to_ghost_respawn: float = 2.0
## 初始鬼存活時，鬼被打中後復活的冷卻（秒）
@export_range(0.2, 15.0, 0.2, "suffix:秒") var ghost_respawn_cd: float = 3.0
## 剛復活／剛變成鬼後的近戰緩衝（秒）
@export_range(0.0, 3.0, 0.1, "suffix:秒") var melee_grace_after_spawn: float = 0.6

@export_group("接到哪裡")
## 玩家出生器
@export var spawner: PlayerSpawner
## 一局的規則（時間與結束）
@export var net_round: NetRound
## 場地（挑選安全復活點用）
@export var arena: CloneArena

## 初始鬼是否仍存活（主機設定，每台同步）
var origin_alive: bool = true
## 場上目前存活村民人數（主機設定，每台同步）
var alive_villagers: int = 0
## 場上目前存活鬼人數（主機設定，每台同步）
var alive_ghosts: int = 0

var _respawn_queue: Dictionary = {}
var _melee_grace: Dictionary = {}
var _villager_kills: Dictionary = {}
var _ghost_kills: Dictionary = {}
var _round_finished: bool = false


func _init() -> void:
	var sync: NetSync = NetSync.new()
	sync.name = "RulesSync"
	sync.every_frame = []
	sync.on_change = ["origin_alive", "alive_villagers", "alive_ghosts"]
	add_child(sync)


func _ready() -> void:
	if not Net.is_host():
		return
	if net_round != null:
		net_round.round_started.connect(_on_round_started)
		net_round.time_up.connect(_on_time_up)
		if net_round.phase == NetRound.Phase.PLAYING:
			_on_round_started()


func _players() -> Array[ClonePlayer]:
	var list: Array[ClonePlayer] = []
	if spawner == null:
		return list
	for child: Node in spawner.get_children():
		var cp: ClonePlayer = child as ClonePlayer
		if cp != null:
			list.append(cp)
	return list


func _on_round_started() -> void:
	_respawn_queue.clear()
	_melee_grace.clear()
	_villager_kills.clear()
	_ghost_kills.clear()
	_round_finished = false
	origin_alive = true

	var players: Array[ClonePlayer] = _players()
	if players.is_empty():
		return
	for p: ClonePlayer in players:
		_villager_kills[p.peer_id] = 0
		_ghost_kills[p.peer_id] = 0
		p.respawn_shown = 0
		if p.is_held():
			p.release(p.global_position)
	players.shuffle()
	_set_role(players[0], ClonePlayer.ROLE_ORIGIN_GHOST)
	_melee_grace[players[0].peer_id] = melee_grace_after_spawn
	for i: int in range(1, players.size()):
		_set_role(players[i], ClonePlayer.ROLE_VILLAGER)
	_refresh_counts()


func _physics_process(delta: float) -> void:
	if not Net.is_host() or _round_finished:
		return
	if net_round == null or net_round.phase != NetRound.Phase.PLAYING:
		return

	_tick_grace(delta)
	_tick_respawns(delta)
	_check_melee_hits()


func _tick_grace(delta: float) -> void:
	for id: int in _melee_grace.keys():
		var left: float = float(_melee_grace[id]) - delta
		if left <= 0.0:
			_melee_grace.erase(id)
		else:
			_melee_grace[id] = left


func _tick_respawns(delta: float) -> void:
	var ready_ids: Array[int] = []
	for id: int in _respawn_queue.keys():
		var entry: Dictionary = _respawn_queue[id]
		var left: float = float(entry["timer"]) - delta
		entry["timer"] = left
		var player: ClonePlayer = _get_clone_player(id)
		if player == null:
			ready_ids.append(id)
			continue
		player.respawn_shown = maxi(ceili(left), 1) if left > 0.0 else 0
		if left <= 0.0:
			ready_ids.append(id)

	for id: int in ready_ids:
		var entry: Dictionary = _respawn_queue[id]
		_respawn_queue.erase(id)
		var player: ClonePlayer = _get_clone_player(id)
		if player == null:
			continue
		var next_role: String = String(entry["next_role"])
		var is_ghost_respawn: bool = bool(entry["is_ghost_respawn"])
		player.respawn_shown = 0
		if is_ghost_respawn and not origin_alive:
			_set_role(player, ClonePlayer.ROLE_DEAD)
			player.release(player.global_position)
			continue
		var safe_pos: Vector2 = _pick_safe_spawn_for(next_role)
		_set_role(player, next_role)
		player.release(safe_pos)
		_melee_grace[player.peer_id] = melee_grace_after_spawn
		Net.send("clone_respawn", {"who": player.peer_id, "role": next_role})

	if not ready_ids.is_empty():
		_refresh_counts()
		_check_win_conditions()


func _check_melee_hits() -> void:
	var players: Array[ClonePlayer] = _players()
	for ghost: ClonePlayer in players:
		if not ghost.is_alive_fighter() or not ghost.is_ghost():
			continue
		if float(_melee_grace.get(ghost.peer_id, 0.0)) > 0.0:
			continue
		for villager: ClonePlayer in players:
			if not villager.is_alive_fighter() or not villager.is_villager():
				continue
			if ghost.global_position.distance_to(villager.global_position) <= ghost.radius + villager.radius + 6.0:
				kill_villager(ghost.peer_id, villager, "melee")
				break


## 村民被鬼（近戰或初始鬼遠程）打中：記錄鬼殺敵數，冷卻後於安全角落重生成普通鬼
func kill_villager(killer_id: int, victim: ClonePlayer, kind: String) -> void:
	if not Net.is_host() or _round_finished:
		return
	if not victim.is_alive_fighter() or not victim.is_villager():
		return
	if killer_id != 0:
		_ghost_kills[killer_id] = int(_ghost_kills.get(killer_id, 0)) + 1
	victim.hold()
	victim.respawn_shown = ceili(villager_to_ghost_respawn)
	_respawn_queue[victim.peer_id] = {
		"timer": villager_to_ghost_respawn,
		"next_role": ClonePlayer.ROLE_GHOST,
		"is_ghost_respawn": false,
	}
	Net.send("clone_hit", {
		"killer": killer_id,
		"target": victim.peer_id,
		"kind": kind,
		"new_role": ClonePlayer.ROLE_GHOST,
		"origin_died": false,
	})
	_refresh_counts()
	_check_win_conditions()


## 鬼（初始鬼或普通鬼）被村民遠程子彈打中
func kill_ghost(killer_id: int, victim: ClonePlayer, kind: String) -> void:
	if not Net.is_host() or _round_finished:
		return
	if not victim.is_alive_fighter() or not victim.is_ghost():
		return
	if killer_id != 0:
		_villager_kills[killer_id] = int(_villager_kills.get(killer_id, 0)) + 1

	if victim.is_origin_ghost():
		origin_alive = false
		_set_role(victim, ClonePlayer.ROLE_DEAD)
		# 初始鬼一死，所有正在等待復活的鬼也失去復活資格
		var cancel_ids: Array[int] = []
		for id: int in _respawn_queue.keys():
			if bool(_respawn_queue[id]["is_ghost_respawn"]):
				cancel_ids.append(id)
		for id: int in cancel_ids:
			_respawn_queue.erase(id)
			var pending: ClonePlayer = _get_clone_player(id)
			if pending != null:
				pending.respawn_shown = 0
				_set_role(pending, ClonePlayer.ROLE_DEAD)
				pending.release(pending.global_position)
		Net.send("clone_hit", {
			"killer": killer_id,
			"target": victim.peer_id,
			"kind": kind,
			"new_role": ClonePlayer.ROLE_DEAD,
			"origin_died": true,
		})
	elif origin_alive:
		victim.hold()
		victim.respawn_shown = ceili(ghost_respawn_cd)
		_respawn_queue[victim.peer_id] = {
			"timer": ghost_respawn_cd,
			"next_role": ClonePlayer.ROLE_GHOST,
			"is_ghost_respawn": true,
		}
		Net.send("clone_hit", {
			"killer": killer_id,
			"target": victim.peer_id,
			"kind": kind,
			"new_role": ClonePlayer.ROLE_GHOST,
			"origin_died": false,
		})
	else:
		_set_role(victim, ClonePlayer.ROLE_DEAD)
		Net.send("clone_hit", {
			"killer": killer_id,
			"target": victim.peer_id,
			"kind": kind,
			"new_role": ClonePlayer.ROLE_DEAD,
			"origin_died": false,
		})

	_refresh_counts()
	_check_win_conditions()


func _get_clone_player(peer_id: int) -> ClonePlayer:
	if spawner == null:
		return null
	return spawner.get_player(peer_id) as ClonePlayer


func _set_role(player: ClonePlayer, new_role: String) -> void:
	player.role = new_role
	match new_role:
		ClonePlayer.ROLE_ORIGIN_GHOST:
			player.move_speed = origin_ghost_speed
			player.shoot_cd_max = origin_ghost_shoot_cd
		ClonePlayer.ROLE_GHOST:
			player.move_speed = ghost_speed
			player.shoot_cd_max = 0.0
		ClonePlayer.ROLE_VILLAGER:
			player.move_speed = villager_speed
			player.shoot_cd_max = villager_shoot_cd
		ClonePlayer.ROLE_DEAD:
			player.move_speed = dead_speed
			player.shoot_cd_max = 0.0


func _pick_safe_spawn_for(next_role: String) -> Vector2:
	var avoid: Array[Vector2] = []
	var avoid_ghosts: bool = next_role == ClonePlayer.ROLE_VILLAGER
	for p: ClonePlayer in _players():
		if not p.is_alive_fighter():
			continue
		if avoid_ghosts and p.is_ghost():
			avoid.append(p.global_position)
		elif not avoid_ghosts and p.is_villager():
			avoid.append(p.global_position)
	if arena != null:
		return arena.find_safe_spawn(avoid, 36.0)
	return Vector2(960.0, 640.0)


func _refresh_counts() -> void:
	var v: int = 0
	var g: int = 0
	for p: ClonePlayer in _players():
		if not p.is_alive_fighter():
			continue
		if p.is_villager():
			v += 1
		elif p.is_ghost():
			g += 1
	alive_villagers = v
	alive_ghosts = g


func _check_win_conditions() -> void:
	if _round_finished or net_round == null:
		return
	var players: Array[ClonePlayer] = _players()
	if players.size() <= 1:
		return

	var villagers_left: int = 0
	var ghosts_alive_or_pending: int = 0
	for p: ClonePlayer in players:
		if p.is_alive_fighter() and p.is_villager():
			villagers_left += 1
		elif p.is_alive_fighter() and p.is_ghost():
			ghosts_alive_or_pending += 1
		elif _respawn_queue.has(p.peer_id):
			var next_r: String = String(_respawn_queue[p.peer_id]["next_role"])
			if next_r == ClonePlayer.ROLE_GHOST or next_r == ClonePlayer.ROLE_ORIGIN_GHOST:
				ghosts_alive_or_pending += 1

	if villagers_left == 0:
		_finish_round("全部村民都倒下了！鬼方獲勝")
		return
	if not origin_alive and ghosts_alive_or_pending == 0:
		_finish_round("初始鬼與所有鬼皆已消滅！村民獲勝")


func _on_time_up() -> void:
	if _round_finished:
		return
	_finish_round("時間到！村民成功守住，村民獲勝")


func _finish_round(headline: String) -> void:
	_round_finished = true
	net_round.end_round(headline + "\n\n" + _format_leaderboard())


func _format_leaderboard() -> String:
	var lines: PackedStringArray = []
	lines.append("【村民殺鬼榜】")
	lines.append_array(_top_kill_lines(_villager_kills, "次殺鬼"))
	lines.append("【鬼方感染榜】")
	lines.append_array(_top_kill_lines(_ghost_kills, "次抓人"))
	return "\n".join(lines)


func _top_kill_lines(table: Dictionary, unit: String) -> PackedStringArray:
	var entries: Array[Dictionary] = []
	for id: int in table.keys():
		var count: int = int(table[id])
		if count > 0:
			entries.append({"id": id, "count": count})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["count"]) > int(b["count"]))
	if entries.is_empty():
		return PackedStringArray(["　（無人取得擊殺）"])
	var out: PackedStringArray = []
	for i: int in mini(entries.size(), 3):
		var id: int = int(entries[i]["id"])
		out.append("　%d. %s：%d %s" % [i + 1, Net.player_name(id), int(entries[i]["count"]), unit])
	return out
