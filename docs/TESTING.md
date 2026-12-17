# V6.0 测试报告与复现步骤

## 结论

本发布包使用 Godot 4.8 Stable 官方版本 `6b1d9928d` 和对应的 64 位导出模板。[Windows Server 2025](https://github.com/poro1205/EryuGame/actions/runs/49962159789)、Linux 原生程序和 Wine 10 下的 Windows 程序均已实际运行。**尚缺 Windows 10/11 硬件显卡测试，软件渲染结果未达到 60 FPS。** 录像采用固定时间步。性能测试独立运行，记录真实墙钟时间。

## M02 方向和地图

- [动作取样结果](../evidence/Motion.txt) 来自 8 个方位 × 6 种状态 × 60 个时间点，合计 2,880 次。验证图集边界、左右朝向标记、各段动作实际访问的帧数。模拟灵狐从南岸绕障碍并经石桥到达北岸，验证普通地面角色无法从非桥面直接穿河。
- [资源检查](../evidence/Assets.txt) 覆盖 180 格角色动作和 116 格技能效果。逐张检测非空、图内坐标和每张表内的整格哈希差异。另检查地图索引及中文 HUD 字形。该检查无法保证所有姿势的手绘细节完全一致。
- 角色使用 CharacterBody3D 和 Sprite3D。在地面坐标中做分步圆形碰撞，采用 0.25 米 AStarGrid2D 寻路、局部避让和桥面高程。大树、石柱和岩堆等有 46 处障碍。小草、花和小块碎石可穿行。蜂能飞过河道。并未给每片叶子单独加物理碰撞体。

## M03 战斗数值

[235 项断言](../evidence/Battle.txt) 在 Godot 中运行。检查了八方向、距离边界、身前与身后、判定前后姿势、命中停顿、击退、重复判定、群伤、冷却、药水、狐狸援护和复苏、蛙扑击、蜂飞弹、初始位置、重开与鼠标投影。已对 GitHub 重新克隆的目录执行干净导入并重跑战斗和动作测试。

| 动作 | 动作时长 | 判定点 | 伤害 | 地面范围 | MP | 冷却 |
|---|---|---|---|---|---|---|
| 普攻 | 0.46 秒 | 0.1978 秒 | 48 | 前方 1.62 米 | 0 | 0.48 秒 |
| 烈焰弧斩 | 0.72 秒 | 0.3096 秒 | 104 | 前方 3.10 米 | 18 | 2.6 秒 |
| 爆炎术 | 0.72 秒 | 0.4536 秒 | 120 | 指针落点半径 1.90 米 | 30 | 4.2 秒 |

沿用原版的极近距离容差 0.48 米。剑士 12 级，初始 HP 360、MP 100，每秒回复 6 MP。药水初始 4 瓶，每瓶恢复 140 HP，冷却 5 秒。狐狸 155 HP、伤害 28。藤纹蛙 145 HP、伤害 21。花翅蜂 95 HP、飞弹伤害 15。受击硬直 0.24 秒，击退最大 0.19 米，命中怪物停顿 0.052 秒。旧版场地与本版三维几何不同，坐标、站位、绕行和镜头边界经过重设。

## M04 动画与技能

- 剑士的 East、Northeast、North、South、Southeast 每张各 16 格。Stride 另有 20 格步行，Fall 16 格受击和倒地。五个绘制方向配合三个左右翻转方向。每个方向待机、步行、跑动和普攻分别访问 4 格。Q 用 6 格，E 用 5 格，施法前段共用蓄能原画，判定时进入剑刃伸出的姿势，收招取自挥剑原画。未单独手绘全部八组左右姿势。
- Kitsune、Gilded、Bloom、Rally 各 16 格。Rally 是新补的狐狸扑咬、受击与倒地和两种敌人的受击动作。蛙跳移动，蓄力后向前扑击，死亡有翻倒。蜂靠近、保持射程并在发射后拉开距离，死亡时失去高度翻落。受击方向影响击退向量。多段状态有共用帧，动画表中也保留了备用帧。
- 在 [Figure.gd](../game/cast/Figure.gd) 以模拟时钟采样角色。常规待机 1.3 周期/秒，行走 1.91 周期/秒，跑动与蛙跳 2.65 周期/秒，蜂待机和移动振翅为 4 和 5 周期/秒。怪物及宠物倒地动作约 0.57 秒，之后才启动像素消散。
- [Flame.gd](../game/skills/Flame.gd) 将 6 张逐帧图集排入战斗时间轴。cut 16 格 / 0.40 秒，arc 24 格 / 0.72 秒，sigil 16 格在 0.4536 秒内聚集并继续转动淡出 0.45 秒，eruption 32 格 / 0.96 秒，impact 12 格 / 0.28 秒，ignite 16 格，火把按每秒 26 格循环。火弧与剑气分别在判定点前 0.12 和 0.08 秒开始。火柱沿相机轴做深度偏置以免被地面截断。火焰有渲染光照和独立的火星轨迹。
- 图集来自本项目的 [离线特效生成器](../tools/forge.cpp)。实时层预分配 24 个 Sprite3D、复用技能点光源及最多 288 个火星，落花上限 165，仅方向光开启阴影。地图网格、特效表和角色切片信息已包含在源工程，普通用户无需运行生成器。

命中火星在初版中可能跨帧重复触发。现在每次命中只触发一次，拖尾和魔力聚集仍持续发射。Forward+ 使用 GPUParticles3D。OpenGL 无法手动发射同类粒子，改用 [GlEmbers.gd](../game/skills/GlEmbers.gd) 更新固定容量的 MultiMesh，复用渐变、材质和四边形。[7 项回归检查](../evidence/Embers.txt) 覆盖首帧、重复、可见数、不同寿命、容量、消散和重开。

## M05 图形窗口实测

| 运行程序 | 测试方式 | 结果 |
|---|---|---|
| [Win64 原生运行](../evidence/Windows-2025.txt) | Windows Server 2025，1028×720 窗口，Forward+ | 26 项通过，0 项失败 |
| [Win64 兼容模式](../evidence/Win64-OpenGL.txt) | Wine 10，1280×720，OpenGL | 26 项通过，0 项失败 |
| [Win64 发布程序](../evidence/wctrlfinal.txt) | Wine 10，1600×900，Vulkan Forward+ | 26 项通过，0 项失败 |
| [Linux 发布程序](../evidence/lctrlfinal.txt) | Debian 13，1280×720，Vulkan Forward+ | 26 项通过，0 项失败 |

[PlayerProbe.gd](../game/tests/PlayerProbe.gd) 通过引擎注入按键和鼠标事件，检查开场、相机、实体数量、背包和宠物面板、大小地图、快捷栏点击、关闭面板、方向键、WASD、步行、普通攻击、Q、E、药水、冷却和重置。两项针对截图保存，另 24 项可无窗口复测。初次测试因自动鼠标未考虑窗口缩放而失败，改用视口最终变换后复测通过。此流程不覆盖所有鼠标硬件、高 DPI、输入法和多显示器组合。

[Windows 脚本](../tools/WindowsSmoke.ps1) 对 [f1f6b99](https://github.com/poro1205/EryuGame/commit/f1f6b990b9cb28a7c5f5cb77ce2055b0d5eda7fe) 的下载包核对 SHA-256 后解压运行。无窗口运行通过 24 项检查和 432 步战斗，普攻、Q、E 各命中 1、3、2 个目标。在另一次有窗口的运行中，开场和地图的实际视口为 1028×578，等距取样分别得到 3449 和 3103 种颜色。脚本检测了空白帧。归档的 Windows 结果来自 Actions 检查注释。当前网络不允许取回 Actions 临时附件，仓库展示的 Win64 截图和战斗录像由 Wine 上的同一程序生成。

## M06 性能、打包与已知问题

单独启动进程，不录制、不锁固定步长、关闭垂直同步。场上有玩家、灵狐及初始 5 只敌人，循环尝试 Q、E 和普攻。预热 12 帧，随后至少采集 15 秒且至少 48 帧。Windows Server 请求 1600×900，系统将窗口限制为 1028×749，两项 Linux 主机测试按 1600×900 输出。各设备负载和分辨率不同，无法直接比较。

| 平台 | 渲染设备 | 时长 | 样本 | 平均 FPS | 中位帧时 | P95 帧时 |
|---|---|---:|---:|---:|---:|---:|
| [Win64 / Windows Server 2025](../evidence/Windows-2025.txt) | Microsoft Basic Render Driver | 16.56 秒 | 48 | 2.90 | 344.11 ms | 352.63 ms |
| [Win64 / Wine](../evidence/wperffinal.txt) | llvmpipe LLVM 19.1.7 | 15.21 秒 | 54 | 3.55 | 276.91 ms | 344.20 ms |
| [Linux](../evidence/lperffinal.txt) | llvmpipe LLVM 19.1.7 | 15.10 秒 | 57 | 3.77 | 261.07 ms | 314.46 ms |

1. Windows 和 Linux 云机均用 CPU 软件渲染。三组结果均低于目标。脚本为避免低帧率穿透将单次战斗步长限制到 0.08 秒，因此极低帧率下也会出现战斗时间变慢。尚缺原生 Windows 10/11 + 硬件显卡上的启动、驱动兼容性、帧率和长时间稳定性结果。
2. Wine 启动时报告 CreateDispatcherQueueController 0x80004001 和 SDR 白点读取警告。测试仍正常结束，见原始日志。不能从 Wine 推断原生 Windows 会出现相同问题。导出使用 Godot 官方标准模板，未加代码签名。
3. 树冠和前景可能局部挡住角色。锚点根据透明通道统计估计，镜像方向可能换手，个别动作有轮廓和脚底的小幅跳动。怪物的击退使用方向位移配合独立受击表，未逐个方向分别重绘。花翅蜂的攻击以远程飞弹为主，起手前冲与攻击共用动作，缺少独立的加速冲刺图集。
4. UI 沿用 V5 的药水背包、伙伴状态和区域地图。保持单地图循环战斗，未增加商店、剧情、音频或永久进度。原片无 HUD，使用本项目图标和 Noto Serif CJK SC 字体子集，许可见 [Font-LICENSE.txt](../Font-LICENSE.txt)。
5. 文件传输限制导致无法读取本次上传的 Wisteria (1).zip。复用依据是可核对的仓库 V5.0 源码和与上传视频一致的本项目原画与模型。未声称两个 ZIP 完全相同。

## 复测入口

Windows 解压后可用 Verify.cmd 执行窗口检查和帧时采样，保持窗口可见。命令行可直接使用下列参数复现相同入口。正常启动不进入测试模式。

```powershell
.\Wisteria.exe --disable-vsync --fixed-fps 60 -- controls
.\Wisteria.exe --disable-vsync -- performance
.\Wisteria.exe --disable-vsync --fixed-fps 60 --write-movie combat.avi -- combat
```

在仓库根目录，使用 Godot 4.8 Stable 运行以下检查。Python 资源检查需 Pillow 和 fontTools，媒体检查需 FFmpeg 和 FFprobe。

```bash
godot --headless --path game --import
godot --headless --path game --script res://tests/Motion.gd
godot --headless --path game --script res://tests/Checks.gd
godot --headless --path game --rendering-method gl_compatibility --script res://tests/Embers.gd
godot --path game --fixed-fps 24 --script ../tools/Traverse.gd
python3 tools/check_art.py
python3 tools/verify_media.py evidence/*.mp4
```

[返回下载和运行说明](../README.md)
