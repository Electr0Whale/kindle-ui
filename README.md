# KindleUI

给 Kindle Paperwhite 5 上的 KOReader 换一套简体中文书库和阅读工具。打开主页就能看到最近读过的书，点底栏中央的封面继续阅读。关书后，图书馆会回到原来的文件夹和页码。

**[下载最新版 KindleUI-PW5.zip](https://github.com/Electr0Whale/kindle-ui/releases/latest/download/KindleUI-PW5.zip)**  ·  [安装与升级](docs/INSTALL.md)  ·  [使用指南](docs/GUIDE.md)  ·  [更新记录](CHANGELOG.md)

| 主页与最近阅读 | 图书馆与数字分页 | 阅读工具栏 |
| :---: | :---: | :---: |
| [![主页底栏中间可直接续读](plugin/issue-home.png)](plugin/issue-home.png) | [![六本网格和书名显示](plugin/issue-titles.png)](plugin/issue-titles.png) | [![阅读中的 Aa、目录和书签](plugin/issue-continue.png)](plugin/issue-continue.png) |

上图来自 Paperwhite 5 模拟器，点击可查看 1236 × 1648 原图。前两张图开启了「统一裁剪封面」和「封面下显示书名」。

## 安装

已在 **Kindle Paperwhite 5 · 竖屏 1236 × 1648 · 固件 5.19.2（467076）· KOReader kindlehf v2026.07.1** 的模拟器中验证。使用前请确认设备能正常运行 KOReader。

1. 退出 KOReader，从 [Releases](https://github.com/Electr0Whale/kindle-ui/releases/latest) 下载附件 **KindleUI-PW5.zip**。
2. 解压后，将整个 `kindleui.koplugin` 文件夹放进 Kindle 的 `koreader/plugins/`。检查路径为 `koreader/plugins/kindleui.koplugin/main.lua`。
3. 启动 KOReader，选择图书馆主目录和休眠壁纸。首次预读完成后，支持重启的设备会自动重启 KOReader 一次。若启动时直接进入上次阅读的书，关书即可进入书库。

## 常用操作

| 想做什么 | 在哪里操作 |
| --- | --- |
| 找一本书 | 在图书馆顶部搜索书名、作者或文件名。使用左右两侧的筛选和排序按钮缩小范围。 |
| 浏览多个目录 | 打开「更多 → 管理目录」添加书库目录。默认按文件夹浏览，子目录显示成收藏夹卡片。 |
| 切换显示方式 | 点击搜索栏右侧的视图图标，在六本网格和五本列表之间切换。 |
| 统一封面或显示书名 | 打开「更多 → 插件设置」，两个选项可独立开启。 |
| 调整阅读排版 | 点击阅读页顶部的 Aa，在「字体」和「布局」下方进入 KOReader 的精细调节面板。 |
| 返回文件管理器 | 选择「更多 → 文件管理器」。从工具菜单选择「KindleUI 书库」可以回来。 |

| 子目录叠卡 | 字体微调入口 | 布局与页边距 |
| :---: | :---: | :---: |
| ![以收藏夹样式呈现子目录](plugin/issue-collections.png) | ![字体与数字调节入口](plugin/issue-font.png) | ![屏幕方向、页边距、对齐与间距](plugin/issue-layout.png) |

## 开发与来源

- [开发、打包和模拟器验证](docs/DEVELOPMENT.md) · [视觉基准与实测记录](VISUAL.md)
- 核心插件位于 [kindleui.koplugin](kindleui.koplugin/)。本项目在 [1231246/kindle-clone-ui](https://github.com/1231246/kindle-clone-ui) 的基础上移植了部分界面与阅读交互。详见[代码与资源来源](docs/CREDITS.md)。

本仓库保留个人自用配置，安装包包含本地 Kindle 固件字体。
