extends Node2D
## 獨立測試子彈飛行與對消：對射兩顆不同陣營子彈確認於中點抵消，並射一顆撞牆確認消失。

@onready var _spawner: NetSpawner = $BulletSpawner
var _bullet_scene: PackedScene = preload("res://features/bullet/bullet.tscn")


func _ready() -> void:
	_spawn_pair.call_deferred()


func _spawn_pair() -> void:
	var b1: CloneBullet = _spawner.spawn(_bullet_scene, Vector2(700, 320)) as CloneBullet
	if b1 != null:
		b1.team = CloneBullet.TEAM_VILLAGER
		b1.direction = Vector2.RIGHT
		b1.speed = 350.0
	var b2: CloneBullet = _spawner.spawn(_bullet_scene, Vector2(1100, 320)) as CloneBullet
	if b2 != null:
		b2.team = CloneBullet.TEAM_GHOST
		b2.direction = Vector2.LEFT
		b2.speed = 350.0
	var b3: CloneBullet = _spawner.spawn(_bullet_scene, Vector2(200, 200)) as CloneBullet
	if b3 != null:
		b3.team = CloneBullet.TEAM_VILLAGER
		b3.direction = Vector2.LEFT
		b3.speed = 350.0
