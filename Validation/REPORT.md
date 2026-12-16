# V6.0 阶段一验证记录

本次在 Linux 环境执行了独立 C# 逻辑、素材和离线渲染检查。未安装 Unity Editor、Unity Hub 或 Windows 构建模块，当前环境对 Unity 官方下载、包管理和授权服务的网络访问受限。未启动 Unity，未得到 Unity 编译成功、Win64 可运行或达到目标画质与帧率的证据。

## 已执行

| 检查 | 结果与范围 |
|---|---|
| [C# 测试输出](Logic.txt) | Mono 执行生产代码 Battle、Motion、Take。341 项检查通过，覆盖生成点、八方向镜像和动作帧、攻击范围边界、命中前后帧、伤害、资源消耗、硬直、击退、药水、宠物协攻、蜂弹、河岸与过桥 |
| 逻辑负载 | 本次样本中 36,000 次固定步进，852 次接受的攻击，134 毫秒。仅计 CPU 模拟循环，定期重置战斗，不含 Unity、绘制或捕获开销 |
| [资源校验](Assets.txt) | 19 张 PNG 通过检查。9 张角色表共 144 格，6 张特效表共 116 格。所有切片在图内且非空，每张表内未发现相同的整格数据。场景与脚本 GUID、Shader Graph 对象引用通过静态检查 |
| 生成可复现性 | 从本分支的 Forest.py 和 forge.cpp 在隔离目录重新生成地图与 6 张特效图集，逐文件二进制比较一致 |
| 三维地图 | 读取 14 组网格、106,846 顶点、114,707 三角形、46 个障碍区。索引均在范围内，读到文件末尾 |
| 离线动作 | 每段独立运行 144 步，按顺序命中 1、3、2 个目标，三种效果均已结束。FFprobe 解码读取 432 帧，7.2 秒。预演使用独立 OpenGL 着色器和取景，未验证 Unity 的 Animator、粒子系统或 HUD |
| 静态构图 | Blender Cycles 渲染 1600×900 场景预演，检查了道路、桥、树冠、光源和角色相对尺寸 |

## 资源和功能范围

- [三维网格](../Assets/Resources/Hollow.bytes) 由 [Forest.py](../Tools/Forest.py) 生成，包含起伏石桥、带倒角的石板、双岸草地与水面、门拱、石柱、树干、藤蔓、苔岩、火盆、花草和远林。树冠和花簇使用带透明裁切的折面植被。地面角色使用圆形障碍、局部绕行和桥头引导点，花翅蜂可飞越水面。
- [原图](../Assets/Art) 中剑士、狐狸、藤纹蛙、花翅蜂、图标和环境纹理为本次用图像生成工具制作的 13 张原创设计图集与纹理。角色图集按 [Cells.csv](../Assets/Resources/Cells.csv) 的逐帧裁切框和脚底锚点导入。使用点采样及像素化着色。未导入参考游戏的角色或场景资源。
- [Unity 运行逻辑](../Assets/Scripts/GardenDemo.cs) 使用正交相机，俯角约 40.54°，随主角移动。URP Forward 设计含主光阴影、火把、门口冷光、复用的技能点光源、接触阴影、雾、泛光与高斯景深。植被、溪流和特效使用 [ShaderLab/HLSL](../Assets/Shaders)，金属饰边使用 Gilt Shader Graph，无法载入时回退至 URP Lit。粒子池上限为 130 片花瓣和 220 个火星。
- [战斗代码](../Assets/Scripts/Battle.cs) 采用每米 100 个旧版地面单位。剑士 12 级，360 HP、100 MP、每秒回复 6 MP。狐狸 155 HP，藤纹蛙 145 HP，花翅蜂 95 HP。狐狸跟随并近战协攻，蛙巡逻接近和扑击，蜂保持距离并发射飞弹。包含命中停顿、伤害显示、击退、硬直、死亡、波次补充、药水和基础 HUD。基础规则与数值参考原 Godot 工程，未做逐场景等价性验收。

| 动作 | 时长 | 判定时刻 | 伤害 | 半径 | 消耗 MP | 冷却 |
|---|---|---|---|---|---|---|
| 普攻 | 0.46 秒 | 0.1978 秒 | 48 | 前方 1.62 米 | 0 | 0.48 秒 |
| Q 烈焰弧斩 | 0.72 秒 | 0.3096 秒 | 104 | 前方 3.10 米 | 18 | 2.6 秒 |
| E 爆炎术 | 0.72 秒 | 0.4536 秒 | 120 | 落点 1.90 米 | 30 | 4.2 秒 |

### 动画与播放时间

[Motion.cs](../Assets/Scripts/Motion.cs) 按模拟时间确定图集、行、朝向和进度，Animator 在归一化时间上采样。导入器以 24 fps 写每行 4 格，末尾重复最后一帧以保留完整时长。实战速度由下表控制，命中停顿期间冻结战斗时间。

| 图集 | 帧数与用途 |
|---|---|
| East、Northeast、North、Southeast、South | 各 16 格，五个绘制方向左右镜像扩展至八方向。待机每秒 1.3 个周期，移动每秒 2.65 个周期。普攻和施法各 4 格，第三格对应判定时点 |
| Fall | 16 格，按朝向选择前三行，受击使用开头两格，倒地 0.57 秒 |
| Kitsune | 16 格，待机、走、跑各 4 格，攻击 2 格共 0.56 秒，受击与倒地共享最后两格 |
| Gilded | 16 格，呼吸、跳跃、扑击、受击与翻倒。攻击 0.84 秒 |
| Bloom | 16 格，待机与移动振翅各 4 格，每秒 4 或 5 个周期，攻击 0.8 秒，受击与坠落共享末行 |
| cut、arc | 16 格 / 0.40 秒、24 格 / 0.72 秒，分别提前 0.08 秒和 0.12 秒起弧，朝目标方向投射到场地 |
| sigil、eruption | 16 格法阵在 0.4536 秒内聚集，继续旋转淡出 0.45 秒。32 格爆炎持续 0.96 秒 |
| ignite、impact | 16 格火焰，火把以 26 fps 循环，Q 蓄力按判定时长采样。命中闪光 12 格 / 0.28 秒，也用作爆炎的地面冲击波 |

6 张技能图集沿用本项目 v5.1 自制的 [C++ 烘焙器](../Tools/forge.cpp) 输出，调整了资源路径。火弧、火柱、法阵等在图集中逐帧变化。Unity 侧增加世界空间定位、火星、短时照明和命中反馈。Q 和 E 使用同一行剑士施法原画，判定时点和后续特效不同。

## 已知问题与验收缺口

1. 目前只有 Unity 源工程、资源和生成器。包解析、编辑器编译、SceneBank、Animator Controller、36 个动画片段、URP 资源生成及 Shader Graph 导入仍待实际验证。未提供已生成的 Controller 或 Windows 可执行包。
2. 未运行 Unity 的图形和输入代码。正交相机景深、植被遮挡、角色接地、受击着色、前后层级、火弧与实际剑尖的配合、地图边缘和分辨率适配均需人工复核。无法从其他渲染器推断最终品质。
3. 当前是五个绘制方向加镜像，有左右手互换的可能。动作密度、不同方向的一致性、生成图的武器细节和枢轴需进一步逐帧修整。宠物攻击仅两格，怪物受击和死亡复用末行。现有像素风图像配合采样处理，未完成逐像素人工定稿。
4. 小地图、背包和宠物信息使用基础英文 IMGUI。桥梁寻路和碰撞为这张地图专用的近似方案，密集障碍附近可能卡位。尚未完成第二阶段动画和 UI 打磨。
5. [Windows 构建脚本](../Tools/Windows.ps1) 和 [Player 验证入口](../Assets/Scripts/PlayerCheck.cs) 未运行。没有实机截图、实机视频、GPU 测试或可报告的游戏 FPS。第三阶段需在授权环境构建、实测并审查连续画面。

## 可复现的独立检查

在工程目录使用 Mono、Python 3 和 Pillow。后两步生成预演，额外需要带 EGL 的 OpenGL、ModernGL、glcontext、FFmpeg 和 Blender。

```bash
python3 Tools/Validate.py
mcs -r:System.Numerics Assets/Scripts/Battle.cs Assets/Scripts/Motion.cs Assets/Scripts/Take.cs Tools/Exercise.cs -out:/tmp/Exercise.exe
mono /tmp/Exercise.exe
mcs -r:System.Numerics Assets/Scripts/Battle.cs Assets/Scripts/Motion.cs Assets/Scripts/Take.cs Tools/Trace.cs -out:/tmp/Trace.exe
mono /tmp/Trace.exe > /tmp/takes.txt
python3 Tools/Study.py /tmp/takes.txt /tmp/study.mp4
blender -b -t 4 -P Tools/Lookdev.py
```

[Measure.py](../Tools/Measure.py) 从透明通道计算切片和锚点，需要 NumPy 和 Pillow。重新运行会覆盖 Cells.csv。重新生成地图可运行 `python3 Tools/Forest.py`。从工程根目录运行 `g++ -std=c++17 -O3 Tools/forge.cpp -lz -o /tmp/forge && /tmp/forge` 将重写六张特效图。日常打开 Unity 工程无需重新生成这些输入文件。

[返回工程和 Windows 验证步骤](../README.md)
