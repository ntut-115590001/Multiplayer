class_name CloneHud
extends CanvasLayer
## 複製鬼 HUD（每台自己顯示）：上方戰況（初始鬼是否存活、雙方人數）、中央復活倒數、下方身分提示、事件音效與微震。

@export var rules: CloneRules
@export_range(0, 40, 1) var shake_strength: float = 10.0

@onready var _status: Label = %StatusLabel
@onready var _respawn_banner: Label = %RespawnBanner
@onready var _hint: Label = %HintLabel
@onready var _hit_sound: SoundOnSignal = %HitSound
@onready var _shoot_sound: SoundOnSignal = %ShootSound
@onready var _cancel_sound: SoundOnSignal = %CancelSound
@onready var _origin_died_sound: SoundOnSignal = %OriginDiedSound
@onready var _respawn_sound: SoundOnSignal = %RespawnSound


func _ready() -> void:
	_status.text = ""
	_respawn_banner.text = ""
	_hint.text = ""
	Net.instance().event.connect(_on_event)


func _process(_delta: float) -> void:
	if not NetRound.is_playing(self):
		_status.text = ""
		_respawn_banner.text = ""
		_hint.text = ""
		return
	if rules != null:
		var revive_text: String = "初始鬼存活中（鬼可復活）" if rules.origin_alive else "初始鬼已陣亡（鬼無法再復活！）"
		_status.text = "%s　｜　村民 %d ： %d 鬼" % [revive_text, rules.alive_villagers, rules.alive_ghosts]
		_status.modulate = Color(1.0, 0.72, 0.45) if rules.origin_alive else Color(0.45, 0.92, 1.0)

	var locals: Array[Node] = get_tree().get_nodes_in_group("local_player")
	if locals.is_empty():
		_respawn_banner.text = ""
		_hint.text = ""
		return
	var lines: PackedStringArray = []
	var respawn_lines: PackedStringArray = []
	var is_danger: bool = false
	for node: Node in locals:
		var cp: ClonePlayer = node as ClonePlayer
		if cp == null:
			continue
		if cp.respawn_shown > 0 or cp.is_held():
			var prefix: String = ("2P " if cp.is_guest() else "1P ") if locals.size() > 1 else ""
			respawn_lines.append("%s%d 秒後以【鬼】復活..." % [prefix, maxi(cp.respawn_shown, 1)])
		var line: String = _hint_for(cp)
		if cp.is_ghost():
			is_danger = true
		if locals.size() > 1:
			line = ("2P：" if cp.is_guest() else "1P：") + line
		lines.append(line)
	lines.sort()
	respawn_lines.sort()
	_respawn_banner.text = "\n".join(respawn_lines)
	_hint.text = "\n".join(lines)
	_hint.modulate = Color(1.0, 0.55, 0.45) if is_danger else Color.WHITE


func _hint_for(cp: ClonePlayer) -> String:
	if cp.respawn_shown > 0 or cp.is_held():
		return "被打中了！%d 秒後以【普通鬼】在安全空地復活..." % maxi(cp.respawn_shown, 1)
	var shoot_key: String = "右 Ctrl / Enter" if cp.is_guest() else "滑鼠左鍵"
	match cp.role:
		ClonePlayer.ROLE_ORIGIN_GHOST:
			return "你是【初始鬼】！靠近碰觸村民感染對方，%s可高冷卻遠程射擊（別被打死！）" % shoot_key
		ClonePlayer.ROLE_GHOST:
			return "你是【鬼】！靠近碰觸村民，讓所有人變成鬼"
		ClonePlayer.ROLE_VILLAGER:
			return "你是【村民】！閃躲追擊並按%s射擊打倒初始鬼" % shoot_key
		ClonePlayer.ROLE_DEAD:
			return "你已永久陣亡（可自由穿牆觀戰）"
		_:
			return "準備開始..."


func _on_event(event_name: String, data: Dictionary, _from_id: int) -> void:
	match event_name:
		"clone_hit":
			var killer_id: int = int(data.get("killer", 0))
			var target_id: int = int(data.get("target", 0))
			var origin_died: bool = bool(data.get("origin_died", false))
			var new_role: String = String(data.get("new_role", ""))
			var killer_name: String = Net.player_name(killer_id) if killer_id != 0 else "場上"
			var target_name: String = Net.player_name(target_id)
			if origin_died:
				Net.toast("%s 擊殺了初始鬼 %s！全體鬼再也無法復活！" % [killer_name, target_name])
				_origin_died_sound.play()
				ScreenShake.shake(shake_strength * 1.6, 0.45)
			else:
				if new_role == ClonePlayer.ROLE_GHOST and String(data.get("kind", "")) == "melee":
					Net.toast("%s 抓到了 %s，即將變身成鬼！" % [killer_name, target_name])
				elif new_role == ClonePlayer.ROLE_DEAD:
					Net.toast("%s 消滅了 %s！" % [killer_name, target_name])
				else:
					Net.toast("%s 擊中了 %s！" % [killer_name, target_name])
				_hit_sound.play()
				if Net.is_local(target_id) or Net.is_local(killer_id):
					ScreenShake.shake(shake_strength if Net.is_local(target_id) else shake_strength * 0.45, 0.28)
		"clone_respawn":
			var who_id: int = int(data.get("who", 0))
			if Net.is_local(who_id):
				_respawn_sound.play()
				Net.toast("你已復活加入戰局！")
		"clone_shoot":
			_shoot_sound.play()
		"clone_cancel":
			_cancel_sound.play()
			ScreenShake.shake(shake_strength * 0.25, 0.12)
