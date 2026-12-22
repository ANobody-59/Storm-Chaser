# Storm Chaser: mod page text (Simplified Chinese, zh-CN)

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

---

**想法与 Bug 反馈：** https://github.com/ANobody-59/Storm-Chaser/issues （这里的评论也会看）

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** **（本 Mod 100% 由 Vibe Coding 完成。）** 为它编写的每一行代码、制作的每一个素材都出自 AI（Claude 及其子代理）之手，由 A Nobody 负责指导和实机测试。

在 Leonida 各地追逐飓风和实验性龙卷风，用手机拍下来，直播给会对你所见画面做出反应的实时聊天室，再把素材卖掉，换取真正的游戏内现金。

**功能**
- 从热带风暴到 5 级飓风的各级风暴，每种都有五个区域和相应的天气
- EF2 和 EF4 龙卷风 [EXPERIMENTAL]（实验性）
- 手机拍摄，带 Snapmatic 风格的 LIVE 叠加界面、观众、打赏和风暴聊天
- 素材库；素材可以卖出，换取真正的游戏现金
- Chaser HQ 面板（F6）：开播、出售素材、购买追风车辆、设置
- VISE Menu 中的 Storm Chaser 页面（F4 > Extensions & Custom Menus）：风暴、直播、车辆和设置
- 用于照片模式截图的拍摄姿势（在 VISE Menu 页面中）
- 七辆追风车辆，由附近的司机开过来送到（F8）
- 面包车雷达站（F7）
- 大风、阵风、被吹倒、闪电和飞散的碎片
- 风暴眼附近和预测路径沿线会响起风暴警报
- 风暴眼附近的行人和车流会陷入恐慌
- 可选，未经测试：在叠加界面中显示你真实的 Twitch 聊天，带聊天过滤，并沿用 Twitch 的管理设置（尚未在真实直播中试过）

**需求**
- GTA VI 版本 1.0.2.1
- VISE 0.9.1（含 Luau 脚本支持）
- 在 `vise.ini` 中设置 `frame_gen_compat = off`（关闭帧生成；叠加界面需要这样设置）

**已知限制**
- 必须关闭帧生成（`frame_gen_compat = off`）；计划推出兼容帧生成的界面
- 手机相机在车内无法使用（被游戏屏蔽）；改由追风车辆的行车记录仪拍摄
- 龙卷风为实验性功能：漏斗云看起来偏暗，并且仍会轻微脉动
- Twitch 聊天尚未在真实直播中测试过

**安装：** 将 `scripts` 文件夹复制到你的 VISE 文件夹。若要使用 Twitch 聊天，还需将 `plugins` 中的两个文件复制到 VISE 的 `plugins` 文件夹，并在 `storm_twitch.ini` 中填入你的频道名。

**安全吗？**
- 本 Mod 由纯文本 Luau 脚本以及图片、音效和字体组成。
- 唯一的程序文件是可选的 Twitch 插件，由 GitHub Actions 从公开源码构建。
- VirusTotal，Twitch 插件：VIRUSTOTAL-LINK
- VirusTotal，完整下载包：VIRUSTOTAL-LINK
- 该插件没有代码签名，因此部分杀毒软件可能会报毒。它是可选的，不放心可以不装。

**源码与文档：** https://github.com/ANobody-59/Storm-Chaser

**Bug 与想法：** https://github.com/ANobody-59/Storm-Chaser/issues （报告 Bug 时请附上 VISE 文件夹中的 `vise.log`）

**致谢：** A Nobody（作者）。代码由 Claude（Anthropic）及其子代理编写。Barlow 字体由 The Barlow Project Authors 提供（SIL Open Font License）。基于 VISE 制作。

Storm Chaser 是粉丝自制 Mod，与 Rockstar Games 及 Take-Two Interactive 无关，也未获得其认可。
