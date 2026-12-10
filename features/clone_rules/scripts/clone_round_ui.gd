class_name CloneRoundUI
extends NetRoundUI
## 複製鬼一局介面：
##   1. 將 5 分鐘倒數顯示成「MM:SS」，最後 30 秒變色提醒。
##   2. 結束時並列顯示「村民殺鬼排行」與「鬼方擊殺排行」。

@onready var _boards_row: HBoxContainer = %排行雙欄
@onready var _villager_board: Label = %村民殺鬼榜
@onready var _ghost_board: Label = %鬼方擊殺榜

var _pending_summary: Dictionary = {}


func _ready() -> void:
	super._ready()
	Net.instance().event.connect(_on_net_event)
	if _boards_row != null:
		_boards_row.hide()


func _process(delta: float) -> void:
	super._process(delta)
	if net_round == null:
		return
	if net_round.phase == NetRound.Phase.PLAYING and net_round.duration > 0.0:
		var secs: int = maxi(ceili(net_round.time_left), 0)
		@warning_ignore("integer_division")
		var mins: int = secs / 60
		var rem: int = secs % 60
		%剩幾秒.text = "%02d:%02d" % [mins, rem]
		%剩幾秒.modulate = Color(1.0, 0.35, 0.3) if secs <= 30 else Color.WHITE
	else:
		%剩幾秒.modulate = Color.WHITE


func _on_net_event(event_name: String, data: Dictionary, _from_id: int) -> void:
	if event_name == "clone_summary":
		_pending_summary = data


func show_result(message: String) -> void:
	super.show_result(message)
	if _boards_row == null:
		return
	var villager_lines: PackedStringArray = _format_entries(_pending_summary.get("villager_top", []), "隻鬼")
	var ghost_lines: PackedStringArray = _format_entries(_pending_summary.get("ghost_top", []), "名村民")
	_villager_board.text = "【最會殺鬼的村民】\n" + "\n".join(villager_lines)
	_ghost_board.text = "【最會抓人的鬼】\n" + "\n".join(ghost_lines)
	_boards_row.show()


static func _format_entries(raw: Variant, unit: String) -> PackedStringArray:
	if not (raw is Array) or (raw as Array).is_empty():
		return PackedStringArray(["（本局無人取得擊殺）"])
	var lines: PackedStringArray = []
	var list: Array = raw as Array
	for i: int in list.size():
		var item: Dictionary = list[i]
		lines.append("%d. %s：%d %s" % [i + 1, String(item.get("name", "玩家")), int(item.get("count", 0)), unit])
	return lines
