# 小游戏集 (Godot Puzzle Game)

使用 **Godot 4.7** 开发的小游戏合集，目前包含 **连连看** 和 **记忆翻牌** 两种经典游戏。

## 🎮 游戏列表

| 游戏 | 说明 |
|---|---|
| **连连看 (Link Game)** | 经典连连看玩法，连接两个相同图案的方块 |
| **记忆翻牌 (Memory Game)** | 经典记忆配对翻牌游戏 |

## 🕹️ 操作方式

- **鼠标点击**：选择方块/卡片
- **Esc**：退出当前游戏 / 关闭设置面板
- **设置按钮**：调整游戏难度、音效等

## 🛠️ 技术特性

- Godot 4.7 引擎
- 动态场景加载与转场特效
- 可配置游戏参数（难度、音效、分辨率等）
- 设置面板与致谢面板（淡入淡出动画）
- 自适应窗口模式（支持无边框全屏）
- GDScript 脚本，模块化架构

## 🧩 项目结构

```
├── scenes/               # 游戏场景
│   ├── main_menu/        # 主菜单
│   ├── link_game/        # 连连看
│   ├── memory_game/      # 记忆翻牌
│   ├── base_game/        # 游戏基类
│   ├── clickable/        # 可交互元素基类
│   ├── components/       # 通用组件
│   ├── game_config/      # 游戏配置
│   ├── credits/          # 致谢面板
│   ├── settings_panel/   # 设置面板
│   └── transition_overlay/ # 场景转场
├── scripts/              # 公共脚本
├── assets/               # 资源文件
├── themes/               # UI 主题
├── autoload/             # 自动加载脚本
├── addons/               # 插件
├── project.godot         # 项目配置
└── export_presets.cfg    # 导出配置
```

## 🙏 致谢

### 🎨 美术 (Art)

| 名称 | 链接 |
|---|---|
| dani maccari | https://dani-maccari.itch.io/ |
| RhosGFX | https://rhosgfx.itch.io/ |
| 2bitcrook | https://2bitcrook.itch.io/ |

### 🔊 声音 (Audio)

| 名称 | 链接 |
|---|---|
| 乌鸦Producer | https://space.bilibili.com/10042989 |
| JDSherbert | https://jdsherbert.itch.io/ |

### 👤 制作人

- **耀光**

## 📄 许可

本项目基于 [MIT License](LICENSE) 开源。部分资源遵循 CC0 协议，详情请参考各资源目录内的许可文件。
