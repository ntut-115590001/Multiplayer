# 01 骨架與最小可玩場地

- 狀態：完成（還沒做／做好了等確認／完成）
- 誰：Leo
- 用：AI（編輯器／AI／一起）
- 先要有：無
- 做完會看到：打開 `levels/clone_ghost.tscn` 按 F6，會看到兼具柱子遮蔽與轉角迷宮的俯視角場地、可 WASD 移動的玩家、跟著滑鼠旋轉的瞄準準星，以及幾個測試假人；從標題畫面開房也能選到這張地圖
- 照：`examples/tag/features/arena/`、`examples/tag/features/tag_player/`、`examples/tag/levels/tag.tscn`
- 放：`features/arena/`、`features/clone_player/`、`levels/clone_ghost.tscn`
- 可以動的檔案：`features/arena/`、`features/clone_player/`、`levels/clone_ghost.tscn`、`game_config.tres`、`net_config.tres`
- 不要：動 `core/`、`addons/`、`examples/`、`project.godot`
- 怎樣算完成：打開 `levels/clone_ghost.tscn` 按 F6（或跑 headless 檢查）無紅字，WASD 移動不會穿牆，準星跟著滑鼠指的方向轉
- 備註：這是第 1 張骨架，為後面子彈與複製鬼規則留好介面
