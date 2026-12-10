# 04 場地擴充與手感特效

- 狀態：還沒做（還沒做／做好了等確認／完成）
- 誰：Leo
- 用：AI（編輯器／AI／一起）
- 先要有：03
- 做完會看到：場地大小與出生點足以容納 5～16 人不擁擠、角色底下有射擊冷卻條、被擊殺或復活時有明確倒數與提示、開槍／子彈抵消／感染／初始鬼陣亡時有音效與畫面微震
- 照：`core/game_feel/`、`examples/tag/features/tag_rules/scripts/tag_hud.gd`
- 放：`features/arena/`、`features/clone_rules/`、`features/clone_player/`
- 可以動的檔案：`features/arena/`、`features/clone_rules/`、`features/clone_player/`、`features/bullet/`、`levels/clone_ghost.tscn`
- 不要：動 `core/`、`addons/`、`examples/`、`project.godot`
- 怎樣算完成：F6 實玩時射擊、抵消、感染與初始鬼死亡均有清楚的視覺與音效回饋，16 人出生點不重疊
- 備註：
