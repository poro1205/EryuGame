# Wisteria Fantasy ARPG · 紫藤花森林

**Godot 4.8 Stable | Windows x64 | V6.0**

[下载 Windows 试玩版 ZIP](https://github.com/poro1205/EryuGame/raw/refs/heads/godot-v6.0/downloads/Wisteria-Godot6-Win64.zip) · [操作说明](docs/打开试玩版.txt) · [下载工程和全部素材 ZIP](https://github.com/poro1205/EryuGame/raw/refs/heads/godot-v6.0/downloads/Wisteria-Godot6-Source.zip) · [测试报告与已知问题](docs/TESTING.md) · [M01 实机镜头](evidence/M01.mp4)

**解压整个 ZIP，双击 Wisteria.exe。** 同目录的 Wisteria.pck 是游戏数据，请一起保留。试玩不需要安装 Unity 或 Godot。工程位于新的 `godot-v6.0` 分支，原 `master`、`v5.1`、`v6.0` 各自保留。

## 战斗实录

[**播放或下载 7.2 秒连续战斗视频**](https://github.com/poro1205/EryuGame/raw/refs/heads/godot-v6.0/evidence/Combat.mp4) · [八方向移动](https://github.com/poro1205/EryuGame/raw/refs/heads/godot-v6.0/evidence/Traversal.mp4) · [录制日志](evidence/Win64-Combat.txt)

视频直接来自 ZIP 内同一份 Win64 程序在 Wine 中的 Godot Movie Maker 输出。1600×900、每秒 60 个固定时间步。每段使用独立预设站位和一次自动施法，敌人移动、协攻、伤害、受击与死亡均由游戏计算。原始视频有 433 帧，去掉结束检查的最后一帧，保留 432 帧。录制耗时见日志，实际运行帧率另行测量。

| 片段 | 起点 | 直接命中数 | 查看单帧 |
|---|---:|---:|---|
| 普攻 | 0 秒 | 1 | [挥剑](evidence/Sword.png) |
| Q 烈焰弧斩 | 2.4 秒 | 3 | [火弧](evidence/Arc.png) |
| E 爆炎术 | 4.8 秒 | 2 | [爆炎](evidence/Eruption.png) |

![烈焰弧斩游戏实录，Win64 程序由 Wine 启动](evidence/Arc.png)

![Win64 游戏开场，Wine 运行截图](evidence/Win64-Wine.png)

## 运行状态

[Windows Server 2025 自动检查](https://github.com/poro1205/EryuGame/actions/runs/49962159789) 解压并运行了本页的 Win64 发布包。图形窗口 26 项、无窗口操作 24 项和 432 步战斗回放均通过。另在 Wine 10 下检查了 Forward+ 和 OpenGL 兼容模式。显卡驱动不支持默认渲染时可双击包内的 `Compatibility.cmd`。

**尚未通过 1600×900、60 FPS 的性能验收。** Windows 云端使用 Microsoft Basic Render Driver，窗口受限于虚拟桌面，实测平均 2.90 FPS。在 Linux 云机上以 1600×900 通过 Wine 启动 Win64 包，平均 3.55 FPS。所有这些设备都用 CPU 渲染。Windows 10/11 硬件显卡的表现仍待检验。可双击 `Verify.cmd` 在本地测量并将结果保存到游戏目录。

## 操作

| 输入 | 效果 |
|---|---|
| WASD 或方向键 | 八方向跑动，按住 Shift 改为步行 |
| 左键 / 空格 | 朝指针挥剑，按住左键连击 |
| Q | 朝指针方向施放烈焰弧斩 |
| E | 在鼠标指向的地面施放爆炎术 |
| 1 | 恢复 140 HP，初始 4 瓶 |
| B、P、M | 查看背包、宠物和地图 |
| Esc、R | 关闭面板、重开战斗 |

底栏可点击，点击攻击图标时默认瞄准面前 1.7 米。按键 E 可精确选点。战斗会在开场时自动开始，清场后 2 秒刷新下一波。狐狸倒下 8 秒后可重新加入。没有另设任务、装备或存档系统。

## 从工程启动

用 Godot 4.8 Stable 导入 `game/project.godot`，首次导入等待纹理和字体处理完成，按 F5。场景在运行时读取 `game/art/Hollow.bytes` 并创建网格、角色和相机。命令行示例假定 godot 指向 4.8 Stable。在安装对应的导出模板后可从仓库根目录执行以下命令。

```bash
godot --headless --path game --import
godot --path game
mkdir -p build
godot --headless --path game --export-release Windows ../build/Wisteria.exe
python3 tools/package.py build
```

独立的 Godot 4.8 Stable 工程，入口为 [game/project.godot](game/project.godot)。本分支沿用项目自有的紫藤森林原画、网格、切片和技能图集，在 Godot 中重新实现渲染和玩法。

## M00 技术准备

- 将 V5.0 的 GDScript 当作玩法基准，从 [master](https://github.com/poro1205/EryuGame/commit/442ce59b47f80504fea8ac7cd9fbec2f0cd3864a) 核对移动、施法、宠物、怪物、药水、重生和界面交互。上传的 Wisteria (1).zip 超过单文件读取上限，无法确认该压缩包是否含不同改动。
- 参考片 OpenGL-Study.mp4 的 SHA-256 为 `6bc0fcf62ad15c77e27d0d4ef267bdf2d425fd787f88135561095c053bfa26ba`，与项目 [v6.0](https://github.com/poro1205/EryuGame/commit/35c74f632562d72957b30bf2259f2c45d1ee583c) 中的预演一致。画面是斜俯视、浅发红围巾剑士与白狐、紫金蛙、粉翅蜂的组合。林地用冷蓝紫阴影反衬火光。剑士可见高度约占画高六分之一。原片没有 HUD，界面依照 V5 和本次需求设计。
- 以东、北作为地面坐标，1 米对应旧版 100 个地面单位。Godot 世界坐标为 (东, 高度, -北)。相机正交俯角 40.54°，南北投影缩短为约 0.65。使用 3D 深度测试、真实平行光阴影、局部点光、雾、轻度画面上下缘柔焦。角色用带纹理切片和独立脚底锚点的 Sprite3D。
- [tools/Forest.py](tools/Forest.py) 生成 14 组地形、植被和建筑网格，共 106,846 个顶点、114,707 个三角形和 46 处主障碍。Godot 读取网格缓存，另建晶石、光源和粒子。图集原图在 [game/art](game/art)，全部来自本项目。森林、纹理、角色与图标含 AI 辅助原创设计。按图集锚点切片，不依赖 Unity 安装或外部游戏资源。

## M01 视觉验证

[林间初版截图](evidence/FirstLight.png) 来自 Godot 4.8 Forward+ 实际运行。以它为基础调整了火把强度、苔藓、魔法石和阴影精度。使用 Godot 命令行参数 `-- tour` 可观看场景镜头。

[连续实机镜头 M01](evidence/M01.mp4) 使用 1600×900 Forward+ 和固定 24 fps 取帧，全长 7.25 秒。由 Godot Movie Maker 写出并编码为 H.264。该取帧速度与硬件实时帧率无关。

## M02 至 M06 验收资料

[八方向移动实录](evidence/Traversal.mp4) 来自 Godot 4.8 的实际关卡。自动按下 WASD 和 Shift，在即时战斗中经过草地和石板路。共采集八个方向、15.07 米的行走和奔跑。此片在修正命中火星前使用 Linux 版 Godot 录制，窗口设置 1280×720，Movie Maker 按工程基准输出 1600×900。

[地图窗口截图](evidence/Map-Wine.png) · [角色与技能原图](game/art) · [测试和已知问题](docs/TESTING.md) · [文件校验码](downloads/SHA256SUMS.txt)
