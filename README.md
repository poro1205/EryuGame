# 紫藤花森林 · 神秘遗迹 / Wisteria Hollow V6.0

**阶段一 · Unity 6 + URP 技术验证工程。尚未在 Unity 或 Windows 上运行，暂不具备实机验收条件。**

这是独立的 `v6.0` 分支。Godot 版保留在 [master](https://github.com/poro1205/EryuGame/tree/master) 和 [v5.1](https://github.com/poro1205/EryuGame/tree/v5.1)。本分支提供源工程、美术原图、三维网格、动画切片定义、导入与构建脚本、逻辑测试和离线美术预演。没有打包可执行文件。

[下载本分支 ZIP](https://github.com/poro1205/EryuGame/archive/refs/heads/v6.0.zip) · [查看测试、资源清单与已知问题](Validation/REPORT.md) · [下载连续动作预演 MP4](https://github.com/poro1205/EryuGame/raw/refs/heads/v6.0/Validation/OpenGL-Study.mp4)

## 先看美术预演

下图为 Blender 离线渲染，使用工程中的网格、材质原图与角色切片，展示构图、比例和遮挡。Unity 的实际曝光、阴影、景深和 HUD 仍需校准。

![Blender 离线场景预演，非游戏截图](Validation/Blender-Study.png)

[OpenGL 离线动作预演](Validation/OpenGL-Study.mp4) 使用本工程 C# 的战斗和选帧记录驱动三维渲染，画面标有 NOT UNITY。全片 7.2 秒，1280×720，60 帧/秒，不含 Unity HUD。每段从独立的测试站位开始。

| 片段起点 | 内容 | C# 记录的直接命中 |
|---|---|---|
| 0.0 秒 | 普攻准备、挥剑、击退与收招 | 1 |
| 2.4 秒 | Q 蓄力、火弧展开、命中与消散 | 3 |
| 4.8 秒 | E 地面法阵、喷发、火柱与余烬 | 2 |

## 在 Unity 里打开

1. 用 Unity Hub 安装 **Unity 6.0 LTS**，工程版本标记为 `6000.0.62f1`。可选同系列较新的安全补丁，先在副本验证。完成本机合法授权。构建 Windows 时请确认 Windows x86-64 Standalone 和 Mono 后端可用。
2. 解压分支文件，直接把包含 `Assets`、`Packages` 和 `ProjectSettings` 的目录加入 Hub。也可以执行以下命令取得独立副本。

   ```bash
   git clone --branch v6.0 --single-branch https://github.com/poro1205/EryuGame.git WisteriaV6
   ```

3. 允许 Package Manager 解析 [manifest](Packages/manifest.json) 中的 URP 17.0.4、Shader Graph 17.0.4 和 2D Sprite 等依赖。等待编译和首次导入完成。输入使用旧版 Input Manager，Active Input Handling 应为 Input Manager (Old) 或 Both。
4. 首次打开时，[MakeDemo.cs](Assets/Editor/MakeDemo.cs) 会尝试配置渲染管线并生成资源。若没有看到 `Assets/Resources/SceneBank.asset`，或修改过图集，执行菜单 **Wisteria → 1 Prepare URP and animation assets**。确认 Console 无错误，并检查 `Assets/Generated/Party.controller`、36 个动画片段和 `Moonlight.asset`。这些文件由编辑器生成，本次未能实际生成或验证。
5. 打开 [Assets/Shrine.unity](Assets/Shrine.unity)，在 Game 视图选 1600×900 或 16:9，按 Play。场景文件保存启动对象，地图网格、光源、相机和战斗实体由 `GardenDemo.Awake` 和第一帧更新构建。编辑模式下无法直接看到完成的森林。

## 操作

| 输入 | 功能 |
|---|---|
| WASD 或方向键 | 八方向移动，沿东北石桥可到达北岸遗迹 |
| 鼠标左键或空格 | 朝指针方向挥剑。按住左键可连续攻击 |
| Q | 朝指针方向使用烈焰弧斩 |
| E | 在指针对应的地面位置释放爆炎术 |
| 1 | 恢复 140 HP，初始 4 瓶 |
| B、P、M | 查看药水、狐狸状态、地图 |
| Esc、R | 关闭面板、重置战斗 |

底栏也可以点击。点击技能图标使用当前朝向前方的默认瞄准点。精确选择 E 的落点请用键盘。

## 在 Windows 上构建和取证

单独构建可执行 **Wisteria → 2 Build Windows x64**。输出目标为 `Builds/Windows/Wisteria.exe`，分发需保留整个 `Windows` 目录。

也可在装有已授权编辑器的 Windows x64 电脑上关闭本工程的其他编辑器实例，从工程目录运行 [Windows.ps1](Tools/Windows.ps1)。需要可见的图形桌面和足够的磁盘空间。按安装位置替换编辑器路径。使用 `-BuildOnly` 可只构建并压缩。

```powershell
.\Tools\Windows.ps1 -Editor 'C:\Program Files\Unity\Hub\Editor\6000.0.62f1\Editor\Unity.exe'
```

脚本计划依次构建、压缩、独立运行 20 秒性能采样、启动另一次 Player 做固定步长取帧。每次运行写入独立的 `Builds/Checks-时间戳` 目录。预期产物有 `Wisteria-Win64.zip`、构建和运行日志、`timing.txt`、`Cut`、`Arc`、`Flame` 三组各 144 张 PNG。PATH 中有支持 libx264 的 FFmpeg 时，还会编码三段 60 帧/秒的视频。PNG 可用于逐帧检查和截取静帧。

**该流程尚未执行。** 捕获采用预设初始站位与真实战斗逻辑，录制帧率不能用作运行性能。鼠标瞄准、自由操作、宽高比、长时间稳定性和最终美术质量需另行实机检查。
