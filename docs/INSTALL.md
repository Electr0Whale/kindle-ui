# 安装、升级与恢复

[返回首页](../README.md) · [使用指南](GUIDE.md)

## 安装前

本版面向已能运行 KOReader 的 Kindle Paperwhite 5。书库按 1236 × 1648 竖屏布局绘制。验证使用 KOReader kindlehf v2026.07.1 和 Kindle 5.19.2。其他屏幕尺寸触发布局检查时会回到文件管理器。

如已启用 Kindle Clone UI 或另一款接管书库与阅读菜单的插件，先在 KOReader 插件管理器中停用它并重启。

## 复制插件

1. 登录有权访问仓库的 GitHub 账号，打开[最新发布页](https://github.com/Electr0Whale/kindle-ui/releases/latest)，在 Assets 中找到 `KindleUI-PW5.zip`。
2. 退出 KOReader。解压安装包，将其中的 `kindleui.koplugin` 复制到 Kindle 存储根目录下的 `koreader/plugins/`。
3. 核对下方目录层级，安全弹出设备，然后启动 KOReader。

```text
koreader/
└── plugins/
    └── kindleui.koplugin/
        ├── main.lua
        ├── _meta.lua
        ├── core/
        ├── ui/
        ├── theme/
        ├── kindleport/
        ├── icons/
        ├── assets/
        ├── data/
        └── wallpapers/
```

## 首次启动

| 选择主目录 | 选择休眠壁纸 | 等待初始化 |
| :---: | :---: | :---: |
| ![确认主目录](../plugin/setup-directory.png) | ![选择休眠壁纸](../plugin/setup-wallpaper.png) | ![预读结束后重启](../plugin/setup-restart.png) |

- **主目录**会写入 KOReader 的主目录设置。选择「另选目录」时，在目录选择器中长按目标位置，再确认选择。
- **休眠壁纸**提供 16 张黑白图片。选择「使用壁纸」会把 KOReader 屏保改为从插件的 `wallpapers/` 随机选图。希望维持现有配置时选择「保留当前屏保」。
- **预读**会扫描所选目录、读取书籍信息并缓存封面。初始化保存分步进度。大书库可等进度完成后再操作，支持重启的设备会自动重启一次。

## 升级

退出 KOReader，先把原有 `kindleui.koplugin` 文件夹备份到电脑，再用新版目录整体替换。每个版本使用相同的插件目录名。升级后检查「更多 → 插件设置」。首次从旧版迁移到 0.3.0 或更高版本时会启用主页、文件夹浏览、真实封面和 Kindle 阅读工具。

v0.4.0 的安装包校验值见 [更新记录](../CHANGELOG.md)。Windows 可在下载目录运行以下 PowerShell 命令。

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath .\KindleUI-PW5.zip
```

## 停用和卸载

临时切回原界面可选「更多 → 文件管理器」。若希望默认打开原界面，选择「更多 → 插件设置 → 关闭默认书库」。重新进入时，从文件管理器的工具菜单打开「KindleUI 书库」。

完全停用时，在 KOReader 插件管理器中停用 KindleUI 并重启。卸载前，如果屏保仍指向插件目录，请先在 KOReader 设置中改选屏保。退出 KOReader 后移走 `koreader/plugins/kindleui.koplugin/`。主目录和屏保由 KOReader 单独保存，可在其设置中调整。

## 排查

| 现象 | 检查方法 |
| --- | --- |
| 启动后直接打开书籍 | 关书查看书库。KOReader 启动行为可设为恢复上次阅读。 |
| 找不到插件 | 检查 `main.lua` 的完整路径、插件启用状态以及屏幕方向。确认解压过程只保留一层 `kindleui.koplugin`。 |
| 主页没有书 | 主页依赖阅读历史，首次使用请切到「图书馆」打开一本书。 |
| 图书馆漏书 | 清除筛选和查询，检查「管理目录」，确认 KOReader 可以打开对应格式，再选择「重新扫描」。 |
| 换封面后仍是旧图 | 先检查「使用 Kindle 书名卡」是否开启，再从「更多」中重新扫描。 |
| 初始化后又回到原界面 | 检查 `koreader/crash.log` 中的 `KindleUI` 或 `PluginLoader` 日志，记录 KOReader 版本、设备型号和复现步骤。 |
