# 03 遠程子彈與抵消系統

- 狀態：還沒做（還沒做／做好了等確認／完成）
- 誰：Leo
- 用：AI（編輯器／AI／一起）
- 先要有：02
- 做完會看到：村民按滑鼠左鍵射出中低冷卻子彈、初始鬼射出高冷卻子彈、普通鬼不能射擊；子彈速度可閃躲、撞牆消失、雙方子彈相撞互相抵消、無友傷；村民子彈打死普通鬼會令其冷卻復活，打死初始鬼後全體鬼失去復活資格，全鬼死光則村民獲勝
- 照：`addons/ngdc_net/spawn/net_spawner.tscn`、`docs/architecture.md`
- 放：`features/bullet/`
- 可以動的檔案：`features/bullet/`、`features/clone_rules/`、`features/clone_player/`、`levels/clone_ghost.tscn`
- 不要：動 `core/`、`addons/`、`examples/`、`project.godot`
- 怎樣算完成：用 F6 測試兩種身分射擊冷卻、子彈撞牆消失、子彈相撞抵消、擊殺初始鬼後所有鬼不再復活且全滅判村民贏
- 備註：
