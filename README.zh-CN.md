# Gothic Remake VR 0.3.501 · 玩家指南

[English](README.md) · [Русский](README.ru.md) · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md) · [Français](README.fr.md) · [Italiano](README.it.md) · [Português (Brasil)](README.pt-BR.md) · **简体中文** · [日本語](README.ja.md)

**[下载 Windows 版](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)** · [源代码](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Source.zip) · [Discord](https://discord.gg/gy4ZkfgCB) · [YouTube](https://www.youtube.com/@nibiruplanet/videos)

[安装与更新](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Install.zh-CN.md) · [Quest 操作指南](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.zh-CN.md)

**Gothic Remake VR** 是为 Steam 版 Gothic 1 Remake 制作的非官方 PC VR 模组。站着、坐着都能玩。低头能看到角色的身体，手臂、衣袖和影子会跟着动作变化。Quest 3 和 Touch Plus 控制器可通过 OpenXR 或 OpenVR（SteamVR）连接电脑游玩。

## 第一次进入矿区

1. 准备 Windows x64 和 Steam 版游戏 **Build106_CL176207**。先按普通模式启动一次，退出游戏并备份存档。在[发布页](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501)下载 **GothicVR-0.3.501-Setup-Win64.zip**，完整解压。用 0.3.500 的旧启动器也可以先点 **Check for updates**，再点显示新版本的按钮打开发布页。
2. 如需额外的模型和手掌碰撞音效等资源，对本机游戏运行 `AssetTools/Prepare-PlayerAssets.cmd`。也可沿用已为 0.3.500 准备好的目录。打开 **Setup.exe**，指定游戏目录和准备好的可选资源目录，再点 **Install**。
3. 连接头显和两只控制器，点 **VR runtime…** 选择运行环境，再点 **Play in VR**。如果游戏显示模组列表，启用 **GothicVRBridge**。以后使用 **GothicVR.exe** 或 0.3.501 的快捷方式启动。
4. 在主菜单按下右摇杆（**R3**），进入 **VR Settings**（VR 设置），选择站姿或坐姿。在 **Auto-calibrate arms**（自动校准手臂）一项按 **A**，目视前方，双臂向两侧平举至肩高约一秒。坐着玩时将右摇杆向下拨即可蹲下拾取地上的东西。

**0.3.501** · 修复了打开或切换 **B** 和 **Y** 轮盘时行走、奔跑或冲刺中断的问题。

## 操作与玩法

- **轮盘和武器**。默认采用 **2 · Acrobatics**（杂技）。按 **Y** 打开左手轮盘，把空着的手伸到图标旁，按握把键选择。上方是背包，右下是暂停和存读档，左下是纸质地图。**B** 在右手打开武器和物品轮盘。探索时按 **X** 拔出或收起武器，菜单中 **X** 返回。旧布局可在 **VR Settings → Control scheme → 1 · Classic** 中选择。
- **走跑、冲刺和翻滚**。轻推左摇杆走路，推得更远就跑。在 0.36 秒内往同一方向推到底两次，中间回中，第二次保持推到底即可冲刺。在游戏中向老师学会杂技后，推住左摇杆选方向，在 0.30 秒内捏两次左手握把键即可翻滚。中间要完全松手。可单独关闭翻滚镜头。
- **拾取和进食**。拿起东西、搜刮或关上箱子后，可以继续推住摇杆，角色一能移动就会接着走。从场景中拿起食物送到嘴边只会吃掉一份。改进了香肠、胡萝卜等物品在第一口时的卡顿和手臂姿势。
- **剑术和射箭**。敌人即使还没摆好防御姿势，也能用剑接招并反击。收回剑，再挥向没被挡住的侧腹或腿部。面对可招架的攻击，也能在接触前挥剑弹开来招。现在可以一边走一边取箭和拉弓。转向新目标时，肩膀跟着两手转，右肘和袖子更自然。

## 用双手探索

在物品栏里用右手指向物品，右扳机选择，**A** 使用，**B** 丢下一个允许丢弃的物品。在场景中，用握把键抓起物品，挥手松开把它扔出去，在胸前或肩头松开就能收进背包。红色名称表示物品属于别人，光是被看见拿起它就可能被当成偷窃。

可以交替用两手攀岩、划水游泳，亲手给弩上弦或从掌心施法。取出地图做标记，给书翻页，在画架前换笔和海绵作画。也能搅动锅里的食物、炼金或弹奏鲁特琴。各项动作的具体步骤见[操作指南](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.zh-CN.md)。

## 画面和设置

在主菜单或暂停时按 **R3** 可调整视线高度、重新居中、设置身体跟随头部转动的角度（默认 30°），也可显示 FPS。画质方案有 **Game settings**、**Optimizer**、**Optimizer + DLSS 58%**、**Optimizer + DLSS 50%** 和 **VD / OFXR · 45 FPS**。58% 和 50% 两档需要 DLSS 和固定分辨率。SteamVR 的分辨率和 Cheeky 单独设置。头显无画面时请先查看[安装与排障](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Install.zh-CN.md)。

指南提供十种语言。模组菜单跟随游戏文字语言，支持英语、俄语、德语、波兰语和西班牙语，配音语言可以单独选择。本文保留了英文界面的选项名称，方便查找。

本模组由 **Anunnak & Codex** 制作，原创代码采用 MIT 许可。发布页附相应源码包和第三方声明。[UEVR](https://github.com/praydog/UEVR)

![Facing an opponent with a sword on a forest road](https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/01-Melee.png)

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png" width="49%" alt="Casting a blue spell from the palm of the hand" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png" width="49%" alt="Playing the lute in camp" /></a>
</p>

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png" width="49%" alt="Drawing a bow on a wooden bridge at night" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png" width="49%" alt="The gates of the Old Camp" /></a>
</p>

[MIT](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/COPYING) · [Third-party notices](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/THIRD_PARTY.md) · [Development](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/DEVELOPMENT.md)

Anunnak & Codex
