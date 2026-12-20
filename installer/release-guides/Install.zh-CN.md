# Gothic Remake VR 0.3.501 · 安装与更新

[English](Install.md) · [Русский](Install.ru.md) · [Deutsch](Install.de.md) · [Polski](Install.pl.md) · [Español](Install.es.md) · [Français](Install.fr.md) · [Italiano](Install.it.md) · [Português (Brasil)](Install.pt-BR.md) · **简体中文** · [日本語](Install.ja.md)

**[GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)**

> 请先备份存档。如果加载旧存档时仅提示 **GothicVRBridge** 版本有变，请选择 **Continue anyway**（仍然继续）以保留更新。如果缺少其他模组，请先检查。进入游戏后请另存到新的存档栏位。

[模组简介](README.zh-CN.md) · [Quest 操作指南](Controls.zh-CN.md)

## 从 0.3.500 更新

打开旧启动器，点击 **Check for updates**（检查更新）。发现新版本后，点击 **Open release 0.3.501 on GitHub**，在打开的发布页中找到 **Assets**，下载 `GothicVR-0.3.501-Setup-Win64.zip`。启动器负责打开网页，后续安装要手动运行新压缩包里的 **Setup.exe**。

备份存档并完全退出 Gothic。以前为 0.3.500 准备的可选资源可以继续用，安装时选回原来的资源目录即可。更新后请使用标有 **0.3.501** 的快捷方式启动。

## 准备游戏与安装包

1. 在 Windows x64 上安装 Steam 版 Gothic 1 Remake **Build106_CL176207**。先用普通模式运行一次，再退出。在 Steam 库中右键点击游戏，选择“管理 → 浏览本地文件”。安装时要选包含 `G1R` 子文件夹的上级目录。
2. 从发布页下载 [GothicVR-0.3.501-Setup-Win64.zip](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/tag/v0.3.501)，完整解压到一个有写入权限的新文件夹，保持 **Setup.exe**、**GothicVR.exe**、**AssetTools/** 和各份指南原有的相对位置。
3. **首次准备可选资源**时，运行 `AssetTools/Prepare-PlayerAssets.cmd`，指定本机游戏目录。程序会下载并校验所需的工具，再读取本机游戏数据。记下完成时显示的输出目录，默认是“文档”中的 `GothicVR-0.3.501-Assets`。这些资源包括面部和可分离部位模型、画具、手掌碰撞音效及风效修正。也可以跳过这一步，日后再运行安装程序补装。

## 安装和首次启动

1. 打开 **Setup.exe**，在顶部选择界面语言并确认游戏路径。如果准备了资源，在 **Optional assets folder**（可选资源目录）中选择输出文件夹，然后点击 **Install**（安装）。安装程序会校验 praydog 官方发布的 UEVR，并从游戏中提取五首鲁特琴曲。额外的语音需要本机已有对应文件。重新安装会保留校准数据和按键绑定。
2. 将 Quest 连接到电脑，打开两只控制器。在 **VR runtime…**（VR 运行环境）中选择 **OpenXR**（使用电脑当前的 OpenXR 提供程序）或 **OpenVR (SteamVR)** 并保存。选用 OpenVR 时请先启动 SteamVR。
3. 点击 **Play in VR**（以 VR 模式游玩）。如果游戏显示模组列表，请启用 **GothicVRBridge**。以后使用 **GothicVR.exe** 或 0.3.501 的快捷方式启动。
4. 在主菜单按下右摇杆（**R3**），进入 **VR Settings → Play mode**，选择站姿或坐姿。在 **Auto-calibrate arms** 一项按 **A**，目视前方，双臂向两侧平举至肩高约一秒。读档后，默认的 **2 · Acrobatics** 方案用 **Y** 打开左手轮盘，握住上方的背包图标进入物品栏。用右手指向物品，按右扳机选择，按 **X** 返回。

运行环境设置仅用于 Gothic，下次启动时生效，重装后也会保留。可从 Windows 开始菜单重新打开选择窗口。选 **Use existing UEVR selection** 可沿用 UEVR 自己的设置。

## 常见问题

- 如果 UEVR 下载失败，请从 [UEVR 官方 nightly 01143](https://github.com/praydog/UEVR-nightly/releases/tag/nightly-01143-4ee5c6b6162dee2291fc75f9dfc57667f6d45a2d) 下载原版 `uevr.zip`，保持压缩包原样，放到 **Setup.exe** 旁边，再点一次 **Install**。安装程序会核对 SHA-256。
- 头显只有声音没有画面时，检查头显连接、所选运行环境和当前 OpenXR 提供程序或 SteamVR 的状态，再从启动器重新启动游戏。要修复文件或左右眼阴影异常，请完全退出 Gothic 后重新安装。
- 切换操作方案、调整视角和恢复物品栏光标的步骤见[操作指南](Controls.zh-CN.md)。

Anunnak & Codex
