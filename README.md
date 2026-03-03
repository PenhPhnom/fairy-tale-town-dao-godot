# 童话镇DAO
基于 Godot 4 + GDScript 开发的简画动漫风格 3D 体素沙盒游戏，核心玩法参考《我的世界》，主打轻量化、卡通化的开放世界建造与探索体验。

## 项目介绍
- **核心玩法**：3D 体素世界探索、方块建造/破坏、区块自动生成、基于方块暴露面的材质动态切换（如表层土壤 + 随机圆角边缘）；
- **美术风格**：简画动漫风（低多边形 + 卡通着色器 + 柔和圆角方块）；
- **技术栈**：Godot 4（Forward+ 渲染器）、GDScript 纯脚本开发、MultiMesh 批量渲染（体素性能优化）；
- **目标平台**：Windows/macOS/Linux（后续可扩展至安卓 / iOS）。

---

## 软件架构
### 项目结构
Fairy-Town-DAO/
├── .git/                 # Git version control directory
├── .godot/               # Godot engine cache directory
├── .gitattributes        # Git attributes configuration
├── .gitignore            # Git ignore file configuration
├── scripts/              # Core logic scripts
│   ├── block/
│   │   └── BlockType.gd  # Block type definitions, material mapping, neighbor detection
│   └── world/
│       ├── Chunk.gd      # Chunk generation, mesh merging, lazy loading management
│       └── NoiseGenerator.gd # Terrain noise generation (for natural terrain)
├── GameMain.gd           # Main game entry (initializes global state)
├── GameManager.gd        # Global manager (chunk loading/unloading, world state sync)
├── PlayerController.gd   # Player control (movement, camera, block interaction)
├── cube_cylinder.tscn    # Test scene (optional, for debugging)
├── icon.svg              # Project icon
├── main.tscn             # Main scene (world root, camera, lighting)
├── project.godot         # Godot project configuration
├── LICENSE               # Open-source license
└── README.md             # Project documentation (Chinese & English)

### 核心设计原则
1.  **区块懒加载**：仅加载玩家周围区块，降低启动/运行性能消耗；
2.  **数据与渲染分离**：方块数据存在内存数组（O(1) 直访），渲染用 MultiMesh 批量处理；
3.  **热更新友好**：基于 Godot 原生 PCK 资源包，支持脚本/材质热更。

---

## 安装教程
### 环境准备
1.  下载并安装 Godot 4.2+ 稳定版（Forward+ 渲染器）：https://godotengine.org/download/
2.  克隆本仓库到本地：
    ```bash
    git clone https://gitee.com/你的用户名/童话镇DAO.git
### 运行项目
打开 Godot 编辑器，点击「导入项目」，选择仓库根目录的 project.godot 文件；
等待资源索引完成（首次导入约 10 秒，后续秒开）；
点击编辑器顶部「运行」按钮（▶️），即可启动游戏。
#### 注意事项
建议将项目放在 SSD 中，提升资源加载速度；
若启动卡顿，可先关闭「自动刷新资源」（编辑器设置 → 文件系统 → 取消勾选）。
#### 使用说明
#### 基础操作
按键	功能
WASD	玩家移动
鼠标	视角控制
左键	破坏方块
右键	放置方块
滚轮	切换手持方块类型
Tab	打开 / 关闭背包界面
#### 核心玩法
世界探索：玩家移动时自动加载周围区块，远离的区块自动卸载；
方块交互：破坏 / 放置方块后，周围方块会自动检测暴露面，切换「土壤（表层 / 圆角）」/「石头（地下）」材质；
建造：支持基础方块堆叠，后续将扩展「合成系统」「建筑模板」。
#### 参与贡献
Fork 本仓库到你的 Gitee 账号；
新建功能分支：git checkout -b Feat_方块合成系统；
提交代码：git commit -m "feat: 新增方块合成逻辑"；
推送分支：git push origin Feat_方块合成系统；
新建 Pull Request，描述功能 / 修复内容，等待审核合并。
#### 贡献规范
代码风格：遵循 GDScript 官方规范（变量小写 + 下划线，函数名动词开头）；
新增功能：优先保证性能（避免逐节点操作，优先用批量 API）；
提交信息：feat（功能）/fix（修复）/docs（文档）/style（格式）。
#### 开发计划
 基础体素区块生成 + 邻域检测
 简画动漫风格着色器（圆角方块）
 方块合成系统
 生物 / NPC 基础逻辑
 移动端适配（安卓 /iOS）
致谢
感谢 Godot 引擎提供的轻量化 3D 开发能力；
参考《我的世界》体素逻辑设计，适配简画动漫风格的视觉重构。
    