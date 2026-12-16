# Wisteria Fantasy ARPG · Godot 4.8

独立的 Godot 4.8 Stable 工程，入口为 [game/project.godot](game/project.godot)。本分支沿用项目自有的紫藤森林原画、网格、切片和技能图集，在 Godot 中重新实现渲染和玩法。

## M00 技术准备

- 将 V5.0 的 GDScript 当作玩法基准，从 [master](https://github.com/poro1205/EryuGame/commit/442ce59b47f80504fea8ac7cd9fbec2f0cd3864a) 核对移动、施法、宠物、怪物、药水、重生和界面交互。上传的 Wisteria (1).zip 超过单文件读取上限，无法确认该压缩包是否含不同改动。
- 参考片 OpenGL-Study.mp4 的 SHA-256 为 `6bc0fcf62ad15c77e27d0d4ef267bdf2d425fd787f88135561095c053bfa26ba`，与项目 [v6.0](https://github.com/poro1205/EryuGame/commit/35c74f632562d72957b30bf2259f2c45d1ee583c) 中的预演一致。画面是斜俯视、浅发红围巾剑士与白狐、紫金蛙、粉翅蜂的组合。林地用冷蓝紫阴影反衬火光。剑士可见高度约占画高六分之一。原片没有 HUD，界面依照 V5 和本次需求设计。
- 以东、北作为地面坐标，1 米对应旧版 100 个地面单位。Godot 世界坐标为 (东, 高度, -北)。相机正交俯角 40.54°，南北投影缩短为约 0.65。使用 3D 深度测试、真实平行光阴影、局部点光、雾、轻度画面上下缘柔焦。角色用带纹理切片和独立脚底锚点的 Sprite3D。
- [tools/Forest.py](tools/Forest.py) 生成 14 组地形、植被和建筑网格，共 106,846 个顶点、114,707 个三角形和 46 处主障碍。Godot 读取网格缓存，另建晶石、光源和粒子。图集原图在 [game/art](game/art)，全部来自本项目。森林、纹理、角色与图标含 AI 辅助原创设计。按图集锚点切片，不依赖 Unity 安装或外部游戏资源。

## M01 视觉验证

[林间初版截图](evidence/FirstLight.png) 来自 Godot 4.8 Forward+ 实际运行。以它为基础调整了火把强度、苔藓、魔法石和阴影精度。使用 Godot 命令行参数 `-- tour` 可观看场景镜头。

[连续实机镜头 M01](evidence/M01.mp4) 使用 1600×900 Forward+ 和固定 24 fps 取帧，全长 7.25 秒。由 Godot Movie Maker 写出并编码为 H.264。该取帧速度与硬件实时帧率无关。
