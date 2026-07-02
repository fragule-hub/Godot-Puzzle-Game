# 项目长期记忆

## 项目约定

### Godot 文件组织（项目级，强约束）

**三条核心原则**：

1. **专属子组件**（只被某个场景直接加载）→ 放该场景文件夹下
   - `scenes/<模块>/<子场景>/`
   - 例：`path_line/` 只被 `link_game` 使用 → `scenes/link_game/path_line/`

2. **跨场景复用组件**（被场景加载 + 多个模块共用）→ `scenes/components/<组件名>/`
   - 例：`game_hud`、`selection_border`、`difficulty_display`

3. **继承体系**（有 base + 子类的类型族）→ `scenes/` 平级，集中在一个文件夹
   - 例：`clickable/` 含 `base_clickable_item`、`link_block`、`memory_card`

通用规则：
- 场景与其专属 `.gd` 脚本同文件夹。配套的 `.gd.uid` 文件跟随 `.gd` 移动。
- Autoload 脚本放 `autoload/`（项目根目录，与 `scenes/` 平级）。
- 详见 skill: `godot-code-style` 规则 11。

## 当前项目结构

```
res://
├── autoload/                                     # Autoload 单例脚本
│   └── game_settings.gd
├── scenes/
│   ├── base_game/
│   │   └── base_game.tscn, base_game.gd
│   ├── clickable/
│   │   ├── base_clickable_item.tscn/.gd
│   │   ├── link_block.tscn/.gd
│   │   └── memory_card.tscn/.gd
│   ├── components/
│   │   ├── game_hud/
│   │   ├── selection_border/
│   │   └── difficulty_display/
│   ├── link_game/
│   │   ├── link_game.tscn, link_game.gd
│   │   └── path_line/    (path_line.tscn/.gd)
│   ├── memory_game/
│   │   ├── memory_game.tscn, memory_game.gd
│   ├── game_config/   (game_config.tscn/.gd, class_name GameConfig)  # 游戏开始前配置（选难度+开始）
│   ├── main_menu/
└── ...
├── scripts/
│   ├── link/        (link_path_finder.gd)
│   └── utils/       (asset_loader.gd)
└── themes/
```

## 同步的 Skill 文件

`godot-code-style` skill 同时维护两份，内容需保持一致：
- `~/.workbuddy/skills/godot-code-style/SKILL.md`（workbuddy 用户级 skill）
- `C:/Users/han62/AppData/Local/Claude-3p/local-agent-mode-sessions/skills-plugin/.../godot-code-style/SKILL.md`（Claude 端 skill 镜像）
