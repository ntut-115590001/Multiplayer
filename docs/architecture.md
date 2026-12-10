# 系統架構規劃（複製鬼）

> 一人開發（Leo），照這份介面把功能拆成獨立場景，每張卡都能單獨跑過再組裝。

## 最小可以玩的（第 1 張目標）

打開 `levels/clone_ghost.tscn` 按 `F6` 就能在兼具柱子遮蔽與轉角迷宮的俯視角場地上用 WASD 移動、看到滑鼠瞄準方向指標與場上測試假人，且從大廳開房可進入同一張地圖。

## 場景和腳本

| 路徑 | 做什麼 | 誰負責 |
| --- | --- | --- |
| `features/arena/arena.tscn`、`scripts/clone_arena.gd` | `CloneArena`：外牆、柱子與轉角迷宮障礙物（Layer 1 擋路）、`inner_rect()`、`is_point_clear()`、`find_safe_spawn()` | Leo |
| `features/clone_player/clone_player.tscn`、`scripts/clone_player.gd` | `ClonePlayer`（繼承 `top_down_player.tscn`）：WASD 移動、本地滑鼠瞄準 `aim_dir`、`shoot_count`、身分外觀與頭上標籤、冷卻條與復活狀態顯示 | Leo |
| `features/bullet/bullet.tscn`、`scripts/clone_bullet.gd` | `CloneBullet`：主機驅動飛行、`NetSync` 同步位置、`team` 區分敵我、撞牆消失、子彈互抵、命中玩家 | Leo |
| `features/clone_rules/scripts/clone_rules.gd` | `CloneRules`（主機裁判）：抽初始鬼、開槍冷卻與生成子彈、近戰感染、復活控管、初始鬼死後禁復活、勝負與雙殺敵排行計算 | Leo |
| `features/clone_rules/scripts/clone_hud.gd` | `CloneHud`：顯示目前身分、初始鬼存活警告、復活倒數、提示訊息與音效／震動 | Leo |
| `levels/clone_ghost.tscn` | 主關卡：組裝 `CloneArena`、`PlayerSpawner`、`NetRound`、`NetSpawner`、`CloneRules`、`FollowCamera`、`CloneHud` | Leo |

## 怎麼接（固定約定）

- **玩家角色常數與 `role` 字串**：
  - `CloneRules.ROLE_VILLAGER = "villager"`（村民）
  - `CloneRules.ROLE_ORIGIN_GHOST = "origin_ghost"`（初始鬼）
  - `CloneRules.ROLE_GHOST = "ghost"`（普通鬼）
  - `CloneRules.ROLE_DEAD = "dead"`（永久陣亡旁觀）
- **`ClonePlayer` 對外介面**：
  - 同步屬性（`by_controller = true`）：`aim_dir: Vector2`（單位向量，每幀傳）、`shoot_count: int`（變了才傳）
  - 同步屬性（主機）：`shoot_cd_left: float`、`shoot_cd_max: float`、`respawn_left: float`
  - 群組：`players`、`local_player`（繼承自 `NetPlayer`）
  - 方法：`is_ghost() -> bool`（`role == ROLE_ORIGIN_GHOST or role == ROLE_GHOST`）、`is_villager() -> bool`、`is_dead_out() -> bool`、`is_alive_fighter() -> bool`（非 `"dead"` 且 `not is_held()`）
- **`CloneArena` 對外介面**：
  - 群組：`arena`
  - 方法：`inner_rect() -> Rect2`、`is_point_clear(pos: Vector2, pad: float) -> bool`、`find_safe_spawn(avoid_positions: Array[Vector2], pad: float) -> Vector2`
- **`CloneBullet` 對外介面**：
  - 群組：`bullets`
  - 屬性（主機設定、`NetSync` 同步）：`team: String`（`"villager"` 或 `"ghost"`）、`shooter_id: int`、`direction: Vector2`
  - 事件：撞牆或互抵或命中後呼叫 `CloneRules.on_bullet_hit(...)` 並 `queue_free()`
- **事件（`Net.send`）**：
  - `"clone_shoot"`：`{"who": int, "team": String, "at": Vector2}`
  - `"clone_cancel"`：`{"at": Vector2}`（雙方子彈抵消）
  - `"clone_hit"`：`{"killer": int, "target": int, "kind": String, "new_role": String, "origin_died": bool}`（`kind` 為 `"melee"` 或 `"bullet"`）
  - `"clone_respawn"`：`{"who": int, "role": String}`

## 自己寫什麼、用現成的什麼

- **用現成**：`Net` 大廳開房與房內名單、`PlayerSpawner` 出生與單機假人／2P、`NetPlayer` 俯視角移動與 `hold()` / `release()` / `teleport()`、`NetRound` 倒數／計時／結束介面、`NetSpawner` 生成同步、`FollowCamera` 鏡頭跟隨、`SoundOnSignal`／`ScreenShake` 手感。
- **自己寫**：滑鼠瞄準與開槍輸入同步、主機子彈物理與抵消判定、「複製鬼」感染＋初始鬼斷復活規則、雙陣營殺敵排行文字整理、兼顧遮蔽與迷宮轉角的場地幾何。

## 跟 `docs/ai_guide.md` 不一樣的規則

- 本專案為 Leo 單人開發新玩法，允許由 AI 一併建立與更新 `levels/clone_ghost.tscn`、`game_config.tres`、`net_config.tres`（仍不修改 `core/`、`addons/`、`examples/`、`project.godot`）。
