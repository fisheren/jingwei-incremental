# 《精卫填海》Godot 4.6 增量游戏

2D 横版侧视、国风手绘插画风格的《精卫填海》增量游戏（MVP v1.0），采用**数据驱动 `Resource` + `EventBus` 解耦架构**，便于随时扩展新鸟种、新填料、新升级与新玩法模块。

## 快速运行
1. 打开 **Godot 4.6**，导入本目录的 `project.godot`。
2. 按 `F5` 运行主场景 `scenes/main.tscn`。
3. 命令行运行自动化自测：
   ```bash
   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/test_runner.tscn
   ```

## 如何替换你用生图模型画的图
所有游戏对象都绑定在 `assets/sprites/` 下的独立 PNG 文件（当前已内置国风配色占位图）。  
你只需用生图模型画出透明底 PNG，**直接覆盖同名文件**，重新运行游戏即可生效，无需修改任何代码：
- 环境与海段四态：`assets/sprites/environment/`（天空、西山、海面波纹、深海/浅滩/礁石/绿洲）
- 鸟群角色（统一朝右飞）：`assets/sprites/birds/`（精卫、灵雀、玄雕、青鸾）
- 填料：`assets/sprites/materials/`（枯枝、鹅卵石、巨岩、五色灵石）
- 特效与图标：`assets/sprites/effects/`、`assets/sprites/ui/`

## 如何零代码扩展新内容
- **新增一只神鸟**：放入一张朝右飞的透明 PNG 到 `assets/sprites/birds/`，在 `data/birds/` 复制一份 `.tres` 并修改 `id`、`display_name`、`sprite_texture` 与数值即可，商店会自动识别并支持召唤。
- **新增一种填料 / 升级 / 海域**：同理，在 `data/materials/`、`data/upgrades/` 或 `data/stages/` 新增 `.tres` 文件即可自动生效。
