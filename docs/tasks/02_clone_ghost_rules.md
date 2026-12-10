# 02 複製鬼核心規則與身分切換

- 狀態：還沒做（還沒做／做好了等確認／完成）
- 誰：Leo
- 用：AI（編輯器／AI／一起）
- 先要有：01
- 做完會看到：開局隨機抽 1 人變成「初始鬼」、其餘是「村民」，頭上出現中文身分標籤與不同顏色；鬼碰到村民立刻讓對方死亡，冷卻後在遠離敵人的空地重生成「普通鬼」；全村民變鬼就結束遊戲（或之後加上初始鬼死後禁復活）
- 照：`examples/tag/features/tag_rules/`、`docs/architecture.md`
- 放：`features/clone_rules/`（與補強 `features/clone_player/`、`features/arena/` 安全選點）
- 可以動的檔案：`features/clone_rules/`、`features/clone_player/`、`features/arena/`、`levels/clone_ghost.tscn`
- 不要：動 `core/`、`addons/`、`examples/`、`project.godot`
- 怎樣算完成：F6 按 Enter 加入 2P 或開假人測試，初始鬼碰村民會把對方轉成鬼並於遠離敵人的空地復活，頭上標籤與畫面提示正確切換
- 備註：
