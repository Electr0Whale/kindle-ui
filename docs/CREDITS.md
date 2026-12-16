# 代码与资源来源

KindleUI 是个人使用的 KOReader 插件。本仓库包含本地固件资源和上游移植代码。

| 来源 | 使用范围 |
| --- | --- |
| [KOReader](https://github.com/koreader/koreader/releases/tag/v2026.07.1) | 插件运行环境、Widget、文档引擎、阅读历史、收藏与原生排版设置。测试使用 kindlehf 构建。 |
| [1231246/kindle-clone-ui](https://github.com/1231246/kindle-clone-ui/tree/9e5ea02263c8a47bebf4e27bb86d69b7779c5f6e) | 以 1.2.3 为移植基础。阅读界面、菜单和交互代码位于 `kindleport/`，上游图标、黑白壁纸、城市数据分别位于 `icons/`、`wallpapers/`、`data/cities.tsv`。 |
| [eink-emulator](https://github.com/katadelos/eink-emulator) | 运行两台 Paperwhite 5 模拟器，通过 QMP 采集原生界面和插件截图。 |
| 本地 Paperwhite 5 固件 5.19.2，构建号 467076 | `assets/fonts/` 中的 Amazon Ember、Bookerly 和 STHeiti 字体。原生截图来自简体中文界面。 |
| KindleUI | 合并索引、文件夹导航、简体中文适配、原生排版入口、书库封面和底栏交互。图标生成程序与回归工具在 `tools/`。 |

资源路径以 [kindleui.koplugin](../kindleui.koplugin/) 为基准。书库实拍使用 [样书生成脚本](../tools/books.py) 制作的测试内容。

此仓库以私有形式保存。第三方代码、字体和素材各自的权利归属原作者或相应权利人。
