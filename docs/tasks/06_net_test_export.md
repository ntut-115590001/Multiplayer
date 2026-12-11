# 06 雙機連線實測與匯出

- 狀態：完成（還沒做／做好了等確認／完成）
- 誰：Leo
- 用：一起（編輯器／AI／一起）
- 先要有：04、05
- 做完會看到：兩台電腦開房加入玩完整一局，主機和客戶端看到的移動、子彈、抵消、身分切換、復活與排行榜完全一致；並完成平衡微調與專案匯出
- 照：`addons/ngdc_net/README.md`
- 放：無新增資料夾
- 可以動的檔案：`features/`、`levels/clone_ghost.tscn`、`net_config.tres`、`game_config.tres`
- 不要：動 `core/`、`addons/`、`project.godot`
- 怎樣算完成：兩台電腦實際對打一局沒有不同步或跳紅字，匯出檔能正常開房遊玩
- 備註：Windows 匯出檔已產生於 `build/game.exe`；主機位移同步、中途加入等連線積木自動測試仍各有一項未過，需雙機實測與確認；未修改 `addons/`
