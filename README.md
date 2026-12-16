# 紫藤花林 · Wisteria ARPG V5.1

Godot 4.8 stable 单场景战斗 Demo。本分支仅更新攻击动作、技能和战斗反馈。原版见 [master 上的 V5.0](https://github.com/poro1205/EryuGame/tree/master)。

[下载 Windows x64 试玩包](https://github.com/poro1205/EryuGame/raw/refs/heads/v5.1/downloads/Wisteria.zip) · [动画图集](art/combat/) · [开发与测试报告](CombatReport.md)

## 实机视频

| 录屏 | 观察重点 |
|---|---|
| [01 普攻 · 右、上、左、下](https://github.com/poro1205/EryuGame/raw/refs/heads/v5.1/recordings/cut.mp4) | 蹬地、抬剑、挥刃、收招和蓝金拖尾 |
| [02 Q · 烈焰弧斩](https://github.com/poro1205/EryuGame/raw/refs/heads/v5.1/recordings/arc.mp4) | 剑尖聚火、火弧命中三只敌人、余焰碎裂 |
| [03 E · 爆炎术](https://github.com/poro1205/EryuGame/raw/refs/heads/v5.1/recordings/boom.mp4) | 魔法阵、火柱、外扩震波、烟雾 |
| [04 藤纹蛙与花翅蜂](https://github.com/poro1205/EryuGame/raw/refs/heads/v5.1/recordings/fall.mp4) | 受击、坠落、翻滚、落地与消散 |

录屏位于 [recordings](recordings/)，文件页面右上角的 Download raw file 可保存 MP4。Godot Movie Maker 按 60 帧每秒记录真实场景，使用脚本输入和固定机位起点，未补帧。实际帧率另测。

## 启动与操作

- Windows x64 解压试玩包后双击 Windows/Wisteria.exe，保留同目录 Wisteria.pck。Windows 版未签名，未在 Windows 实机运行。
- 源码用 Godot 4.8 stable 导入 project.godot，等资源导入完成后按 F5。无需编译资源生成器。
- WASD 或方向键移动。鼠标指向敌人并按住左键连续挥剑。Q 朝鼠标方向释放烈焰弧斩，E 在指针位置释放爆炎术。1 回复 140 HP。B、P、M 查看药水、狐狸和地图，Esc 关闭，R 重新开始。点击底栏技能时沿当前朝向释放。清场后刷新下一波。狐狸倒地 8 秒后恢复。

保留原版限制。地图是固定角度的分层绘景，远处石桥与神社不可进入，部分植被没有独立遮挡。单位没有完整寻路，可能卡在柱旁。等级固定，背包和宠物为信息面板，无存档、音频或剧情。
